# Magia EX: task list

Every job that needs doing is here. Read [`docs/CONCEPT.md`](docs/CONCEPT.md) first: tasks refer to its sections as "Concept 6" and to its open questions as "Q4".

## How to use this list

**Choosing a task**

1. Take the task the user asked for. Otherwise take the first task, in milestone order, whose dependencies are done and which nobody has claimed.
2. A dependency is done when its ID no longer appears as a heading in this file.
3. Claim the task by adding a line under its heading: `**In progress:** <branch name>, <date>`. Push that change early so others see it. Remove the line if you stop.

**While working**

4. Look at this list again whenever you finish a subtask, and before you finish the whole task.
5. Tick subtasks (`[x]`) as they are completed, so another agent could take over.
6. When you discover new work, add it as a task or subtask straight away.
7. When the design is unclear, ask the user. Record the question in Concept 16 with a working assumption, and continue with whatever does not depend on it.

**Finishing**

8. Check every "Done when" point, then **delete the whole task**. Git history keeps the record.
9. Update the concept document if you decided or changed anything about the design.

**Writing a task.** Write for an agent who has read only the concept document and this file. Give the goal, where to look, the subtasks, and how to tell it is done. Never write "as discussed" or refer to a conversation. IDs are never reused: take the next number in that area, looking at Git history if needed.

```
### AREA-00: Verb and outcome
Depends on: AREA-00 (or none)

Why it matters and what a new agent needs to know.

- [ ] Subtask
- **Done when:** something that can be checked
```

**Areas:** SETUP project, GRID battle space, BATTLE rules, ABIL abilities, AI computer-controlled units, UI interface, RUN roguelite, GACHA, META progression, MEM memory modes, CHAR characters, ENEMY, STORY, ART, AUDIO, QA testing, REL release.

**Rules that apply to every task**

- It must work on Windows, Linux and Android, with mouse and touch.
- Player-facing text uses translation keys and follows Concept 2.
- Battle rules never depend on scene nodes (Concept 15).
- Add automated tests for rules and data. Run the tests before finishing.
- Third-party assets are recorded in `docs/ASSET_LICENCES.md`.

## Milestones

| Milestone | Result |
| --- | --- |
| **M0 Foundation** | A project that builds on all three platforms |
| **M1 Battle prototype** | One battle on a 3D grid that is fun and readable on a phone, using placeholder art |
| **M2 Playable run** | A full run with school 3, the in-run gacha and suspend |
| **M3 Roguelite loop** | Out-of-run gacha, upgrades and memory saving |
| **M4 Vertical slice** | School 3 and one witch with near-final art, sound and manga, to set the quality level |
| **M5 Content** | All six schools, enemies, stories and memory modes |
| **M6 Release** | Balanced, polished and packaged |

Do not start mass content production (M5) before the user has approved M1 and M4. The writing and design tasks at the start of M5 can begin at any time. `CHAR-10` and `ENEMY-10` are needed for M2, so do those early.

---

## M0 Foundation

### SETUP-01: Create the Godot project
Depends on: none

The repository contains only documents. Concept 15 lists the proposed engine version, language, renderer and architecture.

- [ ] Create the project in the repository root with Godot 4.8, using the Mobile renderer and landscape orientation
- [ ] Add `.gitignore` and `.gitattributes` for Godot, with Git LFS rules for large binary files
- [ ] Create folders: `core/` (rules without nodes), `game/` (scenes and display), `ui/`, `data/` (content resources), `assets/`, `tests/`, `tools/`
- [ ] Turn on warnings for untyped GDScript
- [ ] Create `docs/ASSET_LICENCES.md` with columns for file, source, author, licence and date
- [ ] Add a title scene that shows the version number
- [ ] Explain in `README.md` how to open and run the project
- **Done when:** a fresh clone opens in Godot 4.8 with no errors or warnings and runs the title scene

### SETUP-02: Add automated tests
Depends on: SETUP-01

- [ ] Compare the GUT and gdUnit4 test frameworks for Godot 4.8 support, and add one
- [ ] Add one example test for `core/`
- [ ] Add one script that runs all tests without graphics and returns a failing exit code when a test fails
- [ ] Document the command in `README.md` and `CLAUDE.md`
- **Done when:** the command passes on a clean clone, and fails when a test is deliberately broken

### SETUP-03: Export to Windows, Linux and Android
Depends on: SETUP-01

- [ ] Add export presets for the three platforms, with no signing secrets in the repository
- [ ] Choose the Android package name with the user, because it cannot change after release
- [ ] Decide the minimum Android version from Godot 4.8's requirements, and record it in Concept 15
- [ ] Document the build steps for each platform
- **Done when:** all three builds are produced, and each has been started on a real device or emulator, or the README says which was not tested

