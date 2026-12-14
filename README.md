# C Engineer: Completed (WoW: Forever)

C Engineer announces your achievements in World of Warcraft: Forever. Inspired by the
[C Engineer: Completed](https://github.com/m0bilebtw/c-engineer-completed) RuneLite plugin by m0bilebtw.

## Install

In PowerShell:

```powershell
irm https://raw.githubusercontent.com/Numenization/CEngineerCompleted/main/install.ps1 | iex
```

It uses the default WoW location if Forever is there, and opens a folder picker otherwise.
Run it again to update; it does nothing if you already have the latest files, or if the addon
folder is a git clone. Restart WoW afterwards, then type `/cec test` in game to hear every sound.

## Announcements

- Level ups
- Profession, weapon and defense skill ups (every 5 points when they come quickly)
- Quest turn-ins
- Deaths
- The first time each character kills a dungeon or raid boss
- Collection log: the first time each character gets an epic or a dungeon unique (bind-on-pickup
  blue), and every new mount or pet

Type `/cec` to open the settings, where you can turn each one off, pick a volume
and turn on chat messages.

## License

The code is under the BSD 2-Clause license. The audio was recorded by
[C Engineer](https://www.youtube.com/channel/UCUNoAjAgVHEHc6jrUr4XuWQ) for the RuneLite plugin
and is not covered by this repository's license.
