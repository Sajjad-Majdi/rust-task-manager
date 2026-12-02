# Rust Task Manager

A small, fast replacement for the Windows Task Manager, written in Rust with plain Win32 and Direct2D (no web view):

- **Rust Task Manager** (`RustTaskManager.exe`): opens in a few milliseconds. One list sorted by real impact, same-name
  processes merged, problems shown up front (an app not responding, CPU high for minutes, memory still growing),
  "Why is this running?" (startup entry, scheduled task, service, parent), "Free up memory", Restart, and startup apps.

It follows the Windows light/dark theme and accent color, and every action is also available from a command line
(`wtm`, JSON output), so scripts and AI agents can use it without the window.

Its sister app, Rust File Explorer, lives in its own repository:
[rust-file-explorer](https://github.com/Sajjad-Majdi/rust-file-explorer).

## Download

Get the latest files from the [Releases](../../releases) page:

| File | What it is |
|---|---|
| `RustTaskManager-<version>-setup.exe` | Installer |
| `RustTaskManager-<version>-portable.exe` | The Task Manager without installing |

Windows 10 or 11, 64-bit.

Upgrading from 0.1.0 ("Win Tools Task Manager"): just run the new installer. It removes the old copy and its Start menu
entry.

## Install and uninstall

- **Install:** run the `-setup.exe` file. It installs for the current user only, in
  `%LOCALAPPDATA%\Programs\Rust Task Manager`, adds a Start menu shortcut, and needs no administrator rights.
- **Uninstall:** Settings > Apps > Installed apps > Rust Task Manager > Uninstall, or run `uninstall.exe` in the install
  folder. Your settings in `%LOCALAPPDATA%\WinTools` are kept; delete that folder to remove them too.
- **Portable:** the `-portable.exe` file runs from anywhere and changes nothing on install.

The installer never changes system settings.

## Making it the default (optional)

"Set as default Task Manager" in Settings makes Ctrl+Shift+Esc and the taskbar's Task Manager entry open Rust Task
Manager. Nothing changes until you press it. It sets the Windows "Image File Execution Options" entry for `Taskmgr.exe`,
so Windows asks for administrator rights.
**Warning:** while it is set, Windows' own Task Manager does not open. Use "Restore Windows Task Manager" in the same
place to undo it, and do it before you uninstall.

## AI features (optional, off by default)

"What is this?" (for a process) can use Google Gemini:

- It is **off** until you turn it on in Settings > AI features and enter **your own** Gemini API key
  ([get a free key](https://aistudio.google.com/apikey)). The key is stored encrypted for your Windows user (DPAPI).
- What is sent is listed next to the switch: for a process its name, path, file description, publisher, window title
  and command line. Nothing is sent while AI is off.
- Common Windows processes are explained by a built-in table and need no AI. Facts read on your PC (publisher,
  signature, path) are always shown and never replaced by AI text.
- If you use a proxy or VPN, the app uses `HTTPS_PROXY` or the Windows proxy settings.

## Command line

```
wtm help        (list, find, info, why, kill, restart, free, anomalies, startup, services, perf, gui ...)
```

Add `--json` to any command for machine-readable output.

## Build from source

Rust (stable) on Windows, then:

```
cd "Source Code/app" && cargo build --release
```

Installer: `powershell -File "Source Code/tools/release.ps1" -Online` (needs NSIS).

## Code signing policy

Free code signing provided by [SignPath.io](https://about.signpath.io), certificate by [SignPath Foundation](https://signpath.org).

Team roles:

- Committers and reviewers: [Sajjad Majdi](https://github.com/Sajjad-Majdi)
- Approvers: [Sajjad Majdi](https://github.com/Sajjad-Majdi)

Only release builds made by this repository's GitHub Actions workflow from tagged commits are signed.

## Privacy policy

This program will not transfer any information to other networked systems unless specifically requested by the user
or the person installing or operating it. The only network use is the optional AI feature described above, which sends
data to Google Gemini with the user's own key only after the user turns it on.

## License

Written in Rust. Not affiliated with or endorsed by the Rust Project or the Rust Foundation.


[MIT](LICENSE). Third-party notices: `Source Code/installer/LICENSES.txt`.
