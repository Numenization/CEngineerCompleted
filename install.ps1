# Installs the C Engineer: Completed addon for World of Warcraft: Forever.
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

function Select-WowFolder([string]$Message) {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = $Message
    $dialog.ShowNewFolderButton = $false
    # A topmost owner keeps the dialog from opening behind the PowerShell window.
    $owner = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true }
    try {
        if ($dialog.ShowDialog($owner) -eq 'OK') { $dialog.SelectedPath }
    } finally {
        $dialog.Dispose()
        $owner.Dispose()
    }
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
        $message = 'WoW: Forever is not in the default location. Select your World of Warcraft folder.'
        while (-not $forever) {
            Write-Host $message
            $folder = Select-WowFolder $message
            if (-not $folder) { Write-Host 'Cancelled.'; return }
            $forever = Resolve-ForeverPath $folder
            $message = "WoW: Forever was not found in '$folder'. Select your World of Warcraft folder."
        }
    }

    $target = "$forever\Interface\AddOns\$name"
    if (Test-Path -LiteralPath "$target\.git") {
        throw "'$target' is a git checkout. Update it with git pull instead."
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

        # Remove the old version so files dropped from the addon don't linger.
        if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Recurse -Force }
        New-Item -ItemType Directory -Path $target -Force | Out-Null
        Get-ChildItem -LiteralPath $toc.DirectoryName |
            Where-Object { $_.Name -in 'Sounds', 'LICENSE' -or $_.Extension -in '.toc', '.lua' } |
            Copy-Item -Destination $target -Recurse
    } finally {
        Remove-Item -LiteralPath $temp -Recurse -Force
    }

    Write-Host "Installed to $target"
    Write-Host 'Restart WoW if it is running, then type /cec test in game to hear the sounds.'
}

Install-CEngineerCompleted -WowPath $WowPath -ZipPath $ZipPath