### SETUP-04: Run tests and builds on GitHub
Depends on: SETUP-02, SETUP-03

- [ ] Run the tests on every pull request
- [ ] Build all three platforms on the main branch and keep the builds as downloads
- [ ] Cache Godot and its export templates
- **Done when:** a pull request shows a test result, and the main branch gives three downloadable builds

### SETUP-05: Build the content data system
Depends on: SETUP-02

Characters, units, abilities, items and events are data, so that most content can be added without code.

- [ ] Define typed resources: Character, Unit, Ability, StatusEffect, Item, Enemy, Event, GachaTable, MapTemplate, StoryChapter
- [ ] Follow the character, form and unit definitions in Concept 7
- [ ] Give each entry a stable string ID, and create a registry that finds entries by ID in exported builds too
- [ ] Write a validator that reports duplicate IDs, missing references and missing translation keys, and run it with the tests
- [ ] Document how to add a piece of content in `docs/CONTENT_GUIDE.md`
- **Done when:** sample entries of each type load in an exported build, and the validator catches deliberate mistakes

### SETUP-06: Build seeded randomness and saving
Depends on: SETUP-02

- [ ] Create a random service with separate streams for map, battle, gacha and events, all from one run seed
- [ ] Make stream positions saveable, so a resumed run continues identically
- [ ] Create versioned saves: one for permanent progress, one for the suspended run, one for settings
- [ ] Write to a temporary file then replace, and keep a backup
- [ ] Add a migration path between versions, with a test
- **Done when:** the same seed gives the same results before and after a save and load, and a damaged save falls back to its backup

### SETUP-07: Build translation, input and settings foundations
Depends on: SETUP-01

- [ ] Set up translation files, with English first and room for Japanese (Q5)
- [ ] Choose openly licensed fonts that cover English, kanji and kana
- [ ] Define input actions for mouse, keyboard, touch and gamepad
- [ ] Create a UI theme that scales from phones to large monitors and respects screen cut-outs
- [ ] Add settings for volume, text speed, battle speed, graphics quality and window mode
- **Done when:** a sample screen is usable with mouse and touch at 1280 × 720, 2400 × 1080 and 2560 × 1440

---

## M1 Battle prototype

Use simple flat sprites as placeholders for characters and plain blocks for terrain. The purpose is to prove that a 3D grid battle is fun and easy to read before making art.

### GRID-01: Build the 3D grid model
Depends on: SETUP-02

See Concept 6. This is pure logic in `core/`. Cells are `Vector3i`, and Y is up.

- [ ] Store map size and cell contents: open, solid, platform, hazard
- [ ] Track units, including those that fill several cells
- [ ] Support terrain with durability, and make grounded units fall when their footing is destroyed
- [ ] Load a map from a data file
- **Done when:** tests cover bounds, occupancy, multi-cell units, destruction and falling

### GRID-02: Build 3D movement and pathfinding
Depends on: GRID-01

- [ ] Find reachable cells and shortest paths through the 6 face-adjacent directions
- [ ] Support flying, grounded and huge movement
- [ ] Support forced movement: push, pull, launch and slam, with collision damage
- [ ] Measure speed on an 18 × 12 × 18 map
- **Done when:** tests cover each movement type, and finding all reachable cells on the largest map takes under 5 ms on desktop

### GRID-03: Build 3D line of sight, cover and area shapes
Depends on: GRID-01

- [ ] Work out line of sight between any two cells, giving the same answer in both directions
- [ ] Work out cover according to the direction of attack, including above and below
- [ ] Build the shapes in Concept 6: line, beam, column, plane, cone, cube, sphere, cross, ring, chain
- [ ] Support aiming shapes along all axes
- **Done when:** tests cover every shape on all axes, and cover from above, below and the side

### BATTLE-01: Build turn order and the command system
Depends on: GRID-02, SETUP-06

Q4 asks whether turns use a timeline. The working assumption is yes. Keep turn order replaceable.

- [ ] Hold the whole battle in one state object that can be copied and saved
- [ ] Accept commands: move, use ability, wait
- [ ] Give out ordered events for the display to animate
- [ ] Build the speed timeline, including effects that move a unit along it
- [ ] Support undoing a move
- **Done when:** a scripted battle runs from start to finish without graphics, and replaying its commands gives an identical result

### BATTLE-02: Build damage, status effects and defeat
Depends on: BATTLE-01, GRID-03

