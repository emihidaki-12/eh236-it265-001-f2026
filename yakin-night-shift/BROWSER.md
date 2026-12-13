# Browser multiplayer · release guide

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

## Upload the production ZIP

1. Use [itch.io's HTML5 instructions](https://itch.io/docs/creators/html5) and create a project under your own account. Choose **HTML Game**, title **YAKIN: Night Shift**, studio **Konbini Studio**. Keep the page in Draft or Restricted access during review.
2. Upload `build/release/YAKIN-Night-Shift-Web.zip` intact. Check **This file will be played in the browser** where offered. The archive contains nine root files including `index.html`, WebAssembly, game data, JavaScript, audio worklets and images. Never upload the repository or a server executable.
3. Recommended settings are **Embed in page**, 960 × 540, fullscreen available, Click to Play on, scrollbars off and desktop support. Leave SharedArrayBuffer support off for this single-threaded build. Save and preview before making the page public.
4. Put “3–5 simultaneous players. Requires an active session and the organizer's current WSS address” above the play instructions. Share the temporary address directly with invited testers. Do not put a transient URL in the source or permanent page description.
5. Perform the hosted acceptance check below. Publish only when satisfied. If using GitHub Pages instead, deploy only the nine static files at the chosen site path. Use the same separate WSS server.

## Windows session for hosted HTTPS play

**This step creates public access. Only the organizer should run it, after approval.** A [Quick Tunnel](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/) provides a temporary hostname without a paid plan, domain, account or router rule. Cloudflare [supports WebSocket upgrades](https://developers.cloudflare.com/cloudflare-one/faq/cloudflare-tunnels-faq/). The tunnel carries the game socket only.

1. Check with `Get-Command cloudflared`. If missing, run the following in PowerShell and approve the installer. Reopen PowerShell and run `cloudflared --version`. If WinGet is unavailable, use the [official Windows download](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/downloads/).

```powershell
winget install --id Cloudflare.cloudflared --exact --source winget
```

2. In terminal A, use the dedicated server command in **Run locally**. Confirm the console reports `Listening on ws://127.0.0.1:7001`. If binding fails, stop here. Verify the listener belongs to this Godot process before forwarding. The hosted page replaces the local static server.
3. In terminal B, **only once authorized**, run exactly the command below. Forward only TCP 7001 on loopback. Never point the tunnel at a folder, HTTP development server, debugging port or credential service.

```powershell
cloudflared tunnel --url http://127.0.0.1:7001
```

4. Find the generated `https://…trycloudflare.com` address in terminal B. Change only the scheme to `wss://`. Paste that URL into **WebSocket server URL** in every hosted game window, without adding port 7001. Use the editable field inside the game frame. The parent page's query string may not reach the frame.
5. Keep both terminals open. Test three browsers including one outside the host network. Check the secure socket handshake, leader, Ready, a full ending and rematch. Check browser audio after a click, fullscreen, reconnect errors and developer console errors. If it fails, verify the server locally, the current hostname, the tunnel process and network restrictions. Never fall back to plain WS from HTTPS.
6. End the session with Ctrl+C in **B first**, then **A**. Confirm a new connection fails. Anyone with the URL can attempt to join. There is no session password, persistence or uptime guarantee. A restart changes the address and an interrupted connection can reset a match.

## Regression checks

Run `& $console --headless --script res://tests/roster_test.gd -- --websocket` for the dedicated listener on TCP 7101. Omit `-- --websocket` for ENet. Both exercise 3–5 seats, permissions, private state, four victory paths, rematches and recovery.

## Production release verification · Milestone 14

December 12, 2026. Chrome 158.0.8127.108 loaded the unmodified single-threaded release from a loopback HTTP server. Separate browser profiles used external mouse and keyboard input. No test script was injected into the game. The same nine production files were packaged and individually compared by SHA-256. The ZIP is 9,778,207 bytes, SHA-256 `9E770A70EC8A6895352BD9561C53BBAD76D166A04740FA5C88F6B572B39D13B5`. Recheck after any rebuild.

- Three clients joined, read cards, readied, played through Checkout, questioning, timeouts, discussion, skip voting and Shift Events. A deliberate disconnect in Round 3 returned the group to the lobby.
- A fourth browser joined and the departed client rejoined. The four-player match included a successful haunt. The eliminated customer used the private 20-second Snack Aisles puzzle while living turns continued under Unexpected Delivery. The ghost job raised public readiness to 1/9 at the next blackout. Two of three living players banished the yokai. All four clients displayed the human victory and received new cards after lobby return.
- Inspected role privacy, status, gameplay and meeting layouts including a 960 × 540 mute check. Chrome reported running Web Audio at 48 kHz. No game exceptions or rendering errors appeared in the sampled browser logs. Native suites cover five seats and all four endings. Test the actual sound by ear and scroll long logs and rosters during manual review.
- The game and server were tested locally only. WSS, itch.io access, a five-browser match and the final recording still require verification. See [PLAYTEST.md](PLAYTEST.md).

## Earlier instrumented verification

On December 12, 2026, three independent headless Chrome 158.0.8127.108 profiles loaded an instrumented single-threaded Web release via local HTTP and connected to the native dedicated server over WS. A temporary test driver used the client controls and action methods. The playable export excludes this driver. The clients saw three private tasks each, food only for humans, the Ready gate, movement, Entrance baskets, Checkout scanning, five recorded interactions, Speed Checkout, two blackouts, discussion and voting. Readiness rose to 1/6 and stayed there after the fake checkout. All three reported the visible “Only one human remains” ending and new role cards with readiness reset on the next deal.

Native WebSocket regression tests cover all four endings and ghost participation with four and five seats. A three-player elimination is terminal. This earlier test did not verify public hosting or browser ghosts.
