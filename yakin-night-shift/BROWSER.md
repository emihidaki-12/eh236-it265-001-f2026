# Browser multiplayer · Milestone 12

Run these commands from the project root on Windows with Godot 4.8 stable. The static Web host serves files. A separate Godot process runs one match at a time.

## Run locally

1. In PowerShell, start the authority. Use the console executable alongside the editor for foreground output and Ctrl+C.

```powershell
$editor = (Get-Content .vscode/settings.json -Raw | ConvertFrom-Json).'godotTools.editorPath.godot4'
$console = $editor -replace '\.exe$', '_console.exe'
& $console --headless -- --ws-server
```

If the console file is missing, use `& $editor --headless -- --ws-server | Out-Host`. The server listens on loopback TCP 7001. The first registered player leads the lobby. If a player leaves during play, the remaining players return to the lobby. Leadership passes to the earliest remaining registration.

2. In another PowerShell window, export and serve the client.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File export-web.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File serve-web.ps1
```

The script reads the local VS Code editor setting or accepts `-Godot "C:\path\to\Godot.exe"`. The preset uses GL Compatibility and the single-threaded release template. If missing, open **Editor → Manage Export Templates → Download and Install** in Godot 4.8 stable, then rerun the script. Alternatively, download [the official 4.8 stable TPZ](https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz) and pass `-Templates "C:\path\to\templates.tpz"`. The script caches just the required ZIP in `.godot`. Output starts at `build/web/index.html`. Both directories are ignored.

3. Open [the local game](http://127.0.0.1:8080/) in three separate WebGL 2 browser windows. Use different names, leave `ws://127.0.0.1:7001` in place and click **Connect**. The editable default can also come from the game frame URL, e.g. `?server=wss%3A%2F%2Fexample.org`. If a host embeds the game, paste the URL in the field directly.
4. Start as leader. Check private reveals, Ready, movement, tasks, questions, blackout, discussion and voting. Skip the first vote to see a Round 2 event. Vote out the yokai to verify victory, then return as leader and start again. Use four or five players to check ghost tasks after eliminating a human customer. Close the leader window to check recovery. Stop both local services with Ctrl+C.
5. Native clients can enter the same WebSocket URL in **Join Game**. **Host Game** creates a separate ENet LAN session on UDP 7000. Enter a bare host IP to join that session.

For connection failures, check the server console, URL, port, free seats and lobby state. A locked game refuses joins through game over. Refresh clients after rebuilding. Browser background throttling can delay rendering while server timers keep running.

## HTTPS recording session

With approval, use a temporary [Cloudflare Quick Tunnel](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/) for the loopback server. Cloudflare [documents WebSocket forwarding](https://developers.cloudflare.com/cloudflare-one/faq/cloudflare-tunnels-faq/). No account, domain, router changes or paid hosting are needed.

1. Install [cloudflared](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/downloads/) and start the Godot server above.
2. Only when ready for public access, run `cloudflared tunnel --url http://127.0.0.1:7001`. This forwards the WebSocket upgrade to Godot. Keep the tunnel and Godot running.
3. Replace the printed URL's `https://` with `wss://`. Enter that address in the HTTPS itch.io or GitHub Pages build on every client. Verify a full match and rematch before recording. Plain WS will be blocked on HTTPS.
4. Anyone with the URL can join an open lobby. Share only with testers. Stop cloudflared with Ctrl+C immediately afterward, then stop Godot. The address changes on restart and has no uptime guarantee. A tunnel interruption can reset the match.

## Regression checks

Run `& $console --headless --script res://tests/roster_test.gd -- --websocket` for the dedicated listener on TCP 7101. Omit `-- --websocket` for ENet. Both exercise 3–5 seats, permissions, private state, four victory paths, rematches and recovery.

## Verification record

On December 12, 2026, three independent headless Chrome 158.0.8127.108 profiles loaded an instrumented single-threaded Web release via local HTTP and connected to the native dedicated server over WS. A temporary test driver used the client controls and action methods. The playable export excludes this driver. The clients saw three private tasks each, food only for humans, the Ready gate, movement, Entrance baskets, Checkout scanning, five recorded interactions, Speed Checkout, two blackouts, discussion and voting. Readiness rose to 1/6 and stayed there after the fake checkout. All three reported the visible “Only one human remains” ending and new role cards with readiness reset on the next deal.

Native WebSocket regression tests cover all four endings and ghost participation with four and five seats. A three-player elimination is terminal. Hosted HTTPS/WSS, browser ghost play, manual input and visual review remain unverified.
