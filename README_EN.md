# Spirit City: Lofi Sessions — Fast Pomodoro Mod

A Windows mod for the Steam version of *Spirit City: Lofi Sessions*.

## Features

- Daily login reward: `5000 XP`
- Completed todo reward: `5000 XP`
- Completed Pomodoro reward: `50000 XP`
- PomodoroV2 timer runs at `60x speed`
  - About one in-game minute per real second
  - A 120-minute focus session finishes in about two minutes

## Install

1. Download and extract the latest ZIP from GitHub Releases.
2. Close the game completely.
3. Run `Install.bat` and approve the administrator prompt.
4. Launch the game from Steam.

For a non-default Steam library, run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\SpiritCityFastPomodoro.ps1 -Action Install -GamePath "D:\SteamLibrary\steamapps\common\Spirit City Lofi Sessions"
```

## Restore

Close the game and run `Restore.bat`. Backups are stored in:

```text
%LOCALAPPDATA%\SpiritCityFastPomodoroMod\Backup-v1
```

Run `Status.bat` to check the current state.

## Compatibility

This release targets the Steam game files published on 2026-06-24. The installer validates the original data and refuses unsupported or conflicting files to avoid corruption.

## Distribution

No complete game assets or Oodle DLL are included. The payload contains XOR deltas that only work with a user's own supported game files.

*Spirit City: Lofi Sessions* and its assets belong to their respective rights holders. This project is unaffiliated with the developer, publisher, or Valve. Script code is released under the MIT License.
