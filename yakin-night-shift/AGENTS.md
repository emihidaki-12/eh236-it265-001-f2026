# YAKIN: Night Shift — Development Guidelines

## 1. Project Overview

- **Game title:** YAKIN: Night Shift
- **Studio:** Konbini Studio
- **Developer:** Emi Hidaki
- **Course:** IT265 — Game Architecture and Design
- **Genre:** Social deduction, strategy, supernatural comedy
- **Platform:** Windows PC
- **Game engine:** Godot 4.8
- **Programming language:** GDScript
- **Renderer:** GL Compatibility
- **Game style:** 2D top-down
- **Multiplayer:** Turn-based LAN multiplayer
- **Number of players:** 5
- **Networking:** Godot ENet multiplayer API

These rules describe the intended game. See the development roadmap for implementation and testing status.

## 2. Core Game Concept

YAKIN: Night Shift is a five-player, 2D, turn-based LAN multiplayer social deduction game set inside a Japanese convenience store.

The game combines:

- Social deduction.
- Secret roles.
- Bluffing about Today's Special.
- Convenience store tasks and minigames.
- Strategic movement.
- Midnight supernatural attacks.
- Majority voting.
- Timed gameplay phases.

The humans must prepare the convenience store for the morning shift while identifying and surviving the yokai.

Movement should have a meaningful purpose beyond questioning other players. Players must travel between different areas to complete their assigned tasks.

The digital prototype is based on the physical board game developed throughout the semester and draws on Japanese folklore and supernatural comedy.

## 3. Player Roles

### Employee (1 player)

- The employee's role is public.
- Knows Today's Special.
- Can access the staff room.
- Cannot remain inside the staff room for two consecutive rounds.
- Can vote but cannot be voted out. Has no tie-breaking power.
- Must survive and help identify the yokai.

### Human Customers (3 players)

- Their identities remain private.

- Know Today's Special.
- Can move between connected public areas.
- Can ask and answer questions.
- Can discuss suspicious behavior.
- Can vote to eliminate a suspected yokai.

### Yokai (1 player)

- Disguised as a regular customer.
- Its identity is secret.
- Does not know Today's Special.
- Must bluff when answering questions.
- Can haunt eligible players during midnight blackouts.
- Cannot haunt during two consecutive blackouts.
- Cannot enter the employee-only staff room.
- Attempts to avoid detection and eliminate the employee.

## 4. Today's Special

At the beginning of the game, the host randomly selects a convenience store food item.

All human players receive this information privately. The yokai does not receive the selected food.

Possible food items:

- Onigiri
- Melon pan
- Pudding
- Instant ramen
- Dango
- Egg sandwich
- Fried chicken
- Strawberry mochi

Players must answer questions about the food without directly revealing its name.

For the initial digital prototype, Today's Special remains the same throughout the match.

## 5. Convenience Store Map

The game takes place inside a Japanese convenience store with seven areas:

- Entrance
- Checkout
- Snack aisles
- Drinks section
- Storage room
- Restroom
- Staff room

The staff room is restricted to the employee and is protected from yokai attacks.

Use bidirectional connections between areas. The employee starts at Checkout and all four customers start at Entrance.

Players select a connected area and their character moves to that location.

The exact room connections should be defined in a reusable data structure and can be adjusted during development.

## 6. Game Setup

1. One player hosts a LAN game.
2. Four additional players join using the host's IP address.
3. The host starts the match.
4. The host randomly assigns player roles.
5. Today's Special is privately distributed to human players.
6. The host randomizes the turn order and privately assigns tasks.
7. Each player reviews their private role and objective. Begin Round 1 when all five are ready.

## 7. Store Readiness and Tasks

Introduce a shared Store Readiness progress system.

- Each human receives three randomly assigned tasks.
- There are initially 12 required tasks across the four humans.
- Tasks are assigned to specific rooms.
- Players must physically occupy the correct room to complete a task.
- Customers cannot receive Staff Room tasks.
- Each completed human task contributes toward Store Readiness.
- Store Readiness is publicly visible.
- Individual task assignments remain private.
- Completed tasks cannot be repeated to generate additional progress.
- The yokai receives a fake task list and can interact with the same minigames.
- Yokai tasks do not contribute toward Store Readiness.
- Do not publicly identify which player's task increased Store Readiness.

Reaching 100% Store Readiness is an additional human victory condition.

Task quantities and difficulty should be configurable for future balancing.

## 8. Room-Specific Tasks

Plan the following convenience store minigames:

### Checkout — Scan Products
Match products to their correct prices or scan the correct products.

### Snack Aisles — Restock Shelves
Sort snacks and food products into their correct categories.

