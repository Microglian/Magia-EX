# Magia EX: concept document

This is the shared vision for the game. Every agent reads it before starting work and updates it whenever a design decision is made or changed. The work itself is listed in [`TASKS.md`](../TASKS.md).

## How to read and maintain this document

- **Unmarked text is the user's decision.** Do not change its meaning without asking the user.
- **[Proposal]** marks something an agent filled in. Build on it so work can continue, but keep it easy to change. When the user approves it, remove the mark. When they reject it, replace it.
- **Q-numbers** (such as Q3) refer to [section 16](#16-open-questions). Each has a working assumption to use until the user answers.
- When you aren't sure what design the user wants, ask the user. Do not silently invent canon.
- When a question is answered, write the answer into the relevant section, delete the question, and fix any task in `TASKS.md` that it affects.
- Numbers marked [Proposal] are starting points for balancing. They belong in data files, never in code.

## Contents

1. [Premise and pillars](#1-premise-and-pillars)
2. [Audience, tone and cultural rules](#2-audience-tone-and-cultural-rules)
3. [World](#3-world)
4. [Game structure](#4-game-structure)
5. [The run](#5-the-run)
6. [Tactical battles](#6-tactical-battles)
7. [Characters, forms and units](#7-characters-forms-and-units)
8. [Schools and protagonists](#8-schools-and-protagonists)
9. [Lone operatives, soldiers and civilians](#9-lone-operatives-soldiers-and-civilians)
10. [Enemies](#10-enemies)
11. [Gacha](#11-gacha)
12. [Progression between runs](#12-progression-between-runs)
13. [Memory modes](#13-memory-modes)
14. [Story and manga](#14-story-and-manga)
15. [Presentation and technology](#15-presentation-and-technology)
16. [Open questions](#16-open-questions)
17. [Glossary](#17-glossary)

---

## 1. Premise and pillars

Magia EX is a single-player roguelite gacha tactics RPG. Teams of magical girls fly around a three-dimensional grid, fighting witches, demons and associated monsters to protect a futuristic world from evil. It is made in Godot for Windows, Linux and Android.

The player plays many **runs** of a procedurally generated roguelike. Each run can change how future runs play, by upgrading characters, adding new potential characters or drops, unlocking new areas, and so on.

**Pillars.** Use these to settle small design choices.

1. **It feels like flying.** Battles should feel like magical girls flying around fighting monsters. Flight is a powerful choice that costs mana: a help in normal battles, and essential against bosses.
2. **Every run is a fresh gacha account.** The player works with a different, limited set of characters each time, instead of always using the same ones. A perfectly synergistic team is possible in a run but quite rare.
3. **Characters come first.** There is a large cast of unique and interesting magical girls, each with proper appeal to hardcore anime fans.
4. **Bright girls, dark world.** Light-hearted school life stands in stark contrast to terrifying enemies.
5. **Made by a weeb, for weebs.** It should feel like something made by a hardcore, subs-only anime fan.

## 2. Audience, tone and cultural rules

### Audience

People who have been watching subbed anime for a few years and know its tropes.

### Tone

Think around the level of *A Certain Scientific Railgun*. There is plenty of room for light-hearted scenes, slice of life and comedy, but the girls are also protecting civilisation from the forces of evil, and that matters. When it needs to feel dark, it should feel dark.

### Rules for all writing

- The user is not particularly interested in traumatised characters. Do not give characters traumatic pasts as motivation or as a hidden side. Build depth from comedy, obsessions, contradictions, small embarrassments and affection for each other. Danger and dark moments belong to the present story.
- Use Japanese anime tropes freely. Popular niche tropes have their place too.
- Nothing may feel localised to western sensibilities or understandings. Do not use English expressions, jokes, memes or references.
- Any voice lines are in Japanese.
- [Proposal] On-screen text is English in the style of faithful fan subtitles: honorifics are kept (-san, -chan, -senpai, -sama), names are family name first, and culture-specific words such as *senpai*, *bento* and *bunkasai* are not replaced with western equivalents. See Q5.
- [Proposal] Jokes should be structured as Japanese comedy: *boke* and *tsukkomi*, running gags, exaggerated reactions, misunderstandings, and characters slipping into chibi expressions.
- [Proposal] Everyday scenes use Japanese school life: seasonal events, club activities, student council, cultural and sports festivals, school trips, shrine visits, cram sessions, convenience store stops on the way home.

### Romance and fanservice

- Yuri-bait and harem romcom energy are wanted, especially at school 2, within yuri norms and never too explicit.
- The cast are school students, so this side of the game is played through comedy, blushing, jealousy, hand-holding, accidental closeness and ambiguous feelings. It is always non-sexual, in writing, art, animation and camera work.
- [Proposal] Transformation scenes use light, ribbons and motifs. They show no nudity.

### Rules for the cast

- All characters are female, except soldier NPCs, ghouls and civilian NPCs, who can be anyone.
- Tomboys are welcome. They like being female, and they have feminine and vulnerable moments as well.

## 3. World

- The setting is a futuristic world under constant threat from witches, demons and other monsters.
- **It is strictly humanity, and what humanity has invented, against evil.** There are no aliens. Technology in the setting, however advanced, was made by people.
- **There is no time travel.** Nobody visits the past or the future, and no story depends on it. Stopping time is allowed, but it costs mana and nobody gains time from it: whoever stops time freezes later for as long. Dreams and calculations may show what is likely, but the future is not fixed.
- The country has to train many magical girls to defend itself, so there are dedicated **magical girl training schools**. Each fields its own magical girl teams.
- A run is, in the story, a **mission to search for and defeat an important monster**. Missions are a routine part of life. Most teams do around one a month, more in-demand teams do several a month, or even a couple a week.
- Magical girls very rarely die, but they can suffer significant injuries, enough to stop them using certain magical girl forms for a while.
- **How characters feel about losing forms:** losing one form is a concern but not a cause for great fear. A girl with *no* forms left is seen as a vulnerable civilian at genuine risk of death. Dialogue must reflect this difference.
- The military fights alongside magical girls, and ordinary soldiers help on missions.
- [Proposal] The country is a near-future Japan-like nation with real seasons and school customs. Cities mix familiar neighbourhoods with sky-rails, holographic signs, barrier towers and floating districts, which also gives battle maps good vertical terrain. See Q6 for its name.

Undecided and important to the story: where magic comes from, what witches want, and how witches, demons and ghouls are related. See Q7.

## 4. Game structure

| Mode | What it is | Units used |
| --- | --- | --- |
| **Main runs** | The main roguelite mode | Units gathered during that run |
| **Memory arena** | Single battles at full team strength | Saved memory units |
| **Memory runs** | Higher-difficulty roguelike runs | Saved memory units |
| **Manga library** | Reads unlocked story chapters | None |

The overall loop:

1. Choose a protagonist and start a run.
2. Fight battles, resolve events, and spend tickets on the in-run gacha to build a team.
3. Win or lose, earn out-of-run resources, out-of-run gacha tickets and story chapters. After a win, also save one magical girl to memory.
4. Improve magical girls, pull on the out-of-run gacha, read new chapters, and unlock protagonists, areas and drops.
5. Start another run, or take the saved units into the memory modes.

[Proposal] The home screen is the chosen protagonist's school life hub, with her on screen in uniform.

[Proposal] The game is fully offline, has no real-money purchases and no timers that make the player wait. The gacha is a game mechanic only. See Q8.

## 5. The run

### Starting a run

- The player chooses which protagonist to start as. At first, 3 protagonists are available, and more are unlocked through gameplay.
- [Proposal] The first three are protagonists 1, 2 and 3, because the brief numbers them in that order and protagonist 3's route is meant for learning. The game suggests protagonist 3 to new players. See Q3.
- The run starts with the chosen protagonist plus **two random magical girls from the same school**, drawn from those the player has unlocked. These two are always different characters from each other. [Proposal] They are also never another form of the protagonist.
- [Proposal] The run starts with 10 tickets and ¥60, so that the first pulls come before the first battle.
- The choice of protagonist affects what can happen. Examples: her personal nemesis can show up, and characters from her school are more likely to appear.

### During a run

- The player faces a series of tactics battles of varying difficulty, deploying magical girls to win.
- The player also meets many other events that add new options: equipment, stat bonuses, extra abilities, extra magical girls, soldiers and so on.
- Tickets accumulate and are spent on the [in-run gacha](#11-gacha). They last for that run only.
- **Defeated magical girls are retired for the run** unless the player finds a way to revive them. Other magical girls (forms) of the same character can still be deployed if the player has them.
- Dialogue scenes happen during runs. They are like filler episodes and typically change nothing permanently.

How it works [Proposal]:

- **HP carries over between battles.** Everyone recovers 15% of maximum HP after a victory, and at least 40% after a boss. Mana, cooldowns and the EX gauge start fresh each time.
- Each victory gives tickets, money and a choice of one item out of three. Elite battles and bosses give better ones. In a rescue, each civilian who is safe at the end gives one more ticket.
- Each girl wears up to 3 pieces of equipment, which can be changed at any time outside battles and scenes. She can learn 2 extra abilities. A third replaces the oldest.
- At most 2 soldiers fight in each battle. The others wait in reserve. Soldiers who fall are gone for good.
- At a camp there is time for one thing: rest (45% HP), train (Attack and Magic +8% for one girl) or talk. Talks are quiet scenes with small lasting gifts.
- A duplicate gives a constellation for the run: main stats +8%, up to 6 times. It also brings her back if she was defeated.
- No event is seen twice in a run.
- Each protagonist's run has its own rules. Reika sees the whole map, chooses from four rewards, and her team recovers 20%. Mahiru's tickets depend on luck, up to 2 more or fewer. Koharu's team recovers 28%, and starts with a talisman that revives and an onigiri.

### Map and pacing [Proposal]

- A run is a branching route across 3 areas. Each area has about 7 steps and ends with a boss. The last boss is the monster the mission was sent to defeat.
- A run takes 60 to 90 minutes and can be suspended and resumed at any moment, which matters on Android.
- The player sees the type of the next few nodes, and chooses a path.

| Node | Contents |
| --- | --- |
| Battle | A normal fight that gives tickets and a small reward |
| Elite battle | A harder fight that gives better rewards |
| Boss | A witch or major demon at the end of an area |
| Event | A dialogue scene with a choice and a consequence |
| Camp | Heal, swap equipment, or watch a team conversation |
| Shop | Spend run money on items and equipment |
| Rescue | A battle with civilians to protect |
| Reinforcements | Soldiers or a lone operative may join |

Each area has its own places and enemies: the town at dusk (streets and a shrine), the drowned district (rooftops and a harbour) and the witch's domain, where her thread has taken over the city. The bosses are the Hell Colossus, the Mother of Ghouls and the Thread Witch. A camp always comes just before the boss, no route has more than two elite battles in an area, and two never follow each other.

Battlefields are put together from hand-made pieces, sometimes with a river or a wall across the middle to give flight a use.

### The tutorial run

A short run, started from the title screen, explains the game step by step and shows everything that matters in a run. It is played with a team of three: Mahiru, Karin and Kurumi. After a few battles Mio joins as the fourth, to show the gacha.

How it works [Proposal]:

- Mahiru slept through the mission briefing, so Karin explains everything again. Kurumi and Mio explain what suits them.
- It is one area of 8 steps, with 4 or 5 small battles: walking and abilities, flying over a river and diving, a rescue with EX techniques, perhaps strong enemies, and a young Hell Colossus as the boss. In between come a scene, equipment, the gacha, a shop, a choice between soldiers and strong enemies, and a camp.
- An arrow shows what to press. While a step is shown, only that can be done. After the steps of a battle, the player finishes it freely.
- Rewards and pulls are fixed. Mio comes with the tenth pull, after the third battle.
- A lost battle can be tried again and defeated girls come back, with a note that a real run is not so kind.
- It has its own save, so a run in progress is never lost. It can be left, continued, ended at almost any step and played again.

### Ending a run

- A run is won by defeating the mission target.
- [Proposal] A run is lost when a battle is lost, meaning every deployed magical girl is defeated. If the protagonist is defeated but the battle is won, the run goes on without her. See Q9.

## 6. Tactical battles

### The grid

- Battles take place on a **three-dimensional cuboid grid** of varying size. Moving in three dimensions is a given.
- [Proposal] Sizes range from about 8 × 5 × 8 cells for small fights to 18 × 12 × 18 for bosses. The middle number is height.
- [Proposal] Code uses Godot's axes, so **Y is up**, and cells are `Vector3i`. In player-facing text, say "altitude" instead of naming an axis.

### Flight and height

The user's decision, after playing the first prototype: using the third dimension fully in every fight is taxing, so **flight costs mana**.

- Taking off costs a significant amount of mana. Ending a turn in the air costs a little, and more at higher altitudes.
- With 60 mana as the common pool, taking off normally costs **12 to 18 mana**, and some characters fly more cheaply than others. Spells use the same mana, so every flight competes with them.
- **In normal battles, flying often should feel wasteful.** It is mostly for crossing terrain, such as rivers and walls, and for getting the best angle for a big attack.
- **In boss battles, flight is a major feature.** The extra freedom is critical for hitting weak spots and avoiding attacks.

How it works [Proposal]:

- Girls walk for free: up to their Move, climbing 1 cell and dropping 3 at most. Walls of 2 or more cells and water need flight or a way around.
- Girls regain 15 mana each turn. Take-off costs in school 3: Nagomi 12, whose element is wind, Sae 13, who strikes from above, Koharu 15, Tsugumi 16 and Himeka 18, who prefers solid ground. The cost is `take_off_cost` in each file in `data/units/`.
- Ending a turn in the air costs **4 mana, and 2 more for each level of altitude**. At altitude 3 that is 10.
- Flying uses the 6 face-adjacent directions, and a Move of 5 means a path of up to 5 cells. Landing is free, and so is crossing something and landing in the same move, apart from taking off. After landing, she must pay to take off again.
- A girl without the mana to stay up glides down unhurt when her turn ends.
- A girl who is pushed off a ledge takes off by herself if she has the mana. Otherwise she falls. Slamming her into the ground ends her flight.
- Winged enemies follow the same rules, so they land when they run out of mana. Other enemies and all soldiers cannot fly.
- Water washes units ashore and hurts them like a fall of 4 cells. In open sky with nothing below, those who can fly return to solid ground, hurt in the same way, and others are defeated.
- **Dive:** coming down 2 or more cells in flight before attacking adds 30% damage that turn.
- Cover lowers damage by 30%. It counts when something solid stands beside the target on the attacker's side. Line of sight and cover are worked out in full 3D.
- A unit pushed into terrain or another unit takes damage for the distance it had left, and a unit hit this way is hurt too. Falling costs 8% of maximum HP for each cell after the first.
- A unit launched into the air that cannot fly **stays there until its own turn**, then falls. Teammates can use that time to attack it.
- Units that fill several cells cannot be pushed, and an area attack hits them once.

Bosses [Proposal]:

- **Weak spots** are high on the body and take double damage, while the rest is heavily armoured. An attack on one cell reaches a weak spot only from the same altitude or above. An area attack reaches it by covering it.
- **Attacks that wind up** mark their cells one turn ahead, for everyone to see, and strike when the boss's next turn starts. The Hell Colossus marks almost the whole ground, so the girls must take off, climb something or hide behind a building.
- Boss maps have a few high places to land, where hovering costs nothing.

`tools/measure_flight.gd` checks the balance with computer-controlled girls. In 30 battles for each case, girls who may not fly won all normal battles, as girls who may fly did. Against the Hell Colossus they won 13, and girls who may fly won 30. Girls who may fly took off about once each in a battle, and ended 21% of turns in the air on The Riverbank, 29% on Rooftops at Night and 23% against the boss. With hovering at 3 mana and 1 more per level, this rose to about a third in normal battles, so the higher cost stays.

### Area shapes [Proposal]

Abilities use shapes that make all three axes matter: line, beam, column, plane, cone, cube, sphere, cross (all 6 directions), ring and chain. Every shape can be rotated or aimed on all axes unless its description says otherwise.

### Turns

- Turn order is an **initiative system based on each unit's speed stat**, following *Honkai: Star Rail*'s approach to action value and turn speed.
- Units act one at a time, in an order the player can always see.

The rules, matching [that game's documented behaviour](https://srl.keqingmains.com/combat-mechanics/turn-order/turn-order-mechanics):

- Every unit has an **action gauge** of 10,000, which runs down at a rate equal to her speed. **Action value** (AV) is the time left until she acts: `remaining gauge ÷ speed`. A unit with 100 speed acts every 100 AV, and one with 160 speed every 62.5 AV.
- The unit with the lowest AV acts next, and that AV passes for everyone. After her turn, her gauge refills to 10,000.
- **A speed change takes effect at once.** The remaining gauge stays the same, so `new AV = old AV × old speed ÷ new speed`. A percentage speed bonus is worked out from base speed.
- **Advance** and **delay** change the remaining gauge by a percentage of the full 10,000, whatever the unit's speed. An advance cannot take the gauge below 0. A delay can push it above 10,000.
- **Act immediately** sets the gauge to 0, even for a unit that was delayed. This is different from "advance 100%".
- A unit whose turn was brought to 0 by an effect acts before others at 0. Other ties go to the player's side first, then to the earlier team slot.
- An **extra turn** does not use or refill the gauge.
- [Proposal] Time is counted in **rounds** for reinforcements and "survive" objectives. The first lasts 150 AV and each later one 100 AV.
- [Proposal] EX techniques are used on the girl's own turn, for now. *Star Rail* lets ultimates interrupt at any time, which the prototype should be used to judge.

What a unit does with her turn [Proposal]:

- On her turn a magical girl can move and use one action, in either order. Some abilities allow extra movement or actions.
- Enemies show their **intent** (target and affected cells) where possible, so that planning matters.
- Moves can be undone until something has been revealed or an action has been used.

### Stats and resources [Proposal]

| Stat | Use |
| --- | --- |
| HP | Reaching 0 means defeat |
| Attack / Magic | Strength of physical and magical abilities |
| Defence / Resistance | Reduces physical and magical damage |
| Speed | How often she acts (see Turns) |
| Move | Cells she can walk or fly in a turn |
| Mana | Spent on abilities and flight, partly regained each turn |
| EX gauge | Fills through fighting, spent on her **EX technique**, a flashy ultimate with a cut-in |

Damage shown before confirming is exact. Attacks do not randomly miss, except where randomness is a character's identity, as at school 2.

### Elements [Proposal]

Use few enough elements that a new player remembers them. A starting set is Flame, Water, Wind, Thunder, Light and Dark. Light and Dark are strong against each other, and the rest form a cycle: Water beats Flame, Flame beats Wind, Wind beats Thunder, Thunder beats Water. A strong element deals 125% damage and a weak one 80%. See Q10.

### Deployment and defeat

- [Proposal] Up to 5 magical girls are deployed at once, chosen from everyone recruited in the run. Up to 2 soldiers fight as well, in separate slots.
- **Two forms of the same character can never be in the team at once.**
- Reading used here: *team* means the girls deployed in a battle. The run's roster may hold several forms of one character, because the brief says that after one form is defeated, another form of her can still be deployed. [Proposal] Not in that same battle, only from the next one. See Q11.
- [Proposal] When a girl reaches 0 HP her transformation breaks. She drops to her civilian form and is evacuated, so nobody appears to die through ordinary play. If it was her last form, allies react with real fear for her.

### Objectives [Proposal]

Defeat all, defeat the target, survive for a number of turns, protect civilians, protect a structure, reach or escape an altitude, destroy a ritual before it completes, escort soldiers.

### Showing 3D space clearly [Proposal]

This is the largest usability risk, especially on phones. The first prototype must prove these:

- A camera that rotates, tilts and zooms by mouse, keyboard, gamepad or touch. Because characters are 2D sprites, it turns in 90° steps with a smooth movement between them, and its tilt is limited so that sprites never look flat from directly above or below.
- An altitude slider that highlights one layer and fades the others.
- A drop line and ground shadow below each flying unit, with an altitude number.
- Walking takes one step: every place she can walk to is shown at once. Flying starts with its own button, then takes two steps: choose a column, then an altitude. The mana cost is shown before confirming.
- A confirm step for touch input, and touch targets large enough for a finger.
- Previews of path, line of sight, area, damage and enemy threat range.

What the prototype settled on:

- The camera has three tilts: 22°, 34° (the starting one) and 48°. The middle one shows both the cells and the sprites well. The low one hides more cells, and the high one makes sprites look flatter.
- The ground, walls and units in the way of the chosen unit or target become see-through dots in a circle around it.
- Tapping a cell chooses it and tapping it again confirms. The Fly button, or R and F, starts choosing an altitude. Tapping a place that can only be reached by flying chooses it and shows the cost.
- Girls have a blue circle and enemies a red triangle, so that sides never depend on colour alone.
- Looking at an enemy shows what it intends to do next.
- **When the camera is zoomed out, each unit's full picture is replaced by her face in a teardrop frame, like a pin on a digital map.** The user asked for this. [Proposal] The point touches her cell, a ring shows HP, and crowded pins lean apart. Statuses and weak spots show only when zoomed in.
- **Characters must be large enough to see well.** [Proposal] Units one cell tall are drawn 1.55 cells tall, and a battle starts zoomed in. Giants fill their own cells.

## 7. Characters, forms and units

Three terms are used exactly, in code and in documents:

- **Character:** a girl, with a name, personality, school and civilian form.
- **Form:** one of her magical girl forms. Each character has a civilian form and one or more magical girl forms.
- **Unit:** the playable version of one form. Each form is treated as a separate unit for things like the gacha, with its own rarity, stats and abilities.

[Proposal] A unit has:

- a rarity of 4★ or 5★
- a role, an element and a weapon or motif
- a basic attack, 3 ability slots, 1 passive and 1 EX technique
- alternative abilities, unlocked between runs, that can go in those slots
- 3 equipment slots
- 6 constellations
- a transformation scene, a victory pose, and Japanese voice lines

### Character sheet

Every character needs: ID, name in kanji and romaji, school, year, archetype, first impression, hidden side, vulnerable moment, relationships, likes and dislikes, speech style (pronoun, sentence endings, what she calls others), civilian design, forms, and what makes her appealing to anime fans.

### Naming

Schools 1 to 5 and their characters have approved names, listed in [characters/README.md](characters/README.md). The other characters, the other schools and the country have none yet. Documents use IDs such as `S1-LEAD` until the user approves names. File names always use IDs. Do not treat any invented name as canon before then. See Q6.

## 8. Schools and protagonists

Every school is a magical girl training school. Each has its own uniform, its own team, core storylines and side stories. Each has a protagonist whose route has a distinct playstyle.

| # | School | Uniform | Route playstyle |
| --- | --- | --- | --- |
| 1 | Elite private girls' school | Smart blazer, pleated skirt, tie | Strategy, information and planned synergy |
| 2 | Run-of-the-mill anime school | Classic sailor uniform | Strong, strange and unpredictable |
| 3 | Fairly ordinary school | White shirt, pleated skirt, beige sleeveless sweater | Straightforward, forgiving, later mixes schools |
| 4 | Arts school | Long-sleeved pleated dress under a short-sleeved sailor over-dress | Teamwork and buffs |
| 5 | Military school | Military jacket, cap, pleated skirt | Soldiers and battlefield control |
| 6 | Unusual sci-fi school | Slim sleeveless one-piece dress, wide shoulder-covering collar | Resource management and combos |

[Proposal] Each school's core team has 5 members, as the brief describes for schools 1, 2 and 3.

### School 1: elite private girls' school

- **Image:** elite, but this comes largely from higher formal test scores and high tuition fees. Students understand the laws of magic better, but are not necessarily better at wielding it.
- **`S1-LEAD`, protagonist 1:** head of the student morals committee. A proper young lady who always tries to follow correct procedure and is bad at handling curveballs.
- **`S1-PRESIDENT`:** the student council president, the curviest curveball of all. As the daughter of the school's largest donor, she is largely immune to criticism of her uncouth behaviour. She forced herself into protagonist 1's battle team.
- **Three more weirdos** (`S1-C`, `S1-D`, `S1-E`), brought along by the president. Their personalities are undecided.
- **Dynamic:** they make protagonist 1's missions tiresome, although she is too polite to complain.
- The school is Hōmeikan Girls' Academy (鳳鳴館女学院). Full sheets are in [characters/](characters/README.md):
  - Lead: Kokonoe Reika, whose politeness rises with her irritation. Light, declares plans and rewards following them.
  - President: Zaizen Ran, a human typhoon with endless energy who forces her way into people's lives and collects weird friends. She has a natural summer tan and a light *gyaru* look. She tried the look as a one-day joke to match the tan, was lectured by Reika at the gate, and kept it so that it happens every morning. Thunder, shares resources and reshuffles plans.
  - `S1-C`: Tanaka Hana, a *chūnibyō* "prophet" and scholarship genius from a tofu shop. Dark, delayed spells and traps.
  - `S1-D`: Tsukiyono Utata, always asleep, who searches her dreams for a future that ends well. Water, sees enemy intentions early.
  - `S1-E`: Kazamatsuri Fumi, a peculiar, obsessive reporter who must have the full story and is oblivious to danger while there is information to gather. Ran found her trying to convince a *yakuza* that she was invited to a meeting. Wind, scout who finds weaknesses.
- **Two kinds of strictness:** Reika's is about following the rules and being presentable, so that everyone can live harmoniously. Fumi's is about the truth being complete, whatever rule or danger is in the way.
- **Gameplay:** more strategic. The main cast has relatively weak powers but more access to information, and tools that help create and carry out synergistic plans.
- [Proposal] Mechanics: reveal enemy intents further ahead, mark weaknesses, set up delayed or conditional spells, see upcoming nodes and gacha contents, and gain bonuses when a declared plan is carried out. The president's kit breaks plans in helpful ways.

### School 2: run-of-the-mill anime school

- **Image:** a fairly ordinary school that hams up every anime stereotype. It should feel like a harem romcom. The uniform is the whole stereotype: white top, navy skirt, navy collar and red sailor scarf.
- **`S2-LEAD`, protagonist 2:** a pink-haired girl, somewhat lazy, who really likes cute things and is a bit of a womaniser within yuri norms. She joined her magical girl team because she thought the other girls in it were very attractive. She has the incredibly stereotypical unique power to **nullify some magic attacks**.
- **`S2-TSUNDERE`:** a twintailed tsundere.
- **`S2-KUUDERE`:** an athletic kuudere.
- **`S2-AIRHEAD`:** an extremely stereotypical, hyper-feminine airhead.
- **`S2-BOOKWORM`:** a gloomy bookworm who always seems on the verge of going a bit yandere.
- **Dynamic:** protagonist 2 has an ambiguous yuri-bait relationship with each of the four.
- The school is Koigaura High School (恋ヶ浦高校), a seaside school where anime clichés really happen far too often to be chance. The students call it お約束 (*oyakusoku*). Full sheets are in [characters/](characters/README.md):
  - Lead: Momose Mahiru, who says devastating things sincerely and collapses when anyone means it back. Wind, cancels spells in her open arms, but allies' healing and strengthening magic works only half as well on her.
  - Tsundere: Hiyama Karin, the childhood friend next door, honest with everybody except Mahiru. Flame, explosive with misfires.
  - Kuudere: Hayase Mio, swimming ace whose face never moves but whose sports watch beeps. Water, very fast, then must rest.
  - Airhead: Watanuki Kurumi, impossibly lucky, and always smiling because her tears bring bad luck. Light, random effects shown in advance.
  - Bookworm: Yoimachi Shiori, whose frightening habits nearly all have harmless explanations. Dark, curses that grow with jealousy.
- **Gameplay:** the school produces quite strong magical girls, but the unusual narrative powers around it make them all strange people. Powers tend to be more unpredictable, with larger effects and greater weaknesses.
- [Proposal] Mechanics: abilities with several possible results, all shown in advance; strong effects with a drawback; jealousy effects based on who is next to the protagonist; and a nullify that cancels the next eligible spell in an area, including allied ones.

### School 3: fairly ordinary school

- **Team:** a standard five-man band.
  - **`S3-HERO`, protagonist 3:** the hero.
  - **`S3-LANCER`:** trusts the hero but challenges her way of doing things.
  - **`S3-BRAINS`**, **`S3-BRAWN`** and **`S3-HEART`**.
- The school is Hiyorizaka High School (日和坂高校). Full sheets are in [characters/](characters/README.md):
  - Hero: Asumi Koharu, who cannot walk past someone in trouble. Light, all-rounder.
  - Lancer: Naruse Sae, cool and blunt, who objects to every plan of Koharu's and always prepares a second one. Thunder, single-target attacker.
  - Brains: Minase Tsugumi, a shy monster researcher who talks at double speed about her subject. Water, weakens and delays enemies.
  - Brawn: Kumagai Himeka, a tall tomboy who loves frills and wants to be called cute. Flame, protector.
  - Heart: Yuzuhara Nagomi, a gentle *onee-san* who hides her own injuries. Wind, healer.
- On the hero and lancer's first mission, the hero went back for a trapped child against orders. The lancer covered her and lost her only form for three months. Their trust and their arguments both come from that day.
- **Gameplay:** more straightforward and easier to grasp than the other routes, with good tools for recovering from mistakes.
- **Early game:** the easy route for learning.
- **Later:** once those options open up and the player has a good few runs behind them, this route has the greatest access to characters from other schools. Its unique function is combining the most unusual teams.
- [Proposal] Mechanics: healing, shields, revival, simple clear numbers, and later a bond bonus for each different school in the team.

### School 4: arts school

- **Uniform note:** similar in style to *YuruYuri*. The final design must be original.
- **`S4-LEAD`, protagonist 4:** a kind, enthusiastic, airheaded girl who has assembled a magical girl idol team, because she believes livestreaming their battles will inspire hope in civilians.
- **Four more idols** (`S4-B` to `S4-E`).
- The school is Saion Academy of Arts (彩音芸術学園), and the idol unit is **ハレノチ** (*Harenochi*), from the forecast phrase "cloudy, then sunny". Full sheets are in [characters/](characters/README.md):
  - Lead: Harumi Kanata, who sings slightly off key, and started streaming because a battle she broadcast by accident cheered somebody up. Light, builds stages and gives allies extra actions.
  - `S4-B`: Aizawa Yume, a retired child star, sugar on camera, dry but kind and good company off it. Dark, switches between support and attack.
  - `S4-C`: Mikage Akira, a dazzling prince who is hopeless at daily life, became a prince by walking into the wrong audition, and never gets lost in the sky. Wind, carries allies into position.
  - `S4-D`: Todoroki Kotori, a tiny Kansai drummer who does all the *tsukkomi* and secretly writes the love songs. Thunder, rhythm and follow-up attacks.
  - `S4-E`: Oshiage Hikaru, an idol otaku who worships her own teammates and cannot believe she is popular. Flame, makes one ally shine.
- [Proposal] Kanata's floating stages let allies stay in the air without spending mana, and Akira can take off for free.
- **Gameplay:** leans towards teamwork effects. Even damage-oriented characters might occasionally cast a buff on allies.
- [Proposal] Mechanics: formations in 3D space, songs that last several turns, follow-up attacks, and a **Cheer** gauge that fills as livestream viewers react to stylish play.

### School 5: military school

- **Image:** draws many students who want to contribute to the war effort beyond their work as magical girls. As well as fighting witches and such, they help with all sorts of military tasks, such as training, logistics and planning.
- **`S5-LEAD`, protagonist 5:** level-headed, patriotic, a charismatic leader who runs her team like a well-oiled machine.
- **Four more members** (`S5-B` to `S5-E`).
- The school is Sōrei National Defence High School (蒼嶺防衛高校), and the team is the Special Duty Seventh Platoon: five specialists whom other platoons found impossible to work with. Full sheets are in [characters/](characters/README.md):
  - Lead: Higano Tsukasa, calm and adored by every soldier, whose patriotism is a deep and serious love of the country's people, rice fields and station lunches. Flame, commands soldiers and marks targets.
  - `S5-B`: Yonekura Minori, a merchant quartermaster who traded one pencil up to a truck. Wind, drops supplies, heals and swaps units' places.
  - `S5-C`: Kitō Nodoka, a sweet, soft-spoken demon instructor who truly thinks a hundred laps are fun. Light, promotes soldiers and sends enemies to where they are waiting.
  - `S5-D`: Gunji Hotaru, a tiny strategist who talks like an old man, and whose plans always fail and always win. Dark, lures, pits and ambushes.
  - `S5-E`: Isurugi Kaname, a hot-blooded master builder who raises a fortress in three minutes and spends two of them on decoration. Thunder, builds and demolishes terrain.
- **Gameplay:** especially good access to soldier allies. All routes have events that add soldiers, but this one gets more of them and can upgrade them. Abilities manipulate the battlefield, terrain and positioning so that soldiers, who the player cannot directly control, are useful.
- **Example from the brief:** "deals damage, also any soldier able to attack the target will make it priority target during their next turns".
- [Proposal] Mechanics: build or destroy cover and platforms, lift soldiers to rooftops, pull enemies down to where soldiers can reach them, and call in barrages.

### School 6: unusual sci-fi school

- **Purpose:** gives the sci-fi parts of the setting a home.
- **`S6-LEAD`, protagonist 6:** an artificial girl learning emotions. She is a deadpan android who calculates perfect sequences and slowly discovers friendship.
  - [Proposal] Her comedy comes from taking words literally, reporting her own feelings as malfunctions, and solving everyday school problems with excessive precision. Her vulnerable moments come when a feeling will not fit her calculations.
  - [Proposal] Her civilian form is her ordinary school self in uniform, with small signs of being artificial. Losing all her forms puts her in the same genuine danger as any other girl.
  - [Proposal] On this route, long combos are her calculations made visible. As her story develops, her best results come from teammates she could not predict.
- **Four more members** (`S6-B` to `S6-E`).
- [Proposal] The school is Seikan Academy (星環学園), a white ring floating over the bay, built and constantly rebuilt out of its own students' inventions. The team is the After-School Robot Research Club. Full sheets are in [characters/](characters/README.md):
  - Lead: Shikina Hitoha, built by nine generations of the school's robot club as the friend they wished for. She could use magic from the day she first wished for something, which was to keep the clubroom open. She keeps a numbered list of her feelings as "errors". Thunder, long chains.
  - `S6-B`: Yamada Futsumi, a human girl who is pretty sure she is an alien, investigates it honestly, and can never quite prove it. Dark, gates that redirect attacks.
  - `S6-C`: Tokitō Maki, who can stop time at a high cost in mana, and uses it to be on time for school. Every second she gains is taken back in random freezes, so that by midnight she has lived exactly as long as everyone else. Wind, resets cooldowns and repeats actions.
  - `S6-D`: Kagohara Mayu, a shut-in genius who attends by cleaning robot and works forty hours to save five seconds. Water, stores and converts Charge.
  - `S6-E`: Kudō Rasen, a mad scientist devoted to drills, combining robots and cannons that fire once. Flame, spends everything in one shot.
- **Gameplay:** resource management and combos. This is the route for players who like coming up with complex plans on the fly and executing them deftly, in the way combo-loving "Jimmy" card game players do.
- [Proposal] Mechanics: a shared **Charge** resource that abilities create, convert and spend; cooldown resets; abilities that change after being used; gates that redirect attacks through space; and payoffs for long chains in one turn.

## 9. Lone operatives, soldiers and civilians

**Lone operatives** are magical girls who belong to no school but sometimes appear to help. They can drop from the in-run gacha. [Proposal] They suit archetypes that fit no school, such as a shrine maiden, a wandering swordswoman, a mysterious masked rival, or a former villain.

**Soldiers** are NPC allies. The player cannot control them directly. They join through events on every route and act on their own turns. [Proposal] Types are rifle squad, shield squad, anti-air team, medic and engineer. Their behaviour must be simple and predictable, and the game shows what each intends to do. Orders such as priority target are given through magical girl abilities. Unlike magical girls, soldiers can die, and the story treats that seriously.

**Civilians** are NPCs in need of protection. They appear in rescue battles and events.

## 10. Enemies

Enemies must be a stark contrast to the magical girls.

### Demons

The terrifying spawn of hell. [Proposal] Designs avoid cute or cool: wrong anatomy, too many joints, silence at the wrong moments. Demons use altitude and space in unnatural ways, such as occupying many cells or moving through walls.

### Witches

- Human women, ranging from around age 30 to 80 and above. **Older witches are generally more powerful.**
- All have unpleasant appearances. Some are superficially normal-looking or attractive, but their pose, facial expression, voice and so on make it clear that they have horrible personalities.
- [Proposal] Witches are the main bosses. Each has a magical speciality, a grudge or vice, and a battlefield she has corrupted to suit her.

### Ghouls

- A wide range of humanoid body types and any gender.
- All appear misshapen, with soulless, detached, apathetic expressions.
- [Proposal] They are the common enemies: mostly grounded, many in number, and unsettling because they do not react to pain or to each other.

### Nemeses

A protagonist's personal nemesis can show up in her runs. [Proposal] Each protagonist has one, usually a witch, whose story develops in the manga and who grows stronger across encounters.

### Enemies in the game so far [Proposal]

The user has not yet approved these designs. See `ENEMY-10` in the task list.

- **Ghouls:** Crawling; Bile; Swollen (slow and heavy); Long-armed (fast, attacks from 2 cells away); Bowing (an office worker whose endless apology weakens people, and who throws business cards); and Humming (its lullaby heals the others).
- **Demons:** Winged; Eyes (flies, and its stare holds people in place); Stilt (3 cells tall, hooks people and drags them closer); and Mouths (floods the ground around it one turn after marking it).
- **The Hell Colossus** ends area 1. It marks almost the whole ground before striking.
- **The Mother of Ghouls** ends area 2. She gives birth to more ghouls for as long as she lives.
- **The Thread Witch** is the target of the mission. She treats everyone as her dolls and corrects their posture. "Everyone in Line" marks one whole altitude and cuts it a turn later, so the girls must change height. She changes form twice as she loses HP: first she calls puppets, then she unravels, faster and angrier, with giant shears that cut a whole column.

## 11. Gacha

There are two separate gachas, with separate tickets.

### In-run gacha

- Uses tickets gathered in that run, for that run only.
- Most drops are 1★ to 3★ items, resources and so on for the run.
- A small proportion are 4★ or 5★ magical girls, who are **recruited for that run** at once.
- It can drop magical girls from the same school, from other schools, and lone operatives.
- The chosen protagonist changes the odds, for example by making her schoolmates more likely.

### Out-of-run gacha

- Uses tickets earned by finishing runs, win or lose.
- Gives **new abilities for existing magical girls**, to change their loadouts on future runs.
- At higher rarities, gives 4★ and 5★ magical girls, who unlock **constellations** for future runs, in the usual style of gacha duplicates.
- [Proposal] The first copy of a unit not yet owned unlocks her as a possible starting unit. Later copies unlock constellations. See Q12.

### Rates and rules [Proposal]

| Result | In-run | Out-of-run |
| --- | --- | --- |
| 5★ magical girl | 1.5% | 1% |
| 4★ magical girl | 8.5% | 6% |
| 3★ | 20% | 23% |
| 2★ | 30% | 30% |
| 1★ | 40% | 40% |

- A typical run gives about 40 pulls, so about 4 recruits on top of the 3 starting girls and any from events.
- In-run: a 4★ or better is guaranteed within 12 pulls. Out-of-run: a 4★ or better within 10, and a 5★ within 70.
- Pulling the same unit again in a run gives her a constellation for that run only.
- Rates and guarantees are always visible in the game.
- Balance target: in simulated runs, about 1 in 20 should produce a near-perfect synergistic team.
- Pull animations follow anime gacha custom: build-up, colour hints of rarity, a transformation cut-in and a voice line for 5★. They can always be skipped.

## 12. Progression between runs

- After every run, won or lost, the player gains resources for improving unlocked magical girls. These improvements apply in every run.
- **Improvements can be turned down or off temporarily** when the player wants a vanilla run. [Proposal] This is a slider from 0 to 100% plus separate switches for stats, abilities and constellations.
- Runs can unlock new protagonists, potential characters, drops and areas.
- [Proposal] Protagonists 4, 5 and 6 are unlocked by goals that introduce them, such as meeting that school's team in a run and then winning a run. No unlock depends on luck alone.

## 13. Memory modes

### Saving a unit

- Only after **winning** a run, the player can save one magical girl from it to the **memory**.
- She is saved with her specific stats, abilities, equipment and so on from that run.
- [Proposal] A saved unit is a complete snapshot, so later changes to upgrades do not alter it. Saves carry a version number so that balance updates can be handled deliberately.

### Playing with saved units

- **Memory arena:** single battles at full team strength.
- **Memory runs:** higher-difficulty roguelike runs.
- **Purpose:** over many runs, the player builds a stock of better and better builds for their "perfect teams". Memory mode lets them play rare, super-optimised combos easily, without dozens of compromise runs between each god-tier run.
- [Proposal] The rule against two forms of the same character in one team applies here too.

## 14. Story and manga

- The main stories are told as **manga**, with chapters unlocked as rewards for runs.
- Each school has core storylines and side stories.
- Dialogue scenes during runs are filler episodes and typically change nothing permanent.
- The story assumes that runs are routine missions to find and defeat an important monster (see section 3).
- [Proposal] Pages read right to left. The reader has page and panel-by-panel views, the latter for phones. Sound effects stay in Japanese lettering, with small translations.
- [Proposal] Chapters unlock through that protagonist's runs, with progress even after a loss, so that no player is stuck.
- [Proposal] Dialogue scenes use the visual novel style: standing portraits with expressions, a text box, a backlog, auto and skip.

## 15. Presentation and technology

### Visual direction

- Anime style throughout. Magical girls are colourful, elegant and expressive. Enemies use a separate visual language: muted colour, distorted shapes, unpleasant detail.
- **In battle, characters are 2D anime sprites in a 3D world.** The grid, terrain and effects are 3D. Portraits, gacha art and manga are 2D anime art too, so a girl looks like herself everywhere.
- [Proposal] Sprites always face the camera and stay upright. Each unit is drawn from two angles, front three-quarter and back three-quarter, and mirrored to give four facings. Designs with an asymmetrical feature, such as a side ponytail, may be mirrored too, as is usual in sprite games.
- [Proposal] Sprites are layered 2D art animated by moving the parts, with extra drawn frames for key poses. This costs less than drawing every frame. The prototype decides whether it looks good enough.
- **Battle pictures use normal anime proportions**, not enlarged heads. The user chose this look, and Koharu's pictures (`assets/characters/s3_hero/form_1/`) are the model for line, shading and proportions.
- **Girls in battle must match each other in height and head size.** The user decided this: a girl with a small head for her height looks tall and far away. Girls are 5 to 6.5 heads tall, and a "tall" character is only slightly taller. [Proposal] The game measures each girl by her hair and chin, not by the whole picture with her weapon, and makes up half of the remaining difference in head size.
- **Art is AI-generated with PixAI, within the user's credit limits.** One picture per run, at most 10 runs for any one picture, and every prompt recorded in `docs/art_prompts/`. [ART_GUIDE.md](ART_GUIDE.md) has the steps.
- **The user can swap any character picture for their own.** Each picture is a PNG with a fixed name in `assets/characters/<character>/<form>/`. A replacement works without code changes, even at a different size. [ART_GUIDE.md](ART_GUIDE.md) has the names and steps. Code must never depend on a picture's pixel size.
- [Proposal] Enemies use sprites as well. Huge bosses may be built from several sprites so that they fill many cells convincingly.
- [Proposal] The interface borrows from polished Japanese gacha games: bright, layered, animated, readable at phone size.

### Audio

- Japanese voice lines only.
- **Agents write the lines, and the user finds the voice acting.** Scripts and recording steps are in [voice/README.md](voice/README.md).
- **Music is on hold** until the user returns to it.
- [Proposal] Every line has a permanent ID, and its recording is `assets/voice/<character>/<line ID>.wav`. The game stays silent when a recording is missing.
- [Proposal] The music is anime-styled: an opening theme, a different battle theme for each school, insert songs for school 4, and uneasy, sparse sound for witches and demons.

### Technology

- Godot, targeting **Windows, Linux and Android**. Every feature must work on all three.
- [Proposal] Godot **4.8** (the stable line as of December 2026). All contributors use the same version.
- [Proposal] Statically typed **GDScript**. Godot's own documentation still calls C# export to Android [experimental](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html).
- [Proposal] The Mobile renderer on all platforms, so the game looks the same everywhere. Fall back to Compatibility if phone testing requires it.
- [Proposal] Tests use GUT 9.7.1. It was chosen over gdUnit4 because it is smaller, runs from one command and needs no plugin at run time.
- [Proposal] The font is M PLUS Rounded 1c, which covers English, kana and kanji.
- [Proposal] Android 7.0 (API 24) or newer, 64-bit ARM phones only. This is the lowest version Godot 4.8's export allows by default.
- [Proposal] Images are ordinary Git files, not Git LFS, so art can be replaced through the GitHub website. Layered art sources, 3D models, sound and video use Git LFS.
- [Proposal] Targets: 60 fps on desktop and at least 30 fps on a mid-range Android phone, landscape orientation.

### Architecture rules [Proposal]

- **Battle rules are separate from their display.** The battle simulation is plain code with no scene nodes. It takes commands and gives out events, which the display animates. This makes it testable without graphics.
- **Content is data.** Characters, units, abilities, enemies, items, events, gacha tables and maps are resource files with stable string IDs. New content should rarely need new code.
- **Runs are repeatable.** All randomness goes through seeded generators, with separate streams for map, battles, gacha and events.
- **Saves have version numbers** and migrate forward. They are written safely, so a crash cannot destroy progress.
- **All player-facing text** goes through translation keys.
- **Every third-party asset** has its source and licence recorded.

## 16. Open questions

Ordered by how much work depends on them. Use the working assumption until the user answers.

| ID | Question | Working assumption |
| --- | --- | --- |
| Q3 | Which three protagonists are available at first? | Protagonists 1, 2 and 3 |
| Q5 | Is on-screen text English in fan-subtitle style? Is a Japanese text option wanted too? | English with honorifics, built so Japanese text can be added |
| Q6 | What are the names of the country, school 6 and its characters? | Use IDs until names are approved |
| Q7 | Where does magic come from, what do witches want, and how are witches, demons and ghouls related? | Leave unexplained in any writing |
| Q8 | Is the game free of real-money purchases and fully offline? | Yes to both |
| Q9 | Does the run end if the protagonist is defeated? | No |
| Q10 | Should there be elements, and which? | The six in section 6 |
| Q11 | Can another form of a defeated character join later in the same battle? | No, only from the next battle |
| Q12 | How are new magical girls unlocked as possible starting units, and can the in-run gacha drop girls not yet unlocked? | First out-of-run copy unlocks her. The in-run gacha can drop units not yet unlocked |
| Q14 | How large should the cast be at release? | 5 per school plus 6 lone operatives, 36 characters, about 50 units |
| Q15 | What are the personalities of the 4 undecided team members in school 6? | None yet. Agents propose, the user approves |

## 17. Glossary

| Term | Meaning |
| --- | --- |
| Run | One playthrough of the roguelike mode, a single mission in the story |
| Character, form, unit | See section 7 |
| Roster | Everyone recruited in the current run |
| Team | The magical girls deployed in a battle |
| Retired | Defeated and unavailable for the rest of the run unless revived |
| Constellation | A permanent bonus for a unit, unlocked by duplicate copies |
| Memory | The collection of units saved from won runs |
| Lone operative | A magical girl who belongs to no school |
| EX technique | A unit's ultimate ability [Proposal] |
| Nemesis | A protagonist's personal enemy |
| Vanilla run | A run with permanent improvements turned down or off |
