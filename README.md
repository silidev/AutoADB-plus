# AutoADB-plus

> **DEPRECATED:** This repository has been consolidated into **[scrcpyTools](https://github.com/silidev/scrcpyTools)** (see [AutoADB-plus in scrcpyTools](https://github.com/silidev/scrcpyTools/tree/main/AutoADB-plus)). Please use the new repository for all future updates.

PowerShell 7 wrapper scripts for [AutoADB](https://github.com/rom1v/autoadb) and [scrcpy](https://github.com/Genymobile/scrcpy) on Windows.

Automatically detects Android USB connections, wakes the device, dismisses the keyguard, launches `scrcpy` with your custom flags, and streams live output to the terminal.

## Files

- **`AutoADB-plus.ps1`** — Stops any previous `autoadb`/`scrcpy` instances, starts `autoadb` in the background, and streams live `[scrcpy]` output to the console.
- **`wake-unlock-scrcpy.ps1`** — Invoked by `autoadb` on each device connection. Wakes the screen (`input keyevent 224`), dismisses the keyguard (`wm dismiss-keyguard`), and launches `scrcpy` with the forwarded arguments.

## Prerequisites

- [PowerShell 7](https://github.com/PowerShell/PowerShell) (`pwsh` in `PATH`)
- [AutoADB](https://github.com/rom1v/autoadb) (`autoadb.exe`)
- [scrcpy](https://github.com/Genymobile/scrcpy) (`scrcpy.exe`)
- Android Platform Tools (`adb` in `PATH`)

> **Note:** Check and adjust the executable paths to match your local setup:
> - `$autoAdbPath` in `AutoADB-plus.ps1`
> - `scrcpy.exe` path in `wake-unlock-scrcpy.ps1`

## Usage

Pass any `scrcpy` flags directly to `AutoADB-plus.ps1` (do **not** pass `-s`, as the device serial is injected automatically by AutoADB):

```powershell
.\AutoADB-plus.ps1 <scrcpy-parameters>
```

### Example

```powershell
.\AutoADB-plus.ps1 --no-audio --stay-awake --window-x=700 --window-y=1 --max-size=1168 --window-height=1050
```