- [ ] Implement the stats and resources in Concept 6, including mana and the EX gauge
- [ ] Implement damage, healing, shields, and the elements (Q10)
- [ ] Implement status effects with duration, stacking and triggers
- [ ] When a magical girl is defeated, break her transformation, remove her from the map and mark her as retired
- [ ] Prevent two forms of the same character from being deployed together
- [ ] Implement win and loss conditions as data, starting with "defeat all" and "defeat the target"
- **Done when:** tests cover each rule, and the predicted damage always equals the damage dealt

### ABIL-01: Build the ability system
Depends on: BATTLE-02, SETUP-05

Abilities are combinations of reusable parts, defined as data.

- [ ] Define parts: targeting, shape, cost, cooldown, conditions and a list of effects
- [ ] Create effects: damage, heal, shield, status, move, timeline shift, terrain change, summon, resource change
- [ ] Create triggers for passives, such as "when an ally moves" or "when a spell is cast"
- [ ] Make a preview of any ability without changing the battle
- [ ] Produce ability descriptions from the data so that text and numbers always agree
- **Done when:** 12 varied test abilities work from data alone, including one that nullifies a spell and one that makes soldiers prioritise a target

### AI-01: Build enemy behaviour
Depends on: ABIL-01

- [ ] Score possible actions, with weights stored in data for each enemy type
- [ ] Create behaviours: swarming melee, ranged, flying hunter, protector, spell caster
- [ ] Show each enemy's intended target and area where the rules allow
- [ ] Keep each decision under 100 ms on a mid-range phone
- **Done when:** two computer-controlled teams can finish 100 battles without errors or endless loops

### UI-01: Build the battle camera and grid display
Depends on: GRID-02, SETUP-07

This is the largest usability risk. See "Showing 3D space clearly" in Concept 6.

- [ ] Create a camera that turns in 90° steps, tilts within limits, zooms and focuses, with mouse, keyboard, touch and gamepad
- [ ] Show units as 2D sprites that face the camera, choosing the front or back drawing, and mirroring, from the unit's facing and the camera angle (Concept 15)
- [ ] Sort and light sprites correctly against 3D terrain, transparent effects and each other
- [ ] Keep sprites readable when units are stacked at different altitudes in the same column
- [ ] Add the altitude slider that highlights one layer and fades the others
- [ ] Give each flying unit a drop line, a ground shadow and an altitude number
- [ ] Fade walls that hide the selected unit
- [ ] Do not rely on colour alone to show information
- **Done when:** in screenshots from several angles, the exact cell of each unit can be identified, on a phone-sized screen too

### UI-02: Build battle controls and information
Depends on: UI-01, ABIL-01

- [ ] Select a movement cell in two steps, column then altitude, with a direct shortcut for mouse users
- [ ] Preview path, area, damage, line of sight and threatened cells
- [ ] Aim shapes on all axes
- [ ] Show the timeline, unit panel, ability bar and status effects with explanations
- [ ] Add confirm, cancel, undo, and end turn
- [ ] Add battle speed and skip options
- **Done when:** a full battle can be played using only touch, and using only a mouse

### BATTLE-03: Make the prototype battle and get the user's opinion
Depends on: AI-01, UI-02

- [ ] Build 3 maps: rooftops, a street with a tall tower, and an open sky with floating platforms
- [ ] Create 5 placeholder magical girls with different roles, and 4 enemies
- [ ] Animate flying, attacks and hits with placeholder sprites, drawn from the front and back
- [ ] Compare a few camera tilt limits and record the best in Concept 6
- [ ] Check that altitude matters: in simulated battles, teams that ignore it should win clearly less often
- [ ] Give the user a build, with a short list of what to try and what is still a placeholder
- [ ] Record the user's feedback in the concept document and as new tasks
- **Done when:** the user has played it and approved the direction of the battle system

---

## M2 Playable run

### RUN-01: Build the run state and start
Depends on: BATTLE-03

See Concept 5.

- [ ] Hold run state: seed, protagonist, roster, soldiers, items, tickets, money, map position and flags
- [ ] Choose the protagonist, then add two random unlocked units from her school who are different characters from each other and from her
- [ ] Handle the case where a school has too few unlocked characters, by always unlocking enough at first
- [ ] Track retired units and the ways to revive them
- [ ] Suspend and resume at any point, including during a battle and when Android closes the game
- **Done when:** tests confirm the starting team rules over 10,000 seeds, and a run resumes exactly after being force-closed

### RUN-02: Generate the run map
Depends on: RUN-01

- [ ] Generate branching routes for 3 areas with the node types in Concept 5
- [ ] Add rules for fairness, such as a camp before each boss and no long series of elite battles
- [ ] Let the protagonist affect the map, with her nemesis and her schoolmates' events
- [ ] Build the map screen
- **Done when:** 10,000 generated maps satisfy every rule, and every node can be reached

