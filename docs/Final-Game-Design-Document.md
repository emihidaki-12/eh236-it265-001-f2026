---
layout: default
title: 'YAKIN: Night Shift — Final Game Design Document'
---

# YAKIN: Night Shift

*Someone in this store isn't human...*

**Developer:** Emi Hidaki  
**Studio:** Konbini Studio  
**Course:** IT265 — Fall 2026, NJIT  
**Document version:** 2.0 — Final design and prototype scope

This document describes my vision for the complete game and the digital prototype developed during the semester. Unless otherwise stated, the core rules describe the current prototype. Sections marked **Planned** describe proposed additions to the full game, not features available in the current build.

[Play the prototype](https://emihidaki.itch.io/yakin-night-shift) | [Source repository](https://github.com/emihidaki-12/eh236-it265-001-f2026) | [Studio homepage](./)

## Table of Contents

- [1. Overview](#1-overview)
- [2. Gameplay and Mechanics](#2-gameplay-and-mechanics)
- [3. The Story, Setting, and Character](#3-the-story-setting-and-character)
- [4. Levels](#4-levels)
- [5. Interface](#5-interface)
- [6. Artificial Intelligence](#6-artificial-intelligence)
- [7. Technical](#7-technical)
- [8. Game Art](#8-game-art)
- [Appendix A — Design Evolution and Playtesting](#appendix-a--design-evolution-and-playtesting)
- [Appendix B — Current Digital Prototype](#appendix-b--current-digital-prototype)
- [Appendix C — References and Project Links](#appendix-c--references-and-project-links)

## 1. Overview

### 1.1 Game Concept

YAKIN: Night Shift is a multiplayer social deduction game set inside a Japanese convenience store. Three to five players take part in a night shift, but one of the customers is secretly a yokai, a supernatural creature from Japanese folklore. The humans must prepare the store for the morning shift or identify the yokai before it eliminates them.

I wanted to combine the familiar atmosphere of a Japanese convenience store with the tension of not knowing who to trust. The game is meant to be funny and suspicious rather than genuinely frightening. Players have something to do during their turns besides talking: they complete small store-related challenges, observe other players and exchange clues about a secret food called Today's Special.

The full game vision is a replayable social experience with multiple store layouts, different supernatural threats, optional practice modes and cosmetic customization. The current prototype focuses on one complete playable store and one hidden yokai role.

### 1.2 Genre

The primary genre is turn-based multiplayer social deduction, with strategy, casual minigames and supernatural horror-comedy elements. The conflict comes from bluffing, observation and group decisions rather than reflex-based combat.

### 1.3 Target Audience

The intended audience is teenagers and adults who enjoy party games, deduction games, Japanese culture and casual pixel-art games. Players do not need experience with action games. Short instructions, readable interfaces and simple mouse interactions should make the game approachable to new players, while hidden information creates depth for returning players.

### 1.4 Game Flow Summary

Players open the title screen, enter a name and connect to a multiplayer server. The lobby leader starts a match once three to five players are connected. Each player privately receives their role and tasks, then confirms readiness. Players take turns moving, attempting tasks and asking questions. Once all living players have taken a turn, the blackout and meeting phases occur. The game repeats this cycle until a victory condition is reached. Players can then return to the lobby for another match.

### 1.5 Look and Feel

The game uses a 2D pixel-art style inspired by Japanese convenience stores at night. The store should feel welcoming, with recognizable shelves, drinks, snacks and checkout counters. Dark purple tones, pastel colors and neon lighting contrast with the supernatural events. Blackouts change the mood without making the interface difficult to read. Humorous elimination messages keep the experience playful.

## 2. Gameplay and Mechanics

### 2.1 Gameplay

#### Game Progression

A match progresses through rounds rather than a traditional campaign. Humans gradually complete their tasks while the yokai attempts to create confusion and reduce the number of living humans. Starting in round two, randomized Shift Events can change the conditions of a round. Each match begins with a fresh role assignment and task distribution.

**Planned:** The full game could include unlockable store layouts and cosmetic rewards across matches. These would not provide competitive advantages.

#### Mission/Challenge Structure

Each human receives three real tasks. The yokai receives three fake tasks to maintain its disguise. The total number of real tasks is fixed at the beginning of the match: six for three players, nine for four players and twelve for five players. Completing real tasks contributes to store readiness; fake tasks do not. Personal progress updates immediately, while public readiness is normally revealed in batches at the beginning of a blackout. Reaching full readiness triggers human victory immediately.

The deduction challenge centers on Today's Special. Humans know the same secret food throughout the match. The yokai does not know it and must use other players' answers to bluff convincingly. Questions concern characteristics such as taste, temperature and texture. Players should avoid directly revealing the food.

#### Puzzle Structure

Each store area has an interactive minigame. Tasks use a default 20-second timer, with instructions, progress feedback and an option to skip. A failed or skipped task does not award completion and can be attempted again when permitted by the task system.

| Area | Challenge | Success condition |
|---|---|---|
| Checkout | Scan products | Scan five products. |
| Snack Aisles | Organize snacks | Match four snacks to their shelf categories. |
| Drinks | Sort beverages | Correctly sort four beverages. |
| Storage | Count inventory | Submit the correct count for the randomized inventory. |
| Restroom | Clean dirty spots | Remove all five dirty spots. |
| Entrance | Collect baskets | Return the required baskets to the stack. |
| Staff Room | Memory challenge | Repeat the four-button sequence correctly. |

The puzzles are intentionally short so that players spend most of the match interacting with each other rather than solving long individual challenges. **Planned:** Additional stores could introduce new puzzles with the same short, accessible format.

#### Objectives

| Role | Objective |
|---|---|
| Employee | Complete real tasks, protect the store and help identify the yokai. |
| Human customer | Complete real tasks and gather clues to identify the yokai. |
| Yokai | Pretend to be human, avoid being voted out and eliminate humans. |
| Ghost | Continue completing remaining real tasks after elimination. |

Humans win when all real tasks are completed or the yokai is voted out. The yokai wins when the employee is eliminated or only one human remains alive, including the employee in the human count.

#### Play Flow

```text
Title → Connect → Lobby → Private role reveal → Ready
                                      ↓
                          Living player turns
                     Move / Task / Question / Answer
                                      ↓
                             Midnight blackout
                                      ↓
                              Discussion / Vote
                                      ↓
                          Resolve vote, then haunt
                                      ↓
                     Victory? ── No → Next round
                         Yes → Results → Lobby
```

A four-player example begins with an employee, two human customers and one yokai. Each human receives three real tasks, making nine total. A customer moves to the Checkout and completes a scanning task. If another living player is present, the customer asks a question about Today's Special. The other players take their turns. During the blackout the yokai can select an eligible target or pass. The group discusses and votes. If nobody receives the required majority, no voting elimination occurs. If a valid haunt eliminates a customer and the match continues, that customer becomes a ghost and can still complete tasks. The next round introduces a Shift Event. The match continues until one of the four victory conditions is met.

### 2.2 Mechanics

#### Physics

The game uses abstract area-based movement rather than realistic physics. Players occupy named rooms, and the server checks room connections and role restrictions. Objects in minigames respond to interface interactions rather than gravity or physical forces. Character animations communicate movement but do not determine whether a move is legal.

#### Movement

A living player can move to one connected area or stay in place during a turn. The Staff Room is restricted to the employee, is safe from haunting and cannot be occupied by the employee for two consecutive rounds. Movement normally has a 15-second timer. A timeout defaults to staying unless the Staff Room restriction requires an exit. Ghosts can travel directly to their assigned task areas and do not participate in living-player turns.

#### Objects

Products, shelves, beverages, inventory items, baskets, dirty spots and memory buttons are interactive puzzle elements. Players select, scan, sort, count, clean or return objects using the minigame interface. Objects do not form a persistent inventory that players carry around the store. Successful puzzle completion is recorded by the game.

#### Actions

Players use on-screen buttons and selectable areas to move, attempt or skip tasks, ask questions, answer, pass, haunt and vote. After movement and any task attempt, a question is required when another living player is in the same area. Target selection normally lasts 10 seconds and defaults to a random eligible target if time expires. The response timer is normally 15 seconds; a timeout records No Response. Players can bluff or provide truthful answers, but should not directly reveal Today's Special.

During a blackout, each living player privately submits an action. Humans pass; the yokai can pass or haunt an eligible living human in the same area. A yokai cannot haunt during consecutive blackouts. The blackout timer is 15 seconds and defaults to Pass. Discussion lasts 30 seconds and voting lasts 20 seconds, with a timeout defaulting to Skip. Results are normally displayed for five seconds. Communication centers on the question and meeting interfaces; players may also coordinate through external voice communication. The prototype does not require built-in voice chat.

#### Combat

There is no traditional combat or health system. Conflict is modeled through deception, haunting and voting. The employee is publicly identifiable and cannot be voted out. All living players, including the yokai, may vote. A strict majority of all living players is required: three votes with five or four living players, and two with three or two living players. Skips and ties do not eliminate anyone unless a candidate still receives the required majority.

Voting resolves before the pending haunt. Voting out the yokai ends the match in a human victory and prevents the haunt. A wrong vote eliminates the selected human; the game checks victory conditions before resolving any remaining valid haunt. The game checks terminal conditions after eliminations. Supernatural elimination messages include Cursed Onigiri, Ramen Possession and Haunted Receipt. These are humorous presentations rather than additional combat abilities.

Eliminated humans become ghosts if the match continues. Ghosts have private task interactions and independent timers, cannot vote or question living players and can contribute to readiness. This gives eliminated players a reason to remain involved.

Shift Events begin in round two, with no consecutive duplicate event:

| Event | Effect |
|---|---|
| Quiet Night | Normal rules. |
| Speed Checkout | Question response timer becomes five seconds. |
| Yes or No Only | Uses compatible question cards. |
| Security Camera | Offers a private truthful clue to the employee, limited to once per match. |
| Yokai Brain Freeze | Movement timer becomes eight seconds. |
| Unexpected Delivery | Task timer becomes 30 seconds. |

#### Economy

There is no monetary economy in the current prototype. Store readiness is a shared objective, not currency. **Planned:** Players could earn cosmetic tokens for completing matches and use them for outfits, accessories and decorations. Rewards should encourage participation rather than winning at any cost. No purchased item should affect deduction information, task difficulty or role power.

### 2.3 Screen Flow

| Screen | Purpose and next step |
|---|---|
| Title / connection | Enter player name and server address, connect to lobby. |
| Lobby | Display connected players and allow the leader to start. |
| Role reveal | Privately display role, food information where applicable and tasks; confirm readiness. |
| Store board | Show rooms, players, turn state, timers and readiness. |
| Puzzle panel | Display the selected task, instructions and feedback; return to the turn flow. |
| Question / response | Select a player and exchange a timed clue. |
| Blackout | Submit private pass or haunt actions. |
| Meeting | Discuss suspicions and vote. |
| Results | Display round outcomes and continue or end the match. |
| Ghost task interface | Allow eliminated humans to complete remaining tasks independently. |
| Victory | Display the winning side and allow a return to the lobby. |

### 2.4 Game Options

The current prototype supports three to five players, connection configuration, mute and volume controls, and rematches. Player count changes the task total and majority requirements. **Planned:** Private room codes, optional difficulty presets, configurable timers and accessibility settings could allow groups to adjust their experience. Custom settings should be shared before a match begins and should not change secretly during play.

### 2.5 Replaying and Saving

Players can return to the lobby and begin a new match with fresh roles, tasks and events. The prototype does not provide persistent campaign saves or cosmetic progression. **Planned:** Player preferences and cosmetic unlocks could be saved between sessions; active matches would remain temporary to avoid exposing hidden information or enabling unfair resets.

### 2.6 Cheats and Easter Eggs

No player-facing cheat system is part of the intended competitive game. Development testing tools are not intended for the public release. **Planned:** Rare product names, folklore references and funny environmental details could reward exploration without revealing roles or changing competitive outcomes.

## 3. The Story, Setting, and Character

### 3.1 Story and Narrative

The premise is that a normal Japanese convenience store becomes an unusual place after midnight. The employee is preparing the store for morning, while customers stop by for snacks and drinks. One customer is actually a yokai pretending to be human. Today's Special becomes a shared clue that the creature cannot initially recognize. Each blackout gives the creature an opportunity to reveal its supernatural nature without exposing its identity directly.

The story develops through the players' choices rather than a fixed plot. A successful shift ends with the humans preparing the store or discovering the impostor; a failed shift ends with the yokai taking control.

**Planned narrative presentation:** An opening sequence could show the storefront at midnight, the employee checking the task list, customers arriving and the lights briefly flickering. The employee says, “Let's get everything ready before morning.” The scene transitions to the private role reveal. A human ending could show the sunrise and the store reopening; a yokai ending could show the lights going out and a mysterious receipt appearing. These are proposed cutscenes, not implemented cinematic sequences.

### 3.2 Game World

#### General Look and Feel of the World

The store is small enough for players to understand the layout quickly but divided into recognizable areas that create opportunities for encounters. Bright shelves and everyday products contrast with the dark exterior. During blackouts the same familiar environment becomes suspicious. The full game should preserve this contrast across all future maps.

#### Areas

| Area | Appearance and gameplay purpose |
|---|---|
| Entrance | Doors and basket area; customers enter the store and return baskets here. |
| Checkout | Register and counter; product scanning challenge. |
| Snack Aisles | Shelves of packaged snacks; categorization challenge. |
| Drinks | Beverage displays and coolers; sorting challenge. |
| Storage | Boxes and stock shelves; inventory counting challenge. |
| Restroom | Cleaning area; dirty spot challenge. |
| Staff Room | Employee-only workspace; memory challenge and protection from haunting, with a restriction on consecutive stays. |

Room adjacency is defined by the current store map and enforced by the server. The exact connection diagram should be retained from the existing GDD rather than replaced with an assumed layout.

### 3.3 Characters

The prototype uses a publicly identifiable employee and customer-looking characters, one of whom secretly receives the yokai role. The following narrative personalities are proposed creative directions; they are not separate implemented character classes.

| Character | Backstory and personality | Appearance, animation and abilities | Relationship to story |
|---|---|---|---|
| Employee | A tired but responsible night-shift worker who wants to finish the shift peacefully. | Employee sprite and movement animations; real tasks, secret food knowledge and Staff Room access. | Protects the store and is a key target for the yokai. |
| Human customers | Ordinary late-night visitors with different reasons for stopping by; some are curious, others nervous or skeptical. | Distinct customer sprites, movement animations, real tasks and secret food knowledge. | Must cooperate despite uncertainty about each other. |
| Yokai | A supernatural visitor trying to imitate human behavior. | Appears as a customer during play; fake tasks, bluffing and restricted haunting. | Creates the central conflict and tries to avoid discovery. |
| Ghost | A human affected by a supernatural elimination who refuses to abandon the shift. | Ghost presentation and private task interactions. | Continues helping the humans without participating in living-player deduction. |

**Planned yokai variants:** A kitsune could specialize in misleading clues, a tanuki in disguises and an oni in intimidation. Each variant would need a visible rules description, a counterplay mechanism and balance testing. These are early concepts, not finalized abilities or implemented roles. The base yokai remains the standard role for the current prototype.

## 4. Levels

### 4.1 Playing Levels

The current level is a single Japanese convenience store with seven connected areas. Players receive introductory information through the role reveal and task instructions. There is no fixed critical path: humans choose routes toward assigned tasks and potential witnesses, while the yokai chooses opportunities to blend in or haunt. Encounters occur when players share rooms. The level ends when a human or yokai victory condition is met.

**Planned additional levels:**

| Level | Synopsis and proposed challenges |
|---|---|
| Urban store | A busier layout with more checkout and delivery areas; crowded routes create additional questioning opportunities. |
| Mountain store | A smaller isolated store with longer routes to storage; players must decide when to separate or stay together. |
| Snowstorm store | A store affected by winter weather; proposed events could temporarily change routes or task availability, with clear warnings and alternative paths. |

Each future level would introduce its map and special rules before play. All should retain the basic deduction loop and have achievable task totals for each supported player count. New layouts and events require balance testing before release.

### 4.2 Training Level

**Planned:** A practice shift would teach players to connect, read a role card, move between rooms, complete a task, ask and answer a question, pass or haunt during a blackout and vote. A guided employee character could explain the interface and give feedback. The tutorial would finish with a short simulated meeting and explain both sides' victory conditions. Players could repeat individual lessons. The current prototype has instructions and feedback but no dedicated training level.

## 5. Interface

### 5.1 Visual System

The interface uses a fixed 2D view of the store board rather than a freely controlled camera. The HUD communicates the active player, current phase, timers, room locations, task information and store readiness. Private information is shown only to the appropriate player. Menus and panels separate connection, lobby, role reveal, puzzles, questions, blackout, voting and results. The layout targets a 16:9 desktop browser window and uses clear text and visual feedback to distinguish actions and outcomes.

### 5.2 Control System

Players primarily use a mouse or equivalent pointer to select rooms, press buttons and interact with minigame objects. Keyboard input is used for text fields and answers where applicable. The interface limits available actions according to role and phase. No movement-key precision or real-time combat controls are required. **Planned:** Keyboard navigation and additional accessibility options should be evaluated for the full release.

### 5.3 Audio, Music, Sound Effects

The prototype includes synthesized sound effects and audio feedback for interactions and game events, with mute and volume controls. Browser audio requires user interaction before playback. The intended full game could add quiet store ambience, refrigerator hum, door chimes, relaxed nighttime music and distinct supernatural blackout cues. Music should not obscure conversation or reveal hidden actions. A full background soundtrack is not implemented.

### 5.4 Help System

The current game provides role information, task instructions, timers, action feedback and results. **Planned:** A searchable rulebook, role-specific guides, contextual tooltips and the practice shift would help new players understand more complex rules, especially voting and haunting. Instructions should explain why an action is unavailable without exposing another player's private information.

## 6. Artificial Intelligence

### 6.1 Opponent and Enemy AI

The current yokai is controlled by a human player. There is no strategic opponent AI. **Planned:** A practice-mode yokai could select legal moves, attempt fake tasks, generate responses from a limited clue bank and choose haunt targets based on room occupancy and risk. It should only use information available to its role and should not know Today's Special automatically. Difficulty could change decision quality rather than grant hidden information.

### 6.2 Non-combat and Friendly Characters

There are no autonomous friendly NPCs in the current multiplayer prototype. **Planned:** Practice customers and an employee guide could demonstrate tasks, respond to questions and participate in simulated meetings. Their behavior could be rule-based, with predictable introductory examples followed by more varied practice scenarios.

### 6.3 Support AI

The current game uses deterministic server-side rules for movement validation, room occupancy, turn progression, timers, task completion, voting and victory checks. Random role assignments and Shift Events provide variety but are not strategic AI. Player detection is based on shared room membership rather than physical collision. Continuous navigation and path-finding are not necessary for the area-based prototype. Future practice agents could use the room connection graph to plan legal routes.

## 7. Technical

### 7.1 Target Hardware

The prototype targets desktop computers with a modern WebAssembly-capable browser, a display suitable for a 16:9 interface, pointer input, keyboard and an internet connection for remote multiplayer. The web export uses Godot's Compatibility renderer and a single-threaded configuration. A 960 × 540 viewport was included in development testing. Exact minimum CPU, memory and mobile requirements have not been established.

### 7.2 Development Hardware and Software

The game was developed on Windows using Godot 4.8, GDScript, Visual Studio Code, Git and GitHub. Godot scenes and scripts implement the interface, game rules, procedural pixel artwork and audio. PowerShell scripts support browser export and local testing. GitHub Pages hosts the design documentation, while itch.io hosts the browser build. Development automation and test-only instrumentation are excluded from the production export.

### 7.3 Network Requirements

The multiplayer server is authoritative: clients send actions and receive validated game state. The server manages the lobby, roles, tasks, timers, voting and victory conditions. Native development supports ENet; the browser build uses WebSocket communication. For remote browser play, a secure WebSocket connection is required. The current setup uses a Cloudflare Tunnel to reach a dedicated Godot server running on the host's computer.

```text
Browser player 1 ─┐
Browser player 2 ─┼─ Secure WebSocket / tunnel ─ Godot server
Browser player 3–5┘                              (authoritative rules)

itch.io serves the browser game files; it does not run the match server.
```

Each player uses a separate browser client, which may run on separate devices or separate browser windows for testing. This is not a shared-screen hot-seat game. The host must keep the server and tunnel running and provide the current connection address. The prototype does not offer permanent hosting, automatic matchmaking or private room codes. **Planned:** A persistent hosted service, room management and improved reconnection handling would make the game easier to access independently. Temporary server addresses are intentionally omitted from this document.

## 8. Game Art

I chose original pixel art because it fits the casual nature of the game and the Japanese convenience store theme. The visual direction uses dark nighttime colors, neon signage, pastel accents and recognizable everyday objects. The prototype includes a storefront, illustrated store rooms, an employee sprite, distinct customer sprites, minigame graphics, movement animations, blackout effects, elimination presentations and victory screens. The artwork is created through the project's procedural pixel-art systems rather than relying on external character packs.

The full game should maintain consistent sprite proportions, readable silhouettes and clear differences between interactable objects and decoration. Customer appearances must not reveal hidden roles. Planned assets include additional store exteriors, seasonal products, cosmetic outfits, folklore-inspired characters and opening and ending sequences. Future artwork should support readability and gameplay first, especially during blackouts and meetings.

## Appendix A — Design Evolution and Playtesting

My original idea was a social deduction game inside a convenience store. The early concept focused on an employee and customers, with one customer secretly being a yokai. The physical prototype helped me explore how players would move around the store, exchange clues and eliminate suspects using a board and cards. The digital version allowed me to turn these ideas into interactive systems rather than requiring players to manage every rule themselves.

| Earlier design | Current digital design | Reason for the change |
|---|---|---|
| Physical board and player pieces | Interactive store map and character sprites | Makes locations and legal movement easier to track. |
| Physical cards and manual role information | Private role reveal and task interfaces | Protects hidden information between browser clients. |
| Manual turn and rule tracking | Server-controlled turns, timers and validation | Reduces the amount of bookkeeping players must handle. |
| Store-related task ideas | Seven interactive minigames | Gives players meaningful actions during their turns. |
| Elimination as removal from active play | Ghost tasks for eliminated humans | Keeps eliminated players involved when the match continues. |
| Fixed group concept | Flexible three-to-five-player matches | Makes it easier for different-sized groups to play. |
| Physical play in one location | Browser multiplayer | Allows players to participate through separate clients. |

The digital prototype was tested during development using automated regression suites and separate multiplayer clients. Development reports describe testing three-, four- and five-player configurations, all four victory conditions, private information, rematches and ghost tasks in larger matches. I also successfully playtested the browser build on itch.io. These results do not establish that every possible browser, network or accessibility configuration is supported.

The exact original peer-feedback quotations, physical prototype photographs and detailed testing records should remain available through the original coursework and development logs. The comparison above describes design changes without inventing quotations or specific tester reactions.

## Appendix B — Current Digital Prototype

Met means the feature works as described within the stated prototype scope. Partially met means the full-game feature has an implemented portion. Unmet means the proposed feature is absent. These ratings are based on the reported implementation and development testing, not on a new independent source-code audit.

| Main feature | GDD section or rule | Status | What works or what's missing |
|---|---|---|---|
| Multiplayer lobby | 1.4, 7.3 | Met | Three to five players can connect and start a match. |
| Secret roles and food | 2.1 | Met | Role and food information are private. |
| Movement and turns | 2.2 | Met | Area connections, restrictions and turn progression are enforced. |
| Interactive minigames | 2.1 | Met | Seven room-based puzzles are implemented. |
| Store readiness | 2.1 | Met | Real tasks contribute to the shared objective. |
| Questions and answers | 2.2 | Met | Timed clue exchanges are implemented. |
| Blackout and haunting | 2.2 | Met | Private actions and haunt restrictions are enforced. |
| Voting and victory | 2.2 | Met | Majority rules and four victory conditions are implemented. |
| Ghost gameplay | 2.2 | Met | Eliminated humans can finish tasks when the match continues. |
| Shift Events | 2.2 | Met | Six events modify later rounds. |
| Rematches | 2.5 | Met | Players can return to the lobby and play again. |
| Store variety | 4.1 | Partially met | One store is playable; additional maps are planned. |
| Yokai variety | 3.3 | Partially met | One base role is playable; variants are proposed. |
| Art and audio | 5.3, 8 | Partially met | Pixel art, animations and sound effects exist; expanded assets and music are planned. |
| Browser multiplayer and hosting | 7.3 | Partially met | Browser play works with an active host; permanent hosting is absent. |
| Training level | 4.2 | Unmet | No dedicated practice shift exists. |
| AI practice opponents | 6.1–6.2 | Unmet | Current players are human-controlled. |
| Cosmetic economy and saving | 2.2, 2.5 | Unmet | Persistent rewards and unlocks are not implemented. |
| Narrative cutscenes | 3.1 | Unmet | Opening and ending cinematic sequences are proposed. |

The most important current limitation is that the browser build needs an active multiplayer server. A minimum of three players is required, and the game is designed primarily for desktop browsers. Permanent hosting, improved reconnection, expanded onboarding and additional content remain future development goals.

## Appendix C — References and Project Links

- [Playable browser prototype](https://emihidaki.itch.io/yakin-night-shift)
- [Source repository](https://github.com/emihidaki-12/eh236-it265-001-f2026)
- [Konbini Studio coursework and development logs](https://emihidaki-12.github.io/eh236-it265-001-f2026/)
- [Professor's recommended GDD template](https://github.com/saeidzebardast/game-design-document/blob/master/game-design-document-outline.md)
- [Godot documentation](https://docs.godotengine.org/)
- **Showcase recording:** Pending — add the final video link after recording.

