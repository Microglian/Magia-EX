# Voice scripts

All voices are in Japanese. Agents write the lines here, and **the user finds the voice actors**. Lines for characters the user has not approved yet are drafts.

| File | Contents |
| --- | --- |
| `scripts/<character>.csv` | One character's lines: ID, Japanese, readings, English meaning, delivery |
| `slots.csv` | When each kind of line plays. Every character fills every slot |

The character's sheet in [`docs/characters/`](../characters/README.md) describes her voice, personality and way of speaking.

## Giving lines to a voice actor

This checks the scripts and builds a workbook with one page per character, including the situation and file name of each line:

```
python3 tools/voice/voice_scripts.py --xlsx voice_scripts.xlsx
```

Add `--only s1` for one school, or `--only s1_lead` for one character. Do not edit the workbook and expect the game to change. The CSV files are the originals.

## Adding recordings [Proposal]

1. Record each line as its own mono WAV file, 48 kHz, with no music, echo or effects.
2. Name it exactly as the script says, in lowercase, such as `s3_hero_form_1_battle_start_01.wav`.
3. Put it in the character's folder: `assets/voice/s3_hero/`.

`python3 tools/voice/voice_scripts.py --recordings` lists what has not been recorded. The game stays silent for a missing recording. Playing them is not built yet: see AUDIO-01 in [`TASKS.md`](../../TASKS.md).

## Rules for writing lines

- A line ID is `<character>_<form>_<slot>_<number>`. **Never change an ID** after the user has the scripts, because recordings are named after it.
- When a line's words change after it was recorded, tell the user that it needs a new recording.
- Follow section 2 of the [concept document](../CONCEPT.md). The Japanese is the original, not a translation from English. The English shows the meaning in fan-subtitle style and uses no English idioms.
- Write to the character's pronoun, sentence endings and names for others. See the table in [`docs/characters/README.md`](../characters/README.md).
- An ally losing one form is a concern. An ally with **no forms left** is at real risk of death, and the lines must show it.
- `reading` is for names, unusual words and words with several readings, written `word＝reading` and separated by `、`.
- `【停止】` in Tokitō Maki's lines is not spoken. She freezes there: the actor stops dead, leaves about a second of silence, and goes on as if nothing had happened.
- For another version of a line, add a slot with the next number to `slots.csv`.