### RUN-03: Generate battle maps and encounters
Depends on: RUN-02, GRID-01

- [ ] Build maps from hand-made pieces, with size, theme and height varied
- [ ] Check that spawn points and objectives can be reached by the units that need them
- [ ] Choose enemy groups by area, difficulty and theme
- [ ] Add the remaining objectives in Concept 6, including protecting civilians
- **Done when:** 1,000 generated battles can all be completed by a computer-controlled team without errors

### STORY-01: Build the dialogue scene player
Depends on: SETUP-05, SETUP-07

- [ ] Choose a readable text format for scripts that writers and agents can edit
- [ ] Support portraits, expressions, positions, simple movement, backgrounds, choices, sound and voice
- [ ] Add auto, skip, backlog and text speed
- [ ] Add the validator's checks for missing portraits and text
- **Done when:** a sample scene with a choice plays correctly with mouse and touch

### RUN-04: Build events, camps and shops
Depends on: RUN-02, STORY-01

- [ ] Define events as data: conditions, dialogue, choices, results
- [ ] Support results: items, stats, abilities, units, soldiers, tickets, healing, revival, battles
- [ ] Limit events by protagonist, school, characters present and area
- [ ] Build the camp and shop screens
- [ ] Write 15 general events and 5 for school 3
- **Done when:** each event has been run by an automated test with every choice, and no event repeats within a run

### RUN-05: Build equipment and run rewards
Depends on: RUN-01, ABIL-01

- [ ] Implement 3 equipment slots per unit, with effects using the ability system
- [ ] Create 40 items from 1★ to 3★, some of them useful for particular strategies
- [ ] Build reward and equipment screens with clear comparisons
- **Done when:** all items work in tests, and equipment can be changed comfortably by touch

### GACHA-01: Build the in-run gacha
Depends on: RUN-05

See Concept 11. The feeling to aim for is starting a new account on a gacha game.

- [ ] Implement rates, guarantees and tables as data, with odds changed by the protagonist
- [ ] Recruit any magical girl drawn straight into the run's roster
- [ ] Handle duplicates within the run
- [ ] Include units from other schools and lone operatives
- [ ] Build the pull screen with build-up, rarity hints, results and skip
- [ ] Show rates and guarantee progress in the game
- **Done when:** a million simulated pulls match the listed rates, and the guarantees always hold

### AI-02: Build soldier allies
Depends on: AI-01, RUN-01

See Concept 9. Soldiers cannot be controlled directly.

- [ ] Create rifle, shield, anti-air, medic and engineer soldiers
- [ ] Make behaviour simple and predictable, and show what each will do next
- [ ] Support priority targets and other effects from magical girl abilities
- [ ] Allow soldiers to be added by events, lost and upgraded
- **Done when:** a test shows soldiers changing target after a priority ability, only when they are able to attack it

### CHAR-01: Create school 3's playable team
Depends on: ABIL-01, CHAR-10

School 3 is the learning route: clear roles and good recovery. See Concept 8.

- [ ] Create units for `S3-HERO`, `S3-LANCER`, `S3-BRAINS`, `S3-BRAWN` and `S3-HEART`
- [ ] Include healing, shields, revival and the once-per-battle turn reversal
- [ ] Give each an EX technique and at least 2 alternative abilities
- [ ] Give at least two of them a second form. The sheets in `docs/characters/` outline abilities, and second forms for the hero and lancer
- [ ] Write voice lines for each second form, using the magical slots in `docs/voice/slots.csv`
- [ ] If an ability's name or effect changes, change its voice line too, and tell the user if that line was already recorded
- **Done when:** the validator passes, each ability is tested, and no two units play the same way

### ENEMY-01: Create the first area's enemies and witch boss
Depends on: AI-01, ENEMY-10

- [ ] Create 6 ghouls, 3 demons and 2 elite enemies, with some grounded, flying and huge
- [ ] Create one complete witch boss with several phases, who uses the 3D space
- [ ] Create simplified bosses for the ends of areas 1 and 2
- **Done when:** each enemy calls for a different response, and the witch can be beaten by a range of teams in simulation

### UI-03: Create the tutorial
Depends on: CHAR-01, RUN-04

- [ ] Teach moving in 3D, altitude, cover, abilities, the timeline and EX techniques in short playable steps
- [ ] Present it as `S3-HERO`'s training, in character
- [ ] Introduce gacha, events and equipment when they first appear in a run
- [ ] Allow skipping and replaying
- **Done when:** someone new to the game can finish the first battle without outside help