### Drinks Section — Organize Drinks
Sort beverages by category or color.

### Storage Room — Inventory Check
Count products inside delivery boxes and submit the correct quantity.

### Restroom — Cleaning Duty
Click dirty spots to clean them.

### Entrance — Collect Shopping Baskets
Collect and return misplaced shopping baskets.

### Staff Room — Security Inspection
Complete a simple security inspection or shift report.

This task is exclusive to the employee.

Initially implement simple functional task interactions before developing detailed minigames and artwork.

Tasks must not reveal Today's Special to the yokai.

## 9. Revised Turn Structure

Each living player's turn follows these phases:

1. Movement.
2. Store task interaction, if an unfinished assigned task is available in the current room.
3. Mandatory questioning, if another living player occupies the same room.
4. End Turn.

Players can move to one connected area or stay in their current location.

Movement is locked after entering the task or questioning phase.

If an eligible player is nearby, questioning is mandatory.

The active player cannot intentionally skip a required question.

If nobody is nearby, the questioning phase is skipped automatically.

If no assigned task is available in the current room, the task phase is skipped automatically.

A failed or timed-out task remains incomplete but does not prevent the game from progressing.

End Turn is automatic once all applicable phases finish or time out. Never require a final click or allow a click to bypass a phase.

Preserve the existing Staff Room access and consecutive-round restrictions.

## 10. Mandatory Question System

The host draws one random card per required interaction. Keep a synchronized, scrollable match history with the round, both usernames, question and answer or No Response. Never add private role or food data to history.

Accept custom answers of 1–150 characters. Reject blank or whitespace-only answers. Lock movement and turn advancement while waiting for an answer.

- The active player must question another living player in the same room when possible.
- The selected player must answer within the response timer.
- Both humans and the yokai participate.
- Answers remain public.
- Players should avoid directly naming Today's Special.
- Answers must not be automatically judged as truthful or false.
- Incorrect or suspicious answers are part of social deduction.
- If a response times out, record a public No Response message.
- Continue the turn after the response or timeout.

Questioning should provide meaningful evidence for voting.

### Question Examples

- Is it sweet or salty?
- Is it usually served hot or cold?
- What is its texture?
- Describe it using one word.
- Would you eat it for breakfast?
- Is it something you would microwave?
- What would you drink with it?
- Is it crunchy or soft?

## 11. Midnight Blackout and Voting

After all living players complete their turns, begin the Midnight Blackout.

The blackout consists of the following phases:

1. Private PASS or HAUNT submissions.
2. Group discussion.
3. Private majority voting.
4. Voting resolution.
5. Pending haunt resolution, if the game has not already ended.
6. Victory condition evaluation.
7. Next round, if neither team has won.

Darken the store and pause normal turn controls. Each living human must privately submit PASS. The yokai may pass voluntarily or haunt one other living human in the same room, except in the protected Staff Room. After a successful haunt, the yokai must pass during the next blackout. Show eligibility and cooldown only to the yokai. The host validates every choice and never publishes actions, submission order or the attacker's identity during play.

The yokai's selected haunt target must remain private until the haunt is resolved.

### Funny Elimination Events

Eliminated characters can be transformed into convenience store items or supernatural objects.

Examples:

- **Cursed Onigiri:** Congratulations! You're Today's Special!
- **Ramen Possession:** Your soul is trapped in instant noodles!
- **Haunted Receipt:** Your existence has been refunded!

These events should contribute to the humorous supernatural atmosphere of the game.

For a successful haunt, announce the eliminated username and a randomly selected event. If nobody was eliminated, announce “The lights are back on... Everyone survived!” Keep voting results separate from haunt results.

## 12. Majority Voting Rules

All living players, including the yokai and employee, may vote.

Eliminated players cannot vote.

Players may vote for another living, non-employee player or select SKIP.

Players cannot vote for themselves.

The employee cannot be voted out because their human identity is public.

A player is eliminated only if they receive a strict majority of all living players' votes.

Use the following formula:

`required_votes = floor(living_player_count / 2) + 1`

Examples:

- Five living players: three votes required.
- Four living players: three votes required.
- Three living players: two votes required.

SKIP votes and timed-out votes do not reduce the majority requirement.

If no candidate receives a strict majority, nobody is eliminated through voting.

Do not use the employee as a tie-breaker under the revised rules.

Votes must remain private until voting ends.

Publish final vote totals and the elimination result without linking voters to their ballots.

If the yokai is voted out, humans win immediately and the pending haunt is canceled.

If a human is voted out, evaluate victory conditions before resolving the pending haunt.

If the pending haunt target has already been eliminated through voting, cancel that haunt without selecting a replacement target.

