# YAKIN: Night Shift

**Konbini Studio · Emi Hidaki · IT265 Game Architecture and Design**

A late-night convenience store, three to five coworkers and customers, and one hidden yokai. Prepare the store for morning, or bluff your way through the shift while the lights go out.

## What you need

- **3–5 players**, one window and a distinct name per player. A desktop browser with WebGL 2 and a keyboard and mouse is recommended. Keep windows visible for timed actions.
- **Hosted browser play requires an active authoritative Godot server.** The web page supplies the client. Ask the organizer for the current secure WebSocket address. A browser cannot host a match.
- For a local demonstration, run the server and HTTP service below on one Windows PC. The native LAN fallback needs only a playing host and compatible native clients.

## Join a shift

Open the browser game, click inside it, enter your name, paste the organizer's `wss://` address and click **Connect**. For same-computer testing on local HTTP use `ws://127.0.0.1:7001`. The first registered player leads the lobby. Start at 3–5 players. Everyone reads their own card privately and presses **Ready**. The roster stays locked until lobby return.

| Role | Goal |
| --- | --- |
| Employee | Everyone knows who you are. Protect yourself and help identify the yokai. Only you may enter the Staff Room. You cannot stay there on consecutive rounds or be voted out. |
| Human customer | Protect the employee, complete tasks and compare answers without naming Today's Special. |
| Yokai | You appear to be a customer. Bluff without seeing the special. Your three tasks are decoys. |

## How to play

1. Follow the active player and countdown. Click a mint destination or **Stay**. Yellow exclamation marks identify your unfinished jobs. Complete the room puzzle or skip it and retry later.
2. If someone is nearby, ask a question. The target answers publicly. Compare answers in the interaction history. A timeout can select a target or record No Response. Turns end automatically.
3. During Midnight Blackout, humans pass. The yokai may pass or haunt a living human in the same room outside the Staff Room. A successful haunt forces a pass next blackout.
4. Discuss, then secretly vote for another living customer or skip. More than half of all living players must agree. Voting resolves before haunting. A skipped or expired ballot still counts toward the number of living voters.
5. From Round 2 a Shift Event can change the rules for one round. Eliminated humans can privately travel to unfinished jobs as ghosts. They cannot speak, vote or take living turns.

**Humans win** by banishing the yokai or finishing all real jobs. Three per human gives 6, 9 or 12 real jobs. The public meter updates at blackout, with immediate victory at 100%. **The yokai wins** when the employee is eliminated or only one human remains. The finale reveals roles and the food. The leader can return everyone to the lobby for another shift.

## Run locally on Windows

Use Godot 4.8 stable. Run from the project root. The following commands assume the local VS Code Godot path. On a fresh checkout set `$console` to your Godot console executable instead.

```powershell
$editor = (Get-Content .vscode/settings.json -Raw | ConvertFrom-Json).'godotTools.editorPath.godot4'
$console = $editor -replace '\.exe$', '_console.exe'
& $console --headless -- --ws-server
```

Keep it running. In another PowerShell window, run the following. Skip the first command if the release has already been built.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File export-web.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File serve-web.ps1
```

Open [the local game](http://127.0.0.1:8080/) in separate windows. Stop both services with Ctrl+C. See [BROWSER.md](BROWSER.md) for templates, public WSS, release packaging, itch.io setup and troubleshooting.

**Native LAN:** Run the project in Godot. One player chooses **Host Game**. Others enter the host's LAN IP and choose **Join Game** on the same network (UDP 7000). For multiple instances on one PC use `127.0.0.1`. Native clients can also join a WebSocket session using its full URL. ENet and WebSocket listeners run separate matches.

## Prototype limits and credits

One lobby per server. No matchmaking, persistent accounts or mid-match reconnect. A departure interrupts the match and resets the lobby. The first remaining player inherits leadership. The server and native playing host are trusted. A temporary tunnel can disconnect and its address changes on restart. Browser audio needs interaction. Use **Mute** and the volume slider.

Konbini Studio's original procedural pixel artwork and synthesized sound effects live in `assets/pixels.gd`, `assets/storefront.gd` and `assets/sound.gd`. The project uses Godot's built-in UI, font and default project icon. [Godot Engine is MIT licensed](https://godotengine.org/license/). No external art packs, music or audio samples are required.

See [PLAYTEST.md](PLAYTEST.md) for manual acceptance tests, screenshots and a suggested recording sequence. Local release QA is separate from hosted verification, publication and the course recording.