### RUN-06: Complete a full run and get the user's opinion
Depends on: RUN-03, RUN-04, GACHA-01, AI-02, CHAR-01, ENEMY-01

- [ ] Connect everything from protagonist selection to the result screen
- [ ] Measure run length against the 60 to 90 minute target
- [ ] Give the user a build and record their feedback
- **Done when:** a run can be won and lost on all three platforms, and the user has given feedback

---

## M3 Roguelite loop

### META-01: Build run rewards and permanent progress
Depends on: RUN-06

- [ ] Give out-of-run resources and tickets after wins and losses, with more for progress and wins
- [ ] Build permanent improvements for unlocked magical girls
- [ ] Add the 0 to 100% slider and separate switches that turn improvements down or off for a run
- [ ] Unlock protagonists, characters, drops and areas through goals (Concept 12)
- **Done when:** progress is kept after a restart, and a run with improvements at 0% matches one on a new save

### GACHA-02: Build the out-of-run gacha
Depends on: GACHA-01, META-01

- [ ] Implement separate tickets, tables, rates and guarantees
- [ ] Give new abilities for existing magical girls
- [ ] Unlock units and constellations through 4★ and 5★ pulls (Q12)
- [ ] Give a useful substitute for duplicate abilities and completed constellations
- [ ] Design 6 constellations for each finished unit that change how she plays, beyond raw numbers
- **Done when:** simulated pulls match the rates, and no pull is ever worthless

### META-02: Build collection and loadout screens
Depends on: GACHA-02

- [ ] Show characters with their forms, abilities, constellations, profile and voice lines
- [ ] Choose which unlocked abilities each unit brings to future runs
- [ ] Filter and sort by school, role, element and rarity
- **Done when:** a loadout set here is the one that appears in the next run

### META-03: Build the home screen
Depends on: META-01

- [ ] Show the chosen protagonist in her school, with touch reactions and Japanese greetings that vary by time and season
- [ ] Give access to runs, memory modes, gacha, collection, manga and settings
- **Done when:** every mode can be reached within two taps

### MEM-01: Save a unit to memory
Depends on: META-01

See Concept 13. Only after a win.

- [ ] Let the player pick one magical girl on the victory screen, with a full view of each build
- [ ] Save a complete, versioned snapshot of stats, abilities, equipment and constellations
- [ ] Build the memory collection, with names, notes, favourites, filters and confirmed deletion
- **Done when:** later upgrades do not change a saved unit, and a loss never offers a save

### MEM-02: Build the memory arena
Depends on: MEM-01

- [ ] Build teams from saved units, without two forms of the same character
- [ ] Create 15 single battles at full team strength, with rising difficulty and special rules
- [ ] Record best results
- **Done when:** the last battles need well-optimised teams, and every battle has been shown to be winnable

### MEM-03: Build memory runs
Depends on: MEM-01, RUN-06

Agree with the user how these differ from main runs. Open points are how many saved units to bring, whether the gacha appears, and what the rewards are.

- [ ] Ask the user about the points above and update Concept 13
- [ ] Start runs with saved units, at higher difficulty
- [ ] Add difficulty levels with special conditions
- **Done when:** a memory run can be completed, and playing one never damages or removes a saved unit

---

## M4 Vertical slice

The purpose is to set the quality level for all later content.

### ART-01: Create the style guide
Depends on: none (Q13 must be answered to finish)

- [ ] Ask the user how final art will be produced (Q13)
- [ ] Define line, colour, proportions and shading for magical girls, and the contrasting style for enemies
- [ ] Define the look of battles: 2D anime sprites in a 3D world (Concept 15), and how terrain is shaded so that sprites and 3D scenery belong together
- [ ] Define the look of the interface, logo, manga and dialogue portraits
- [ ] Include the rules in Concept 2: no nudity, and nothing sexual
- [ ] Write it in `docs/STYLE_GUIDE.md` with sample images
- **Done when:** the user has approved the guide

### ART-02: Build the character production pipeline
Depends on: ART-01, SETUP-05

- [ ] Make one test sprite with moving layered parts and one drawn frame by frame, compare their look and cost, and have the user choose
- [ ] Set sprite size, pixel density, pivot point, file format and memory budget for Android
- [ ] Build a reusable sprite scene with front and back views and mirroring, sharing animations between units where possible
- [ ] Define the animations: idle hover, fly, attack, cast, hit, defeat, victory, EX technique
- [ ] Define the 2D art each unit needs: portrait, expressions, gacha art, icon, cut-in
- [ ] Add a scene for checking one character's complete set
- [ ] Write the steps and file naming in `docs/CONTENT_GUIDE.md`
- **Done when:** one character has gone through every step and appears properly in a battle on Android