Only a successfully resolved haunt activates the consecutive-blackout cooldown.

## 13. Synchronized Gameplay Timers

Introduce a reusable, host-authoritative timer system.

Initial configurable durations:

| Phase | Duration |
|---|---:|
| Movement | 15 seconds |
| Store task | 20 seconds |
| Question target selection | 10 seconds |
| Question response | 15 seconds |
| Midnight PASS or HAUNT | 15 seconds |
| Group discussion | 30 seconds |
| Voting | 20 seconds |
| Results announcement | 5 seconds |

Timer expiration behavior:

- Movement: stay in the current room. If the Staff Room restriction requires movement, automatically move the employee to a valid connected room.
- Store task: leave the task incomplete.
- Question selection: randomly select an eligible nearby player.
- Question response: record No Response.
- Blackout: automatically submit PASS.
- Discussion: automatically begin voting.
- Voting: automatically submit SKIP.
- Results: automatically advance to the next phase.

Automatically end the active player's turn once all required phases are completed or timed out, so the game cannot become stuck waiting for End Turn.

All clients must display synchronized countdowns.

The host controls timer expiration and phase transitions. A hidden task list or fake task must never be included in public timer updates.

Reject late submissions and duplicate requests.

Advance phases early when all required participants finish, except for discussion and result announcements, which should retain their configured duration.

Timers must reset when starting a new game, disconnecting, or returning to the lobby.

The timer interface should become visually more noticeable during the final five seconds.

## 14. Funny Participation Penalties

Introduce optional humorous public messages for inactivity or timeouts.

Examples:

- Question timeout: Suspicious silence...
- Task timeout: Employee of the month? Definitely not.
- Movement timeout: Caught daydreaming!
- Voting timeout: Too busy eating onigiri to vote.

These messages must not automatically reveal someone's role or classify them as the yokai.

Do not eliminate players or remove Store Readiness progress as punishment for timeouts.

## 15. Eliminated Players and Ghost Tasks

Eliminated players remain connected as spectators.

Eliminated humans should eventually be allowed to complete their remaining assigned tasks as ghosts.

Ghost players:

- Cannot question living players.
- Cannot answer questions.
- Cannot vote.
- Cannot submit blackout actions.
- Cannot reveal private information to living players.
- Do not participate in normal living-player turn rotation.
- Cannot block living-player phase progression.

Ghost task movement and completion must be handled separately from the living-player turn system.

Ghost task activity must not reveal private information or interfere with living-player movement.

Until ghost tasks are implemented, unfinished tasks belonging to eliminated humans must be reassigned to surviving humans so that Store Readiness victory remains achievable.

## 16. Victory Conditions

Humans win if either:

- The yokai is successfully voted out.
- Store Readiness reaches 100%.

The yokai wins if either:

- The employee is eliminated.
- Only one living human remains.

Evaluate victory conditions immediately after any event that can trigger them.

Stop normal gameplay when a victory condition is reached.

Cancel pending timers, questions, votes, and haunt actions.

Display a synchronized victory screen showing:

- Winning team.
- Reason for victory.
- Player roles.
- Today's Special.
- Number of rounds completed.
- Final Store Readiness.
- Return to Lobby option.

Private roles and Today's Special may only be revealed publicly after the game has ended.

## 17. Shift Events

Introduce Shift Event cards only after the core gameplay loop is functional.

Possible events include:

- Speed Checkout — answer within three seconds.
- Yes or No Only — restrict answers to yes or no.
- One-Word Answers.
- Rush Hour.
- Haunted Register.
- Cleaning Inspection.
- Security Camera — a private yes-or-no interaction.

These events should introduce variety without exposing secret roles or preventing normal game progression.

## 18. Multiplayer Architecture

Use Godot's built-in ENet multiplayer API.

The initial prototype must support LAN multiplayer with one host and four clients.

- Default port: 7000.
- Local testing address: 127.0.0.1.
- Maximum connected players: 5, including the host.
- No external servers or matchmaking services.
- No paid dependencies or external AI APIs.

### Host Responsibilities

The host maintains the authoritative game state, including:

- Connected players
- Player IDs and usernames
- Player roles
- Today's Special
- Player locations
- Turn order
- Current game phase
- Phase deadlines, questions and interaction history
- Private task assignments, completion records and Store Readiness
- Blackout actions, pending haunt and cooldown
- Votes
- Eliminations
- Win conditions

Clients send action requests to the host.

The host validates requests before updating the game state.

Only synchronize information that each client is allowed to receive.

Keep ballots, blackout submissions and individual task assignments private. During play, send secret roles and Today's Special only to authorized players. Reveal the full role list and food publicly only on the synchronized game-over screen.

