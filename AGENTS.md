# AGENTS.md

## After Modifying This Project

Whenever any file in this project is modified, run `.\restart-autoadb.ps1` to stop the old running instance and start the new one.

## Paths & Repositories

- Project repo: `L:\Dropbox\MyScripts\scrcpy\AutoADB-plus` (public remote `https://github.com/silidev/AutoADB-plus.git` — keep all tracked files, comments, and commits in English).
- Entry shim: `L:\Dropbox\shimsDbx\a.cmd` (repo `L:\Dropbox\shimsDbx`; invokes `pwsh -NoProfile -NoExit -File "L:\Dropbox\MyScripts\scrcpy\AutoADB-plus\AutoADB-plus.ps1" --no-audio --stay-awake --window-x=600 --window-y=30 --window-width=1920 --window-height=1020 --keyboard=uhid --turn-screen-off`).
- Stop shim: `L:\Dropbox\shimsDbx\stopAutoAdb.cmd`.
- Sibling Wi-Fi repo: `L:\Dropbox\MyScripts\scrcpy\scrcpy-wifi-safe` (shim `L:\Dropbox\shimsDbx\s.cmd`).
- Binaries:
  - `autoadb.exe`: `L:\Dropbox\progs\autoadb.exe`
  - `scrcpy.exe`: `C:\progs\scrcpy\scrcpy.exe`
  - `adb.exe`: `C:\ProgramData\chocolatey\bin\adb.exe` (in `PATH`)
  - `pwsh.exe`: `C:\Users\helge\AppData\Local\Microsoft\WindowsApps\Microsoft.PowerShell_8wekyb3d8bbwe\pwsh.exe`

## Target Device & User Preferences

- Device: Samsung Galaxy S24+ (`SM_S926B`, serial `R3CX60MD2WW`, `VID_04E8`; Windows PnP classes: `Modem`, `AndroidUsbDeviceClass`, `WPD`, `USB`).
- Unlock policy: wake (`input keyevent 224`) + `wm dismiss-keyguard` only on every USB connect; never store a PIN, never use Bluetooth/Smart Lock or `input swipe` (notifications interfere). User enters PIN via PC keyboard (`--keyboard=uhid`).

## Environment Quirks

- Requires PowerShell 7 (`pwsh`); `Register-CimIndicationEvent` for `Win32_DeviceChangeEvent WHERE EventType = 2` works without elevation.
- `check-locked-device.ps1` short-circuits when `adb devices` already reports a `device`, `unauthorized`, or `offline` entry and uses `pnputil.exe /enum-devices /connected /class ...` instead of `Get-PnpDevice -PresentOnly` to avoid `WmiPrvSE.exe` (`Win32_PnPEntity`) CPU spikes.
- `wake-unlock-scrcpy.ps1` intentionally uses positional `$args` (no `param()` block) so arbitrary `scrcpy` flags never collide with PowerShell parameter binding.
- `AutoADB-plus.ps1` only streams stdout (`Output`), not stderr. If `Usage: pwsh[.exe]` appears on connect, a stale `autoadb.exe` is still running with an outdated script path.
- Legacy script names `autoadb-with-output.ps1` and `launch-scrcpy.ps1` may still exist in older running processes; `restart-autoadb.ps1` matches `autoadb-with-output.ps1` too.
- Visible restart from Antigravity (`IsDaemon: true`; call directly in PowerShell, not via nested `powershell -File`, so `-ArgumentList` stays an array):
  `& "L:\Dropbox\Prog\antigravity\antigravity-GUI-viewer\scripts\start-visible.ps1" -NoConsole -Wait -FilePath pwsh.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File','L:\Dropbox\MyScripts\scrcpy\AutoADB-plus\restart-autoadb.ps1')`

## Tests

- Run unit tests: `pwsh -NoProfile -ExecutionPolicy Bypass -File "L:\Dropbox\MyScripts\scrcpy\AutoADB-plus\tests\Test-LockedPhoneDetection.ps1"`