### ART-03: Create school 3's art and one witch's art
Depends on: ART-02, CHAR-01, ENEMY-01

- [ ] Design the uniform: white button-up shirt, pleated skirt, beige sleeveless sweater
- [ ] Create civilian and magical girl art for the 5 characters
- [ ] Create one transformation scene and the EX technique cut-ins
- [ ] Create art for the first area's enemies and witch
- [ ] Create one finished battlefield theme
- **Done when:** a whole battle has no placeholder art, and the user has approved the look

### AUDIO-01: Build audio and set its direction
Depends on: SETUP-07

The user finds the voice acting, and agents write the lines. Music is on hold until the user asks for it, so do not make or search for any. `docs/voice/README.md` explains the scripts, line IDs and recordings.

- [x] Define the list of voice lines each unit needs (`docs/voice/slots.csv`)
- [ ] Have school 3's Japanese lines checked by a fluent speaker before recording. A voice actor's corrections count
- [ ] Build effects, ambience and voice playback with separate volumes, and a music channel for later
- [ ] Play `assets/voice/<character>/<line ID>.wav` when its situation happens, choosing among numbered versions, and stay silent if the file is missing
- [ ] Make the most important line win when several happen at once, such as an ally losing her last form over an ordinary hit
- [ ] Show the English meaning as a subtitle, using translation keys made from the script files
- [ ] Choose compressed import settings for recordings, to keep the Android build small
- [ ] Run `tools/voice/voice_scripts.py` with the automated tests
- [ ] Add basic sound effects
- **Done when:** a recording placed in the folder plays in the right situation with its subtitle, a missing one causes no error, and the volumes work

### STORY-02: Build the manga reader
Depends on: SETUP-07

- [ ] Show pages right to left, with page view and panel-by-panel view
- [ ] Support zoom, swipe, bookmarks and double pages on wide screens
- [ ] Keep text separate from art, so that it can be translated
- [ ] Lock chapters until they are earned, and show how to earn them
- [ ] Load pages without using too much phone memory
- **Done when:** a 20-page sample chapter reads smoothly on a phone and on desktop

### STORY-03: Make school 3's first manga chapter
Depends on: STORY-02, STORY-10, ART-01

- [ ] Write the script and page layout, and have the user approve it
- [ ] Produce about 20 pages
- [ ] Unlock it after the player's first run, won or lost
- **Done when:** the chapter can be unlocked and read in the game

### QA-01: Review the vertical slice with the user
Depends on: ART-03, AUDIO-01, STORY-03, META-03, UI-03

- [ ] Measure frame rate, memory use and battery use on a mid-range Android phone
- [ ] Give the user builds for all platforms, and record their feedback
- [ ] Estimate the work needed per character, enemy and chapter, and adjust M5 and Q14
- **Done when:** the user has approved the quality level for the rest of the game

---

## M5 Content

### Design and writing (can begin at any time)

### CHAR-10: Write school 3's character sheets
Depends on: none

Use the sheet in Concept 7 and the school details in Concept 8. Follow this order for every school: propose, get the user's approval, then record it in `docs/characters/<ID>.md`. Write the voice script (`docs/voice/README.md`) along with the sheets, because it shows the personality best.

The five sheets are written and marked [Proposal]. Only the user's approval is missing.

- [ ] Get the user's decision on the five characters, their names and the school's name, and make the changes they ask for
- [ ] After approval, remove the [Proposal] marks in `docs/characters/` and Concept 8, and record the names in Concept 7 and Q6
- **Done when:** the user has approved all five

### CHAR-11: Write school 1's character sheets
Depends on: none

- [ ] Write the student morals committee head and the student council president in full
- [ ] Propose the three weirdos the president brought, at least 2 options for each
- [ ] Show the protagonist's suffering politeness, and why the team works in spite of itself
- [ ] Propose names, forms and combat roles based on information and planned synergy
- **Done when:** the user has approved all five

### CHAR-12: Write school 2's character sheets
Depends on: none

- [ ] Write the pink-haired protagonist, the twintailed tsundere, the athletic kuudere, the hyper-feminine airhead and the gloomy bookworm
- [ ] Lean fully into the stereotypes, with one surprising truth for each girl
- [ ] Describe each ambiguous relationship with the protagonist, within the romance rules in Concept 2
- [ ] Design the spell nullification power, and strong effects with drawbacks
- [ ] Propose names, forms and combat roles
- **Done when:** the user has approved all five

### CHAR-13: Write school 4's character sheets
Depends on: none

