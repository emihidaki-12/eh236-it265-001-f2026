---
layout: default
title: "Final Game Design Document — YAKIN: Night Shift"
---

# YAKIN: Night Shift
**Final Game Design Document · Konbini Studio**

Emi Hidaki · NJIT · IT265 — Game Architecture and Design · Fall 2026

[Play on itch.io](https://emihidaki.itch.io/yakin-night-shift) · [IT265 homepage](./index.html) · [From the treatment to the final game](#evolution)

**Completed digital prototype** · 3–5 simultaneous players · Host-provided WebSocket server required

## Contents

1. [Overview](#overview)
2. [Gameplay and mechanics](#gameplay) · [Example round](#example)
3. [Story, setting and characters](#story)
4. [Levels and game world](#world)
5. [Interface and controls](#interface)
6. [Artificial intelligence](#ai)
7. [Technical design](#technical)
8. [Game art and audio](#art)
9. [Design evolution](#evolution)
10. [Current prototype and future vision](#future)
11. [References](#references)

## 1. Overview {#overview}

**Pitch.** It’s the night shift at a Japanese convenience store. Somebody asks what you would drink with Today’s Special. The employee knows what it is. The human customers know too. If you’re the yokai, you have fifteen seconds to come up with something believable.

I wanted to make a social deduction game where even a normal answer like “green tea” could sound suspicious. Give too much detail and you might help the yokai figure out the food. Give too little and your friends might vote you out.

| Design choice | What it means for the player |
|---|---|
| Genre | Turn-based multiplayer strategy and social deduction with supernatural comedy |
| Audience | Small groups who enjoy party games, bluffing and comparing stories, including players who prefer simple controls |
| Platforms | Desktop web browser on itch.io, with a native Windows LAN option |
| Visual direction | Top-down 2D pixel art, a warmly lit konbini, pastel characters and a purple midnight blackout |
| Flow | Join, read a secret card, take turns working and questioning, survive midnight, then repeat until one side wins |

### Design pillars

- **Make everyday choices suspicious.** Going to Checkout could mean you have a job there. It could also mean you want to follow the employee.
- **Give the group two ways to make progress.** Every question adds evidence. Every real task brings the store closer to opening for the morning shift.
- **Keep people involved.** The yokai plays the same minigames as everyone else. Even an eliminated customer can still finish a shift as a ghost.
- **Keep the horror funny.** I wanted a blackout to feel tense, but I also wanted someone to find out that their existence had just been refunded.

## 2. Gameplay and mechanics {#gameplay}

### Getting everyone into the store

1. The organizer starts the multiplayer server and shares its current secure WebSocket address privately. Keep the server and any tunnel running for the entire session.
2. Each player opens [the browser game](https://emihidaki.itch.io/yakin-night-shift), clicks inside the game, enters a username, pastes the same address and selects **Connect**. Use separate screens so nobody sees another player’s card.
3. The first registered player leads the lobby. The leader can press **Start Game** with 3, 4 or 5 players. The dedicated server takes no seat. Starting locks the roster through the ending.
4. The server deals roles, picks one food, shuffles turn order and assigns private jobs. Read your own card and press **Ready**. Round 1 starts when the entire starting group is ready.

### Roles and information

| Role | Seats | What you know | What you do |
|---|---:|---|---|
| Employee | 1 | Everyone knows who you are. You know the food. | Work, question, vote and stay alive. Only you can enter the Staff Room. Nobody can vote you out. |
| Human customer | 1–3 | You know the food and your own role. You don’t know which customer is the yokai. | Finish real jobs, compare answers and help identify the yokai. |
| Yokai | 1 | You know your disguise and fake jobs. Your card withholds the food. | Blend in, learn from public answers, misdirect the vote and choose when to haunt. |

The employee starts at Checkout. Everyone else starts at the Entrance. The group can see usernames, positions of living players, turn order, phase, countdown, the employee, recorded answers and published readiness. Keep your card, job list and individual progress private. Only the yokai sees its available haunt targets and cooldown. Ballots and blackout choices stay private.

**Today’s Special** stays the same all match. The possibilities are onigiri, melon pan, pudding, instant ramen, dango, egg sandwich, fried chicken and strawberry mochi. Describe the food without naming it. This is a player agreement. The game doesn’t evaluate whether a clue is true or gives too much away.

### One living turn

1. **Move once or stay.** Click a highlighted neighboring room on the [store map](#world) or choose **Stay**. Multiple players can share a room. The employee must leave the protected Staff Room for Checkout on their next turn. Movement locks after this choice.
2. **Do the local job.** An unfinished assignment in that room opens automatically. Finish it, choose **Skip Task** or let time expire. An unfinished job remains available on a later turn. If you have no job there, go straight to questioning.
3. **Ask a question.** If another living player is there, select one and click **Ask Question**. The server draws a card, such as “What is its texture?” or “Would you eat it for breakfast?” The target submits a public answer of 1–150 characters. Blank answers are rejected. Nobody can move or advance the turn while waiting.
4. **Pass control automatically.** The history records the round, both names, question and answer or *No Response*. If alone, you skip questioning. After the last living seat acts, midnight begins. The original order repeats each round, skipping eliminated seats.

### Jobs and Store Readiness

Everyone gets three different rooms. Only the employee can draw a Staff Room job. Tasks belong to their original owners. You can’t repeat a completed job for credit. Fake jobs work exactly like real ones on screen, but add zero to the shared count. Puzzle contents are independent of Today’s Special.

| Room and minigame | How to complete it |
|---|---|
| Entrance · Organize Shopping Baskets | Pick up one basket, click Stack and repeat until all three are back. |
| Checkout · Scan Products | Click each of the five products once, in any order. |
| Snack Aisles · Restock Shelves | Match four snacks to shelves. For example, put gummy bears with candy. |
| Drinks Section · Organize Beverages | Sort four drinks into juice, soda, tea and dairy. |
| Storage Room · Count Inventory | Count the requested product among twelve items and select its quantity. |
| Restroom · Clean the Restroom | Find and click all five dirt spots. |
| Staff Room · Security Check | Memorize four digits during a 2.6-second preview, then repeat them in order. A wrong entry restarts the sequence preview. |

![Checkout puzzle with individual product buttons and a timer](yakin/puzzleCheckout.png)

*At Checkout, each scan removes a product. Other players don’t see whether this job contributes to readiness.*

| Starting players | Humans including employee | Real jobs required | Fake jobs |
|---:|---:|---:|---:|
| 3 | 2 | 6 | 3 |
| 4 | 3 | 9 | 3 |
| 5 | 4 | 12 | 3 |

Readiness is 100 × completed real jobs ÷ required jobs. The target stays fixed even after an elimination. Your checklist updates immediately. The public total updates at the start of blackout so the group can’t simply watch the bar after each player’s turn. The exception is the final real job, which ends the game immediately. The server compares exact counts regardless of the percentage displayed.

### Shift Events

Round 1 is the Opening Shift with standard rules. From Round 2, the server draws one event per round from a shuffled deck. Consecutive repeats are prevented. The event banner tells everyone what changed.

| Event | Rule for this round |
|---|---|
| Quiet Night | Standard rules. |
| Speed Checkout | Respond to questions in 5 seconds. Scanning time stays the same. |
| Yes or No Only | A special set of questions uses Yes and No buttons. |
| Security Camera | Once at most per match, the employee privately learns whether one randomly selected living customer is the yokai. |
| Yokai Brain Freeze | Every living player gets 8 seconds to move. |
| Unexpected Delivery | Living players get 30 seconds per job. Ghosts keep their normal timer. |

### Midnight, voting and resolution

![Dimmed map with a human player’s private PASS button and the updated readiness total](yakin/blackout.png)

*The human player sees PASS. The floating spirit signals midnight to everyone without identifying the disguised player.*

1. **Collect private choices.** Normal turns pause. Each living human submits **PASS**. The yokai can pass or choose **HAUNT** against one living human in its room. The Staff Room is safe. A successful haunt forces a pass at the following blackout. The target stays pending during discussion and voting.
2. **Discuss.** Living players have 30 seconds to compare the history and positions through public text chat. Messages are limited to 150 characters and one per second. For example, ask why someone followed the employee instead of heading toward an unfinished job.
3. **Vote privately.** At voting start, count every living voter, including the employee and yokai. Choose another living customer or **SKIP**. No self-votes. The employee votes normally and has no tie-breaking power.
4. **Count and check victory.** A strict majority is half the living roster rounded down, plus one. Three voters need two votes, four need three and five need three. Skips and timeouts leave that threshold unchanged. A tie or a plurality below it removes nobody. Publish totals without voter names, remove any banished player and immediately check the endings below.
5. **Resolve the pending haunt only if play continues.** After the five-second voting results, cancel a haunt against an already banished target without choosing a replacement. Otherwise remove a valid victim, apply cooldown and announce their username with a random elimination gag. A pass or canceled haunt causes no cooldown. Report the haunt separately from the vote.
6. **Check victory again.** If nobody won, start the next round. A win at any point stops the clocks, questions, puzzles, ballots and pending actions.

| Check in server order | Winner | Trigger |
|---|---|---|
| 1 | Humans | The vote banishes the yokai. Even a pending haunt on the employee is canceled. |
| 2 | Humans | Every real job is complete, including any finished by ghosts. |
| 3 | Yokai | The employee has been eliminated. |
| 4 | Yokai | Only one human remains alive with the yokai. |

A successful haunt draws **Cursed Onigiri**, **Ramen Possession** or **Haunted Receipt**. These are text punchlines with no extra abilities. When no one dies, the lights come back on and everyone survives. If the vote already removed someone, the game can report no further eliminations.

### Ghosts

An eliminated human stays connected as a spectator if the match continues. Choose an unfinished job and travel directly to it privately. Ghosts keep completed work, use an independent 20-second puzzle clock and never take up a living turn. They cannot ask, answer, join discussion, vote or submit blackout actions. A ghost can complete the winning job. In a three-player game, losing either human already ends the match.

### Timers and timeouts

| Phase | Default seconds | When time runs out |
|---|---:|---|
| Movement | 15 | Stay, or automatically leave the Staff Room for Checkout. |
| Task | 20 | Close the attempt and leave the job unfinished. |
| Question selection | 10 | Choose a random eligible neighbor. |
| Response | 15 | Record No Response and continue. |
| Blackout | 15 | Missing actions become PASS. |
| Discussion | 30 | Open the ballot. |
| Voting | 20 | Missing ballots count as SKIP. |
| Voting results | 5 | Resolve the pending haunt if the game is still active. |

The server rejects late or duplicate submissions. Phases can finish early when everyone required has acted, except discussion and voting results. Movement and response timeouts can trigger public jokes. Task jokes stay private. No joke removes progress or eliminates anyone.

### Example round {#example}

Here’s an example I made up to explain the rules. In a four-player opening shift, the food is strawberry mochi. Aki is the employee, Jo and Ren are human customers and Kai is the yokai. Only the reader knows all four roles.

1. **Jo** stays at the Entrance and stacks three baskets. Ren and Kai are still there. Jo picks Kai, who gets “Is it sweet or salty?” Kai guesses “Sweet.”
2. **Aki** stays at Checkout and scans five items. Nobody else is there yet, so the turn ends automatically.
3. **Ren** moves from the Entrance to the Snack Aisles. Ren has no assignment there and is alone. The turn passes immediately.
4. **Kai** moves from the Entrance to Checkout and finishes a fake scanning job. Kai has to question Aki. Asked about texture, Aki says “Soft and a little stretchy.”
5. **Midnight.** The meter shows 2/9. Three jobs were played, but only two were real. The humans pass. Kai privately targets Aki. In discussion, Jo points out that Kai followed Aki. Ren thinks “Sweet” could have been a lucky guess.
6. **Vote.** Kai gets two votes, Jo gets one and one player skips. Three votes were needed, so nobody is banished. After results, Kai’s haunt eliminates Aki. The employee is gone, so the yokai wins even though two human customers remain.

If one more person had voted for Kai, the humans would have won before the haunt. That’s why the last conversation matters.

### Options, disconnects and replay

The leader selects **Return to Lobby** after the reveal. People can leave or join before the next deal. A new match recalculates the roster, readiness target, roles, food, jobs and turn order. If a registered player disconnects during play, the server returns the remaining group to the lobby. Leadership follows registration order. Losing the server disconnects clients. Rejoin a running server to start fresh.

Players can adjust sound, choose how to connect and decide when to start within the player range. Timing rules are configured in code. There’s no saved match, resume feature, replay viewer, cheat menu or documented hidden Easter egg. The jokes are part of ordinary play.

### Physics, objects, actions and economy

A doorway determines whether you can move. Sharing a room determines whom you can question or haunt. There’s no collision simulation, aiming or reflex combat. Products, dirt spots and baskets are clickable puzzle objects. Scanning a product clears a task step without adding money or stock to a player inventory. The main resources are time, information and access to rooms. There’s no currency, shop upgrade system or trading.

## 3. Story, setting and characters {#story}

A Japanese convenience store, or konbini, is open late. There are baskets by the door, rows of drinks and a register waiting for the next customer. The employee and customers have to get the store ready for morning. One of those customers is a yokai, a supernatural being hiding in plain sight.

I like how the same store can feel completely different without changing the layout. During a turn, two people standing by the register can trade clues. When the lights go out, standing that close might be the worst decision the employee made all night.

- **Employee.** A mint cap and uniform make this public role easy to spot. The employee can retreat to the back office, but has to come back out next turn.
- **Customers.** Small pixel characters have different hair, clothes and accessories, including a yellow hat and blue glasses. Players supply their own personalities through their answers.
- **Yokai.** A normal customer appearance hides its identity. Its abilities come from bluffing and a private haunt. The horned character is associated with a specific player only in the finale.
- **Ghosts.** A pale spirit represents the afterlife. Eliminated humans can keep working privately without putting a new public target on the map.

The story comes from who stood together, what they said and who survived. There are no scripted character biographies, story chapters or cutscenes.

## 4. Levels and game world {#world}

### One store, eight two-way connections

```text
 Staff Room        Storage Room        Restroom
     |                  |                  |
  Checkout ------- Snack Aisles ----- Drinks Section
          \             |             /
           \            |            /
            +------- Entrance ------+
```

Each line is a two-way route. The Entrance connects directly to all three middle rooms. Checkout and Drinks Section have no direct link. The upper rooms each have a single way in and out. Only the employee can use the Staff Room route.

| Area | What the room adds to play |
|---|---|
| Entrance | Baskets and glass doors mark the customer spawn. Staying to stack baskets can create an immediate question. |
| Checkout | The employee starts by the register. Scanning here often brings customers close to the person the yokai wants to haunt. |
| Snack Aisles | Shelves anchor the central crossroads. Restocking here gives you four possible exits next turn. |
| Drinks Section | The drink display doubles as a sorting station on the way to the Restroom. |
| Storage Room | Boxes of supplies sit off the main floor. Counting inventory costs a detour through the aisles. |
| Restroom | Cleaning takes you to a dead end. Anyone following you has to come through Drinks. |
| Staff Room | The security terminal offers the employee a memory puzzle if assigned, plus a temporary refuge even without a task. |

There’s no fixed route or sequence of levels. Jobs suggest where to go, while other people give you reasons to change plans. Later rounds change the pressure through events. In a short movement round it helps to plan your next click while somebody else plays.

The lobby instructions, private card, highlighted rooms, puzzle prompts and normal opening round introduce the rules. There’s no separate tutorial level.

## 5. Interface and controls {#interface}

### Screen flow

```text
Animated title and connection
             |
           Lobby <---------------------- Return to Lobby
             |                                  ^
     Private card and Ready                     |
             |                             Final reveal
             v                                  ^
    Board and movement ---- winning job --------+
             |                                  |
    Local puzzle if assigned                    |
             |                                  |
    Question and answer if together             |
             |                                  |
    Next living turn or blackout                |
             |                                  |
    PASS / HAUNT -> Discussion -> Vote -> Check win
                                           |
                                    Results and haunt
                                           |
                                   Check win again
                                           |
                                Next round if ongoing
```

Elimination branches into spectator view and private ghost jobs while the living group continues. A disconnect can interrupt this flow and reopen the lobby.

![Opening shift with three mint movement choices, yellow task markers, player order and public history](yakin/board.png)

*From the Entrance I can stay to organize baskets or move to any mint room. The yellow exclamation marks show my own assignments.*

### Reading the screen

- **Title and lobby.** The animated storefront sits beside username and connection fields. The roster shows occupancy and who can start. Read your role privately before clicking Ready.
- **Board.** The fixed overhead view keeps all seven rooms visible. The side panel shows round, phase, seconds, active player, living count, turn order, location, role and the food when authorized. The public progress bar is separate from your task list. Scroll the history to compare earlier answers.
- **Puzzle and questions.** Click the labeled objects or category buttons. Follow the prompt, progress count and correction messages. Pick a nearby name to ask. When targeted, type and submit an answer or use the binary buttons during Yes or No Only.
- **Midnight and meeting.** The store dims and the action panel switches to private choices. Discussion brings together the roster, records and chat. Type a message and send it. During voting, select a name or SKIP and submit once.
- **Elimination and ending.** Results name the eliminated player. If play continues, spectators can select an unfinished task and use the ghost travel control. At game over, the lineup reveals roles alongside the winning reason, round, living count, food, readiness and records. Only the leader sees the lobby return button.

![Voting interface showing the roster, question history and ballot controls](yakin/voting.png)

*Players can reread the answers while deciding how to vote. The group sees the tally only once voting ends.*

### Controls and accessibility

Use the left mouse button for rooms, menus and puzzle choices. Use the keyboard for your name, server address, answers and chat. Click inside the embedded game to give it focus. The countdown becomes more noticeable in its last five seconds. Text labels, counts and prompts supplement colors and sound. Mute and the volume slider are available in the game.

The 1360 × 765 view scales proportionally. On a small browser frame the text gets smaller, so a larger desktop window is preferable. Timed typing can still be difficult. Full keyboard-only navigation, screen reader support and phone layouts haven’t been verified.

## 6. Artificial intelligence {#ai}

The person playing the yokai decides when to follow someone, how much to say and whether to risk a haunt. Human players interpret the answers. There are no computer opponents, friendly NPCs or bots to fill an empty lobby.

The server shuffles cards and jobs, selects events, checks rooms and enforces deadlines. Choosing a random nearby respondent after a timeout is a fallback rule. It doesn’t model suspicion or learn from earlier answers. A list of doors handles movement without pathfinding.

## 7. Technical design {#technical}

I developed the prototype on Windows using Godot 4.8, GDScript, Git and PowerShell. Godot’s 2D scenes use the GL Compatibility renderer. The menu, private reveal and board use separate scenes, while scripts handle puzzles, meetings and networking. The target is a desktop computer with a mouse, keyboard and WebGL 2 browser. I haven’t established minimum CPU or memory requirements.

### Multiplayer architecture

```text
GitHub Pages                         itch.io (HTTPS)
  | course site and GDD                | game files
  +---------- play link -------------> |
                                       v
                            3–5 browser clients
                                       |
                              secure WebSocket
                                       |
                           Cloudflare Tunnel*
                                       |
                          native Godot server
                           (no playing seat)

* Session hosting option. The organizer keeps it running.

Separate native LAN session
2–4 native clients <-- ENet --> native playing host
```

**itch.io hosts the browser build. The organizer runs the match.** The single-threaded Web export has an index page and supporting files packaged together at the ZIP root. Opening the page loads the client. It can’t start a listener. An HTTPS page needs a reachable secure WebSocket (WSS) endpoint. A Cloudflare Tunnel can forward that traffic to the organizer’s local WebSocket listener on port 7001. A temporary address can change between sessions, so the host shares it directly with the group.

On a LAN, a Windows player can host with ENet on port 7000 and others join using the host’s IP. This host also plays. Browser clients cannot join an ENet listener. Both paths use Godot’s MultiplayerAPI and the same rule checks.

### Authority and privacy

The server is peer 1. The lobby leader can request the start or return, but the server decides whether the request is valid. It checks whose turn it is, elapsed time, location, job ownership and whether an action was already submitted. The server keeps the complete deal, votes and pending target. Each client receives public state plus its own permitted information. Only the finale publishes the full role list and food together. This design assumes a trusted organizer. Players can still give away clues in their own messages or show each other their screens.

### Quality assurance

I used separate checks for game rules, networking, layout and browser play. For example, a test can confirm that a fake scan earns zero credit, while a browser session shows whether the puzzle actually fits over the board and accepts clicks. The [release notes](https://github.com/emihidaki-12/eh236-it265-001-f2026/blob/main/yakin-night-shift/BROWSER.md) and [playtest checklist](https://github.com/emihidaki-12/eh236-it265-001-f2026/blob/main/yakin-night-shift/PLAYTEST.md) record the local work. The [prototype status](#future) separates that evidence from the later upload.

## 8. Game art and audio {#art}

![Night storefront, crescent moon, floating spirit and browser connection form](yakin/title.png)

*The storefront is still bright after dark. The connection field in this local test capture shows the loopback default. Players on itch.io need the host’s current secure address.*

I used small, blocky shapes for the characters, lettering, shelves, coolers and products. Godot draws the original pixel art in code. The warm windows and pink stripes make the konbini look inviting, while the skyline and little floating ghost hint at the night ahead. Stars blink, the sign changes brightness and characters bob slightly on the board.

The art has a gameplay rule too. Customer styles follow public seat order. A secret role can’t change someone’s hair, outfit or idle animation and accidentally give them away. During blackout the whole store darkens. At the end I can finally show which character was the yokai.

![Yokai victory in round two with the revealed character lineup, final tally and readiness at two of six](yakin/victory.png)

*This vote removed a human customer. With only the employee left on the human side, the yokai won immediately.*

Short synthesized sounds mark clicks, joining, movement, scanning, task completion and the countdown. Descending notes signal midnight. A haunt and the two endings have distinct cues. The browser waits for player interaction before playing audio. Local puzzle sounds give feedback without broadcasting another person’s job. The prototype uses effects and short musical cues without a continuous soundtrack.

## 9. Design evolution {#evolution}

### From watching customers to playing alongside them

My earliest idea had the employee watching for unusual customers entering the store. During the [concept workshop](module02-workshop/selection_and_scope.html), JL suggested putting everyone inside together and making one customer the yokai. I liked that because the customers suddenly had something important to do. They could talk to each other, make mistakes and convince the employee to trust the wrong person.

In my [one-page treatment](module02-workshop/one_page_treatment.html), the customers would warn the employee and the employee would defeat the yokai. That gave me a premise, but it still left two questions from [peer feedback](module02-workshop/peer_feedback.html). How could the yokai eliminate somebody without giving itself away? What evidence would the other players actually have?

### What the physical game added

The early plan used role cards, clues, tokens and a paper store. By [Module 8](Module-008-Dev-Log.html), I had completed a physical playthrough and documented movement, Today’s Special question cards, blackouts, voting and the same-room requirement. Keeping track of positions, turns and eliminations was one of the challenges I wrote about.

The food gave everyone a shared subject. If two people disagree about whether something is crunchy, I can go back to that answer later. The room rule also gives the group a second kind of evidence. Who had the opportunity to haunt someone? Being nearby is suspicious, but a perfectly innocent player might have had a reason to be there.

### What changed when I built it in Godot

| Stage | Change | Why it matters |
|---|---|---|
| Early digital prototype, milestones 1–5 | LAN lobby, private cards, shared board, recorded questions and blackout actions took over work previously handled at the table. | The group can check where people are and what they said. Everyone submits a private midnight action, so taking an action doesn’t identify the yokai. |
| Voting and timing, milestones 6–7 | I moved away from the early design’s highest-vote rule and employee tie-break. I added a strict majority, mandatory nearby questions and automatic turn endings. | A split group can leave everyone alive. The employee has to persuade others. Players can’t avoid every question by immediately ending a turn. |
| Tasks and ghosts, milestones 8–9 | I added a second human win condition, then turned room jobs into playable puzzles. Ghosts keep their original jobs. | Players have a reason to move even when they don’t want to question anyone. Losing a customer doesn’t make 100% impossible. |
| Events and group size, milestones 10–11 | Later rounds get changing rules. Setup supports three through five players and uses the actual roster for jobs and votes. | A smaller group can play. A three-person match is especially unforgiving because one wrong elimination can end it. |
| Browser and presentation, milestones 12–14 | A separate WebSocket server supports the browser build. I added pixel art, animation and audio, then tested and packaged the release for itch.io. | Players can open a link and join from separate browsers. The organizer still has to provide a live session. |

One small change shows why I couldn’t just copy every tabletop rule onto a screen. Suppose the public meter went up right after I scanned five products. Everyone watching would have a good reason to believe I was human. Now my checklist changes right away, but the group usually sees several players’ work combined at midnight. Players can still make deductions from the total. They have to think about who could have contributed.

## 10. Current prototype and future vision {#future}

**Implemented.** All 14 development milestones are represented in the completed prototype. A group can play from lobby to reveal, return to the lobby and deal a fresh shift. The browser release is available on itch.io.

**Tested.** The local milestone records report eleven passing regression scripts and a dedicated WebSocket roster run. Native ENet and WebSocket tests covered 3–5 players, and native tests covered all four endings. Local Chrome sessions exercised the release with three and four players, including a private ghost job. The earlier three-client browser integration run also reached a fresh deal. After those local notes were written, I uploaded the game and successfully playtested it through itch.io.

**Limits of that evidence.** The hosted playtest doesn’t establish that every ending, browser or group size was tested online. The game depends on a live server. A dropout interrupts the match. The prototype has no matchmaking, solo practice mode or mid-match recovery.

**What I’d try next.** I’d start by comparing three-player and five-player sessions. I’d record how many rounds each match lasts, how often the first vote ends it and how many jobs get finished. That would help me decide whether smaller groups need more time to collect clues. I’d also like to try a practice turn that teaches movement, one task and a question before a real deal, and test larger text in smaller browser windows. These are ideas for a future version.

## 11. References {#references}

### Concept and physical prototype

- [Original pitch cards](module02-workshop/pitch_cards.html) · [Selection and scope](module02-workshop/selection_and_scope.html) · [Peer feedback](module02-workshop/peer_feedback.html)
- [Original Design Treatment](module02-workshop/one_page_treatment.html)
- [Physical prototype rules and complete playthrough record in Module 8](Module-008-Dev-Log.html). This log summarizes the physical version. A separate physical rulebook isn’t included in this repository.
- [Early digital design notes at milestone 4](https://github.com/emihidaki-12/eh236-it265-001-f2026/blob/6fbfa4e/yakin-night-shift/AGENTS.md)

### IT265 development logs

- [001](Module-001-Dev-Log.html) · [002](Module-002-Dev-Log.html) · [003 — Balance](Module-003-Dev-Log.html) · [004 — Look and feel](Module-004-Dev-Log.html) · [005 — Cards and movement](Module-005-Dev-Log.html)
- [008 — Architecture](Module-008-Dev-Log.html) · [009 — Interfaces](Module-009-Dev-Log.html) · [010 — Digital prototyping](Module-010-Dev-Log.html) · [011 — Godot and showcase planning](Module-011-Dev-Log.html)

### Final project and format

- [Recommended Game Design Document Outline](https://github.com/saeidzebardast/game-design-document/blob/master/game-design-document-outline.md)
- [IT265 repository](https://github.com/emihidaki-12/eh236-it265-001-f2026) · [Godot project and README](https://github.com/emihidaki-12/eh236-it265-001-f2026/tree/main/yakin-night-shift) · [Development milestones](https://github.com/emihidaki-12/eh236-it265-001-f2026/blob/main/yakin-night-shift/AGENTS.md)
- [Play YAKIN: Night Shift](https://emihidaki.itch.io/yakin-night-shift) · [Konbini Studio course homepage](https://emihidaki-12.github.io/eh236-it265-001-f2026/)

All screenshots are from the project’s local browser captures. They show different test sessions.
