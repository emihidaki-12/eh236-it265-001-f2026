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

## 2. Game Concept

YAKIN: Night Shift is a social deduction game set inside a Japanese convenience store during the night shift.

One of the customers is secretly a yokai disguised as a human. The human players must communicate, investigate, and identify the yokai before it eliminates them.

The game combines social deduction, Japanese folklore, convenience store culture, and funny supernatural events.

The digital prototype is based on the physical board game developed throughout the semester.

## 3. Player Roles

### Employee (1 player)

- The employee's role is public.
- Knows Today's Special.
- Can access the staff room.
- Cannot remain inside the staff room for two consecutive rounds.
- Breaks tied votes.
- Must survive and help identify the yokai.

### Human Customers (3 players)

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

Use a connected-area movement system rather than unrestricted real-time movement.

Players select a connected area and their character moves to that location.

The exact room connections should be defined in a reusable data structure and can be adjusted during development.

## 6. Turn-Based Gameplay

### Game Setup

1. One player hosts a LAN game.
2. Four additional players join using the host's IP address.
3. The host starts the match.
4. The host randomly assigns player roles.
5. Today's Special is privately distributed to human players.
6. The turn order is established.

### Player Turns

During their turn, a player can:

1. Move to one connected area.
2. Select another player in the same area.
3. Ask a question about Today's Special.
4. Receive an answer.
5. End their turn.

Movement and question interactions must be validated by the host.

Players who have been eliminated cannot take active turns.

### Question Examples

- Is it sweet or salty?
- Is it usually served hot or cold?
- What is its texture?
- Describe it using one word.
- Would you eat it for breakfast?
- Is it something you would microwave?
- What would you drink with it?
- Is it crunchy or soft?

Players should be able to submit their own text answers so the social deduction aspect remains meaningful.

Do not automatically reveal whether an answer is correct.

## 7. Shift Events

Shift events introduce additional challenges during the game.

Examples:

- **Speed Checkout:** Answer a question within three seconds.
- **Yes or No Only:** Players can only answer with yes or no.
- **Security Camera:** A private yes-or-no interaction.

Shift events are secondary features. Implement them only after the core gameplay loop is functional.

## 8. Midnight Blackout

After the active players complete their turns, the game enters a midnight blackout phase.

- The store becomes dark.
- All surviving players privately submit an action.
- Human players submit PASS.
- The yokai can submit PASS or HAUNT.
- A haunt target must be an eligible player in the same area.
- The yokai cannot haunt during consecutive blackouts.
- Players inside the staff room cannot be haunted.
- The host privately validates and resolves all actions.
- The yokai's identity must not be publicly revealed.

The result of the blackout is announced to all players.

### Funny Elimination Events

Eliminated characters can be transformed into convenience store items or supernatural objects.

Examples:

- **Cursed Onigiri:** Congrats! You're Today's Special!
- **Ramen Possession:** Your soul is trapped in instant noodles!
- **Haunted Receipt:** Your existence has been refunded!

These events should contribute to the humorous supernatural atmosphere of the game.

## 9. Voting

After the blackout phase, surviving players can discuss suspicious behavior.

Each surviving player can vote for a suspected yokai.

- Votes are submitted privately.
- The host collects and validates votes.
- The player with the most votes is eliminated.
- The employee breaks tied votes between the leading suspects.
- Eliminated players cannot vote.

After voting, the host checks the win conditions.

If neither side has won, another round begins.

## 10. Win Conditions

### Human Victory

The humans win when the yokai is eliminated.

### Yokai Victory

The yokai wins when:

- The employee is eliminated, or
- Only one human remains.

Display a game-over screen announcing the winning side and revealing the player roles.

## 11. Multiplayer Architecture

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
- Blackout actions
- Votes
- Eliminations
- Win conditions

Clients send action requests to the host.

The host validates requests before updating the game state.

Only synchronize information that each client is allowed to receive.

Never broadcast secret roles, private votes, private blackout actions, or Today's Special to unauthorized clients.

For this prototype, the host is trusted. Do not attempt to implement advanced anti-cheat systems.

Handle connection failures and disconnections gracefully.

## 12. Proposed Project Structure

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

## 13. Visual Design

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

## 14. Development Milestones

### Milestone 1 — Main Menu and LAN Lobby

- Main menu
- Host Game button
- Join Game button
- Exit button
- Username input
- Host IP address input
- ENet networking
- Connected player list
- Five-player lobby limit
- Host-only Start Game button
- Connection error messages
- Disconnect and return-to-menu functionality

### Milestone 2 — Game Setup

- Transition from lobby to game scene
- Assign player roles
- Privately distribute Today's Special
- Establish turn order
- Display player information

### Milestone 3 — Board and Movement

- Create convenience store map
- Create connected areas
- Display character tokens
- Implement turn-based movement
- Restrict staff room access
- Validate movement on the host

### Milestone 4 — Question System

- Select nearby players
- Display question cards
- Submit text answers
- Synchronize public interactions
- End player turns

### Milestone 5 — Midnight