- [ ] Write the kind, enthusiastic, airheaded idol leader
- [ ] Propose the four other idols, at least 2 options for each, based on idol unit tropes
- [ ] Propose the unit's name, image colours and first song idea
- [ ] Propose forms and combat roles in which even attackers help the team
- **Done when:** the user has approved all five

### CHAR-14: Write school 5's character sheets
Depends on: none

- [ ] Write the level-headed, patriotic, charismatic leader
- [ ] Propose the four other members, at least 2 options for each, covering areas such as logistics, planning and training
- [ ] Propose forms and combat roles based on terrain, positioning and supporting soldiers
- **Done when:** the user has approved all five

### CHAR-15: Write school 6's character sheets
Depends on: none

- [ ] Write the protagonist: a deadpan android who calculates perfect sequences and slowly discovers friendship
- [ ] Propose who made her and why, and how an artificial girl can use magic, in line with STORY-10
- [ ] Propose the four other members, at least 2 options for each, using sci-fi anime tropes
- [ ] Explain what makes this school unusual and how it connects to the wider world
- [ ] Propose forms and combat roles based on resources and combos
- **Done when:** the user has approved all five

### CHAR-16: Write the lone operatives
Depends on: none

- [ ] Propose 6 lone operatives of clearly different archetypes, each with a reason for working alone
- [ ] Decide where each appears, and whether any connects to a school's story
- [ ] Propose names, forms and combat roles
- **Done when:** the user has approved them

### ENEMY-10: Design the enemies
Depends on: none

See Concept 10. They must contrast starkly with the magical girls.

- [ ] Write descriptions of at least 12 ghouls with varied humanoid bodies, all misshapen and apathetic
- [ ] Write descriptions of at least 10 demons that are truly frightening
- [ ] Write 9 witches aged from their 30s to 80s and over, some superficially attractive, all visibly horrible people
- [ ] Give each witch a magical speciality, personality, voice direction and corrupted battlefield
- [ ] Design 6 nemeses, one per protagonist, with a personal connection to her
- **Done when:** the user has approved the designs, recorded in `docs/enemies/`

### STORY-10: Write the world and main story outline
Depends on: none (Q7 must be answered to finish)

- [ ] Offer the user 2 or 3 options for the origin of magic and the aims of witches
- [ ] Propose names for the country and main city, and describe daily life, government, military and schools
- [ ] Outline each school's core story, and how the schools' stories connect
- [ ] List at least 2 side stories per school
- [ ] Divide each story into chapters, matched to points in the player's progress
- **Done when:** the user has approved the outline, recorded in `docs/STORY.md`

### Production (after QA-01)

### CHAR-20: Produce school 1
Depends on: QA-01, CHAR-11

Split this into one task per character when it begins. The same applies to CHAR-21 to CHAR-25.

- [ ] Build the information tools: earlier intent display, weakness marks, conditional spells, planned bonuses
- [ ] Create all units with abilities, constellations, art, voice slots and tests
- [ ] Design the uniform: smart blazer, pleated skirt, tie
- [ ] Write 10 events for this route, including the president causing trouble
- [ ] Add the nemesis
- **Done when:** the route can be won, and simulations show that it rewards planning over raw power

### CHAR-21: Produce school 2
Depends on: QA-01, CHAR-12

- [ ] Build abilities with several visible outcomes, strong drawbacks, jealousy effects and spell nullification
- [ ] Create all units with abilities, constellations, art, voice slots and tests
- [ ] Design the uniform: white top, navy skirt and collar, red scarf
- [ ] Write 10 harem romcom events, following Concept 2
- [ ] Add the nemesis
- **Done when:** the route can be won, and its results vary more than other routes without feeling unfair

### CHAR-22: Produce school 4
Depends on: QA-01, CHAR-13

- [ ] Build songs, 3D formations, follow-up attacks and the Cheer gauge
- [ ] Create all units with abilities, constellations, art, voice slots and tests
- [ ] Design an original uniform: long-sleeved pleated dress under a short-sleeved sailor over-dress
- [ ] Write 10 events about idol work and livestreaming, with viewer comments in the Japanese style
- [ ] Add the nemesis
- **Done when:** the route can be won, and simulations show teamwork beating a single strong unit

### CHAR-23: Produce school 5
Depends on: QA-01, CHAR-14, AI-02

- [ ] Build terrain creation, soldier transport, forced positioning and priority targets
- [ ] Increase soldier access on this route, and add soldier upgrades
- [ ] Create all units with abilities, constellations, art, voice slots and tests
- [ ] Design the uniform: military jacket, cap, pleated skirt
- [ ] Write 10 events about military duties and soldiers
- [ ] Add the nemesis
- **Done when:** the route can be won, and soldiers contribute a meaningful share of its results