For this prototype, the host is trusted. Do not attempt to implement advanced anti-cheat systems.

Handle connection failures and disconnections gracefully.

## 19. Proposed Project Structure

```text
yakin-night-shift/
├── AGENTS.md
├── README.md
├── project.godot
├── scenes/
│   ├── menus/
│   ├── lobby/
│   ├── game/
│   ├── characters/
│   └── ui/
├── scripts/
│   ├── networking/
│   ├── managers/
│   ├── gameplay/
│   └── ui/
├── assets/
│   ├── characters/
│   ├── environments/
│   ├── ui/
│   ├── audio/
│   └── effects/
└── data/
```

Create folders only when they are needed.

Suggested systems:

- NetworkManager
- GameManager
- TurnManager
- RoleManager
- BoardManager
- QuestionManager
- BlackoutManager
- VotingManager

Avoid unnecessary complexity or excessive abstraction.

## 20. Visual Design

The game should have a cute, cozy Japanese convenience store aesthetic with a slightly spooky atmosphere.

Visual inspiration:

- Japanese konbini culture
- Chibi characters
- Cozy 2D pixel art
- Pastel colors
- Pink and purple tones
- Warm convenience store lighting
- Supernatural nighttime effects

Use simple placeholder graphics during early development.

Prioritize functionality before detailed artwork.

The blackout phase should eventually include darker lighting, purple tones, and supernatural visual effects.

The user interface should clearly communicate:

- Current player
- Current turn
- Player role
- Today's Special, when authorized
- Available actions
- Current location
- Game phase
- Remaining players
- Synchronized countdown and final five-second warning
- Shared Store Readiness and the local player's private tasks

## 21. Development Roadmap

Update the development roadmap to the following:

### Milestone 1 — Main Menu and LAN Lobby
Completed and manually tested.

### Milestone 2 — Game Setup and Private Roles
Completed and manually tested.

### Milestone 3 — Board and Movement
Completed and manually tested.

### Milestone 4 — Question System
Completed and manually tested. Mandatory questioning was added in Milestone 7.

### Milestone 5 — Midnight Blackout
Implemented. Core elimination and spectator functionality manually tested. Some additional edge cases still require verification.

### Milestone 6 — Voting and Victory Conditions
- Add discussion and majority voting phases.
- Integrate voting into Midnight Blackout.
- Resolve voting before pending haunt actions.
- Implement immediate voting and elimination victory checks. Add the readiness trigger in Milestone 8.
- Implement synchronized game-over screens.
- Implement return-to-lobby functionality.

### Milestone 7 — Timers and Mandatory Questioning
- Implement reusable host-authoritative timers.
- Synchronize countdowns across clients.
- Implement automatic timeout behavior.
- Make questioning mandatory when possible.
- Prevent inactive players from blocking game progression.

### Milestone 8 — Tasks and Store Readiness
- Assign private task lists.
- Implement room-specific task interactions.
- Implement fake yokai tasks.
- Implement shared Store Readiness.
- Implement task-based human victory.
- Handle unfinished tasks after human elimination.

### Milestone 9 — Interactive Task Minigames
Implemented with private ghost travel and independent puzzle timers. Task ownership stays with eliminated humans. Publish Store Readiness at blackout only, except for immediate 12/12 victory. Manual testing is deferred to final playtesting.
- Implement room-specific minigames.
- Improve task feedback.
- Implement ghost task participation.

### Milestone 10 — Shift Events and Funny Penalties
- Implement randomized Shift Events.
- Implement humorous timeout messages.
- Balance gameplay duration and difficulty.

### Milestone 11 — Artwork, Sound, and Animations
- Improve the convenience store map.
- Add cute pixel-art characters.
- Add food and ghost tokens.
- Add illustrated question cards.
- Improve the interaction history interface.
- Add supernatural elimination animations.
- Add background music and sound effects.
- Improve menus and victory screens.

### Milestone 12 — Final Testing and Showcase
- Complete multiplayer regression testing.
- Test complete matches.
- Balance timers, tasks, and victory conditions.
- Verify LAN connectivity across separate computers.
- Fix remaining bugs.
- Prepare the recorded project showcase.

## 22. Development Requirements

Preserve the existing Godot 4.8 project and ENet LAN multiplayer architecture.

All authoritative game logic must remain on the host.

Keep private information separate from public multiplayer state.

Keep scripts modular, readable, and beginner-friendly.

Do not modify any other IT265 coursework.

Do not implement multiple milestones simultaneously without approval.

Perform regression testing after each milestone.

Do not automatically commit or push changes.
