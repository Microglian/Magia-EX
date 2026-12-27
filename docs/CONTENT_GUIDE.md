# Content guide

How to add content without writing code. Every entry is a file in `data/`. Its `id` must match its file name, and all text that players see is in `data/text/text.csv`.

After any change, run `tools/run_tests.sh content`. The checker says what is missing or misspelt. Run the whole of `tools/run_tests.sh` before finishing.

The easiest way to make a new entry is to copy a file of the same kind, change its `id`, and edit it in Godot's Inspector or in a text editor. Follow the writing rules in [Concept 2](CONCEPT.md#2-audience-tone-and-cultural-rules).

## Scenes and events

Events are plain text files in `data/events/`. The file name is the event's ID.

```
title: A Shop Selling Sweets for Ten Yen
kind: event
areas: 1, 2
needs: s3_brains
leads: s3_hero
weight: 10
---
An old sweet shop stands at the corner.
Shop Grandmother | Oh, it's you, dear. The usual?
s3_brains | This is the seventh ghost story of the shopping street!
@s3_hero | Only said if she leads the run.
? Buy enough for the whole team
cost 20
= heal all 30
Everyone eats in silence. It is a serious silence.
? Leave
= tickets 1
She waves until they turn the corner.
```

**Above the line `---`.** Only `title` is needed.

| Word | Meaning |
| --- | --- |
| `kind` | `event` (the default), `camp` for talks at a camp, or `join` where soldiers offer to help |
| `areas` | The areas it can appear in, from 1 to 3. Without it, all of them |
| `needs` | Characters who must be able to fight |
| `leads` | Protagonists whose runs it belongs to |
| `weight` | How often it appears. 10 is normal |

**Below it.**

- `speaker | words` is something said. A speaker written like `s3_hero` is a character. Her line is left out if she isn't in the run, so the scene must also make sense without it, unless she is in `needs`. Any other speaker is shown as written.
- A line without `|` is narration.
- `?` starts a choice. Everything after it belongs to that choice.
- `cost 20` is its price, and `needs s3_brains` hides it unless she can fight. Every event needs one choice with neither.
- `=` is a result. The lines after it are read out once it is chosen.

**Results**

| Result | Example |
| --- | --- |
| Tickets or money, gained or lost | `tickets 2`, `money -30` |
| HP, in percent of the maximum | `heal all 25`, `hurt lead 15`, `revive target 50` |
| A stat, until the end of the run | `boost target attack 8` |
| An ability, until the end of the run | `learn target common_heal` |
| A constellation | `constellation lead` |
| A certain item, or any of a rarity | `item onigiri`, `random_item 2` |
| A magical girl of a rarity | `girl 4` |
| Soldiers | `soldier soldier_medic`, `train_soldiers 1` |
| A battle afterwards | `fight battle`, `fight elite`, `fight rescue` |

Who: `all`, `lead`, `weakest`, `target` (the player chooses) or a character ID. Most stats are raised in percent. `move`, `max_mana`, `mana_regen`, `take_off_cost`, `start_ex` and `start_shield` are raised by the number itself.

The game writes the description of each result by itself, and shows it before the player chooses.

## Items

Files are in `data/items/`. Give a rarity from 1 to 3 and a weight. A weight of 0 means that it only comes from events.

- **Equipment** has `is_equipment` on. `stat_percent` and `stat_add` change stats, and `passive_ids` adds effects from `data/passives/`.
- **Items used once** have `is_equipment` off and list results in `use`, written as in events.

## Abilities and passives

Files are in `data/abilities/` and `data/passives/`. An ability has an aim, a range, a shape, a cost and a list of effects, which happen in order. A passive has a trigger instead. The descriptions on the screen are written from this data, so they are always right. The words for each kind of effect are in `ui/ability_text.gd`.

An EX technique also needs its Japanese name for the cut-in, under the text key `ABILITY_…_EX_KANJI`.

## Magical girls

1. Write her character sheet in `docs/characters/` and get the user's approval.
2. Make her abilities: one free attack, three that cost mana, and an EX technique. Give her a passive that suits her personality.
3. Add `data/units/<character>_<form>.tres`, such as `s3_hero_form_1.tres`. `school` is what puts her in the gacha and in her schoolmates' starting teams.
4. Put her pictures in `assets/characters/`, as explained in the [art guide](ART_GUIDE.md). Until then the game draws a simple figure. Its colours are in `game/art/placeholder_art.gd`.

## Enemies and battles

- An enemy is a file in `data/units/` with an `ai_id`. The ways of behaving are in `data/ai/`. Its placeholder figure is in `game/art/placeholder_others.gd`.
- A boss changes form by naming another unit in `next_phase_id`, at a percentage of HP in `next_phase_at`.
- `data/encounters/` lists the groups of enemies that runs can meet, with their areas. Enemies get stronger with each area and step by themselves, through the numbers in `data/run/rules.tres`.
- `data/map_pieces/` holds the 4 × 4 pieces that battlefields are made of. Each letter is a cell: `0` is open ground, `1` to `4` a building of that height, `c` and `C` a crate that can be broken, 1 or 2 high, `p` a platform 2 cells up, and `h` a cell that hurts. Pieces are turned at random.
- Bosses fight on maps made by hand, in `data/maps/`.

## Balance

`data/run/rules.tres` holds the numbers of a run, `data/gacha/in_run.tres` the rates, and `data/protagonists/` how each protagonist's run differs. After changing any of them, let the computer play some runs:

```
godot --headless --path . -s tools/measure_runs.gd -- s3_hero 20
```

It plays simply and makes no plans, so a person should win more often.