### CHAR-24: Produce school 6
Depends on: QA-01, CHAR-15

- [ ] Build the Charge resource, cooldown resets, changing abilities and attack gates
- [ ] Prevent endless combos, or cap them safely
- [ ] Create all units with abilities, constellations, art, voice slots and tests
- [ ] Design the uniform: slim, form-fitting sleeveless one-piece dress with a wide shoulder-covering collar
- [ ] Write 10 events with sci-fi themes
- [ ] Add the nemesis
- **Done when:** the route can be won, and long combos are possible, readable and satisfying

### CHAR-25: Produce the lone operatives
Depends on: QA-01, CHAR-16

- [ ] Create all units with abilities, constellations, art, voice slots and tests
- [ ] Add them to both gachas and to events
- **Done when:** each is useful to teams from at least two schools

### CHAR-26: Complete school 3's cross-school features
Depends on: CHAR-20, CHAR-21, CHAR-22, CHAR-23, CHAR-24

School 3 is the easy learning route at first. After several runs, its unique role is to have the greatest access to other schools' characters.

- [ ] Raise the odds of other schools' characters on this route as the player progresses
- [ ] Add bonuses for unusual mixed teams
- [ ] Write 10 events in which girls from different schools meet
- [ ] Add the nemesis
- **Done when:** late-game school 3 teams draw from more schools than any other route in simulation

### ENEMY-20: Produce the remaining enemies and areas
Depends on: QA-01, ENEMY-10

- [ ] Create the approved ghouls, demons and witches, with art, sound and behaviour
- [ ] Create at least 5 more battlefield themes with different vertical layouts
- [ ] Add areas that are unlocked between runs
- **Done when:** three runs in a row can have different enemies, bosses and areas

### STORY-20: Produce the manga and dialogue
Depends on: STORY-03, STORY-10

Split this into one task per school when it begins.

- [ ] Make the core chapters for all six schools
- [ ] Make the side stories
- [ ] Write filler dialogue scenes for runs, including conversations between particular pairs of characters
- [ ] Write reactions to forms being lost, following Concept 3
- **Done when:** each approved chapter in `docs/STORY.md` can be unlocked and read

### AUDIO-02: Produce the remaining music and voices
Depends on: AUDIO-01, QA-01

- [ ] Ask the user whether music is still on hold
- [ ] Create a battle theme for each school, boss themes, insert songs for school 4, and an opening theme
- [ ] Write voice scripts for every other unit, once her sheet is approved, and for every witch, with a separate set of slots for enemies. The user finds the voice acting
- [ ] Add the user's recordings, and list what is missing
- [ ] Have a fluent speaker check all the Japanese
- **Done when:** no placeholder audio remains

---

## M6 Release

### QA-02: Balance the game with simulations
Depends on: GACHA-02, ENEMY-20, CHAR-26

- [ ] Write a tool that plays complete runs without graphics, and reports win rate, length, and pick and win rates for each unit
- [ ] Check that perfectly synergistic teams appear in about 1 in 20 runs
- [ ] Check that a new player on school 3 with no improvements can win, and that vanilla runs stay enjoyable
- [ ] Adjust rates, rewards and difficulty in data
- **Done when:** no unit is far above or below the others in its rarity, and the targets in Concept 11 are met

### QA-03: Test accessibility and usability
Depends on: QA-01

- [ ] Check text size, colour-blind play, reduced flashing and motion, and remappable controls
- [ ] Watch new players try the tutorial, and fix what confuses them
- **Done when:** the whole game can be played with each of these options turned on

### QA-04: Optimise and test on devices
Depends on: ENEMY-20, CHAR-26

- [ ] Reach 60 fps on desktop and at least 30 fps on a mid-range Android phone
- [ ] Reduce download size and memory use
- [ ] Test suspending, calls, rotation, low storage and different screen shapes on Android
- [ ] Test different Linux distributions and Windows versions
- **Done when:** no crash occurs in 10 hours of automated play on each platform

### REL-01: Prepare the release
Depends on: QA-02, QA-03, QA-04, STORY-20, AUDIO-02

- [ ] Ask the user where the game will be sold or shared, its price, and the licence of the repository
- [ ] Check that every asset is recorded in `docs/ASSET_LICENCES.md` and may be used
- [ ] Prepare the icon, screenshots, trailer, store text, age ratings and credits
- [ ] Prepare signed builds, with keys kept out of the repository
- **Done when:** the user has approved the final builds and store pages
