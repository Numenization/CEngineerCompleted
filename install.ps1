# Installs or updates the C Engineer: Completed addon for World of Warcraft: Forever.
param(
    [string]$WowPath,  # WoW folder; skips detection and the folder picker
    [string]$ZipPath   # install from a local zip instead of downloading
)

function Resolve-ForeverPath([string]$Path) {
    $Path = $Path.Trim().Trim('"').TrimEnd('\')
    if (-not $Path) { return }
    # Accept the WoW folder, the _forever_ folder, or anything inside it.
    if ($Path -match '^(.*\\_forever_)(\\.*)?$') { $Path = $Matches[1] }
    else { $Path = "$Path\_forever_" }
    if (Test-Path -LiteralPath $Path -PathType Container) { $Path }
}

# Windows PowerShell only wraps the old tree-style folder picker, so this calls
# the Explorer one (IFileDialog) directly. The unused methods hold vtable slots.
$folderPickerSource = @'
using System;
using System.Runtime.InteropServices;

public static class CEngineerFolderPicker
{
    [ComImport, Guid("DC1C5A9C-E88A-4DDE-A5A1-60F82A20AEF7")]
    class FileOpenDialog { }

    [ComImport, Guid("42F85136-DB7E-439C-85F1-E4075D135FC8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IFileDialog
    {
        [PreserveSig] int Show(IntPtr owner);
        void SetFileTypes(); void SetFileTypeIndex(); void GetFileTypeIndex();
        void Advise(); void Unadvise();
        void SetOptions(uint options);
        void GetOptions(out uint options);
        void SetDefaultFolder(); void SetFolder(); void GetFolder(); void GetCurrentSelection();
        void SetFileName(); void GetFileName();
        void SetTitle([MarshalAs(UnmanagedType.LPWStr)] string title);
        void SetOkButtonLabel(); void SetFileNameLabel();
        void GetResult(out IShellItem item);
    }

    [ComImport, Guid("43826D1E-E718-42EE-BC55-A1E261C37BFE"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IShellItem
    {
        void BindToHandler(); void GetParent();
        void GetDisplayName(uint form, [MarshalAs(UnmanagedType.LPWStr)] out string name);
    }

    const uint PickFolders = 0x20, ForceFileSystem = 0x40, FileSystemPath = 0x80058000;
    const int Cancelled = unchecked((int)0x800704C7);

    // Returns null if cancelled.
    public static string Show(IntPtr owner, string title)
    {
        var dialog = (IFileDialog)new FileOpenDialog();
        uint options;
        dialog.GetOptions(out options);
        dialog.SetOptions(options | PickFolders | ForceFileSystem);
        dialog.SetTitle(title);

        int result = dialog.Show(owner);
        if (result == Cancelled) return null;
        Marshal.ThrowExceptionForHR(result);

        IShellItem item;
        dialog.GetResult(out item);
        string path;
        item.GetDisplayName(FileSystemPath, out path);
        return path;
    }
}
'@

function Select-WowFolder([string]$Title) {
    if (-not ('CEngineerFolderPicker' -as [type])) { Add-Type -TypeDefinition $folderPickerSource }
    Add-Type -AssemblyName System.Windows.Forms
    # A topmost owner keeps the dialog from opening behind the PowerShell window.
    $owner = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true }
    try {
        [CEngineerFolderPicker]::Show($owner.Handle, $Title)
    } finally {
        $owner.Dispose()
    }
}

function Get-AddonVersion([string]$Folder) {
    $line = Select-String -Path "$Folder\*.toc" -Pattern '^## Version:\s*(.+?)\s*$' | Select-Object -First 1
    if ($line) { $line.Matches[0].Groups[1].Value } else { 'unknown version' }
}

# Lists every file with its hash, so two copies of the addon can be compared.
function Get-AddonFingerprint([string]$Folder) {
    $files = Get-ChildItem -LiteralPath $Folder -Recurse -File |
        ForEach-Object { "$($_.Directory.Name)\$($_.Name) $((Get-FileHash -LiteralPath $_.FullName).Hash)" }
    ($files | Sort-Object) -join "`n"
}

function Install-CEngineerCompleted([string]$WowPath, [string]$ZipPath) {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $name = 'CEngineerCompleted'
    # github.com/.../archive links can return a web page to PowerShell instead of the zip.
    $url = "https://codeload.github.com/Numenization/$name/zip/refs/heads/main"

    if ($WowPath) {
        $forever = Resolve-ForeverPath $WowPath
        if (-not $forever) { throw "No _forever_ folder found in '$WowPath'." }
    } else {
        $forever = Resolve-ForeverPath "${env:ProgramFiles(x86)}\World of Warcraft"
        $title = 'Select your World of Warcraft folder'
        if (-not $forever) { Write-Host "WoW: Forever is not in the default location. $title." }
        while (-not $forever) {
            $folder = Select-WowFolder $title
            if (-not $folder) { Write-Host 'Cancelled.'; return }
            $forever = Resolve-ForeverPath $folder
            if (-not $forever) {
                Write-Host "WoW: Forever was not found in '$folder'."
                $title = 'Forever was not found there. Select your World of Warcraft folder'
            }
        }
    }

    $target = "$forever\Interface\AddOns\$name"
    if (Test-Path -LiteralPath "$target\.git") {
        Write-Host "Nothing was changed: $target is a git clone. Use git pull there to update it."
        return
    }

    $temp = Join-Path ([IO.Path]::GetTempPath()) "$name-$([guid]::NewGuid())"
    New-Item -ItemType Directory -Path $temp | Out-Null
    try {
        if (-not $ZipPath) {
            Write-Host 'Downloading...'
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            $ZipPath = "$temp\addon.zip"
            Invoke-WebRequest -Uri $url -OutFile $ZipPath -UseBasicParsing
        }
        Expand-Archive -LiteralPath $ZipPath -DestinationPath "$temp\files"
        $toc = Get-ChildItem -LiteralPath "$temp\files" -Recurse -Filter "$name.toc" | Select-Object -First 1
        if (-not $toc) { throw 'The download does not contain the addon.' }

        $new = "$temp\$name"
        New-Item -ItemType Directory -Path $new | Out-Null
        Get-ChildItem -LiteralPath $toc.DirectoryName |
            Where-Object { $_.Name -in 'Sounds', 'LICENSE' -or $_.Extension -in '.toc', '.lua' } |
            Copy-Item -Destination $new -Recurse

        $newVersion = Get-AddonVersion $new
        $done = "Installed $newVersion to $target"
        if (Test-Path -LiteralPath $target) {
            $oldVersion = Get-AddonVersion $target
            if ((Get-AddonFingerprint $target) -eq (Get-AddonFingerprint $new)) {
                Write-Host "Already up to date ($oldVersion) in $target"
                return
            }
            $done = "Updated $oldVersion to $newVersion in $target"
            # Remove the old version so files dropped from the addon don't linger.
            Remove-Item -LiteralPath $target -Recurse -Force
        }
        New-Item -ItemType Directory -Path (Split-Path $target) -Force | Out-Null
        Copy-Item -LiteralPath $new -Destination $target -Recurse
    } finally {
        Remove-Item -LiteralPath $temp -Recurse -Force
    }

    Write-Host $done
    Write-Host 'Restart WoW if it is running, then type /cec test in game to hear the sounds.'
}

Install-CEngineerCompleted -WowPath $WowPath -ZipPath $ZipPath
