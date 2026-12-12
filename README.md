# Arras Mesh Global Chat — v1.0 Official Release

Talk across **every** Arras.io server and sandbox (`#wpd`, `#wpa`, and more) in real time.

### Choose Your Version
1. **Browser Userscript (`arrasmesh.user.js`)** — Install with Violentmonkey or Tampermonkey for an integrated bottom-left overlay that automatically detects your current server hash.
2. **Standalone Windows App (`ArrasMeshChat.exe`)** — Zero browser extensions required. Double-click to launch a translucent, rounded-corner, always-on-top overlay over any browser (shows `[ahk]` by default as your client tag).

### Controls & Commands
* **`,` (Comma)** — Open and focus the chat box from in-game
* **`Alt + G`** — Toggle chat visibility on/off
* **`/nick <name>`** — Set and save your display name
* **`/color <hex or name>`** — Customize your nickname color (e.g., `/color cyan` or `/color #ff6b6b`)
* **`/sandbox <tag>`** — *(Windows `.exe` only)* Change your `[ahk]` client tag to your current server name
* **`/playersactive`** — Check how many players are connected right now
* **`/clear`** — Wipe your local chat window
* **`/help`** — View all commands

### 100% Open Source & Safe
No game packet hooks, no token scraping, and full source code included for both the userscript and AutoHotkey v2 app.


### Antivirus / VirusTotal Transparency
Because `ArrasMeshMain.exe` is an unsigned AutoHotkey v2 executable that spawns a hidden PowerShell WebSocket bridge, 2 minor heuristic engines on VirusTotal (`Skyhigh` and `Zillya`) flag it as a generic `BehavesLike.Dropper` / `GenKryptik` false positive, while all major engines (Microsoft Defender, Malwarebytes, Bitdefender, Kaspersky, ESET, etc.) report it clean.

* Prefer zero `.exe` warnings? Use **`ArrasMeshMain.user.js`** in Violentmonkey/Tampermonkey.
* Want to verify the `.exe` yourself? Inspect `ArrasMeshMain.ahk` directly in this repository and compile it locally with official AutoHotkey v2.
<img width="1319" height="643" alt="image" src="https://github.com/user-attachments/assets/0cc5dee8-83a8-447c-bedd-626c02423b22" />
