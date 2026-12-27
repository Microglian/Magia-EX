# Art guide: swapping character and enemy pictures

Every character and enemy picture is an ordinary PNG file with a fixed name in a fixed place. To use a different picture, put your file there with the same name. No code changes are needed, and the new picture does not have to be the same size as the old one.

## Where the pictures are

```
assets/characters/
  s3_hero/              one folder for each character
    civilian/           her school uniform
      portrait.png
    form_1/             her first magical girl form
      battle_front.png
      battle_back.png
      portrait.png
    form_2/             her second form, if she has one
```

Character folders use the IDs from the concept document in lowercase, with `_` instead of `-`. `S3-HERO` becomes `s3_hero`. They do not change when a character gets a name.

| File name | What it is | Transparent background |
| --- | --- | --- |
| `battle_front.png` | Whole body in battle, seen from the front at an angle | Needed |
| `battle_back.png` | The same, seen from the back at an angle | Needed |
| `battle_front_attack.png`, `battle_back_hit.png` and so on | Extra battle poses. Add the pose to the end of the name | Needed |
| `portrait.png` | Standing picture for conversations and menus | Needed |
| `portrait_smile.png` and so on | The same with another expression | Needed |
| `gacha.png` | Large illustration for the gacha | Optional |
| `icon.png` | Square face picture for the turn order and the map pins. Keep the face in the middle, because pins cut off the corners | Optional |
| `cutin.png` | Wide picture for her EX technique | Optional |

**Enemies** use the same file names, but have no form folders: `assets/enemies/ghoul_crawler/battle_front.png`.

Not every picture has to exist. A missing pose uses the normal front or back picture, a missing back uses the front, a missing icon is cut from the front, and a missing front shows a simple placeholder.

## Swapping a picture

**On your computer**

1. Find the picture in `assets/characters/`.
2. Save your version over it, keeping exactly the same name in lowercase.
3. Open the project in Godot. It notices the new file by itself.
4. Press the play button to see it in the game.

**On the GitHub website**

1. Open the [character pictures](https://github.com/Microglian/Magia-EX/tree/main/assets/characters) and click through to the form's folder.
2. Choose **Add file**, then **Upload files**, and drop in your picture with the same name.
3. Press **Commit changes**. Everyone working on the game gets it with their next update.

A copy of the game that was already exported keeps its old pictures until it is exported again.

## Making a picture that works well

- **PNG with a transparent background.** Renaming a JPG or WebP file to `.png` does not work. Export it as PNG from your image program.
- **Facing left in battle.** Draw both battle views with her facing the left side of the picture. The game mirrors them when she faces right.
- **Whole body, feet lowest.** The game measures the visible part of the picture, makes it the right height, and stands its lowest point on the ground. Empty space around her does not matter, and neither do nearly invisible specks left by a background remover, but a long ribbon hanging below her feet makes her float.
- **Matching proportions.** Draw girls 5 to 6.5 heads tall, from the top of the hair to the chin. A girl with a smaller head looks further away than the others. A long weapon does not matter once her head is measured (see below).
- **Any size.** About 1024 x 1536 is a good size for battle pictures. Below 512 pixels tall looks blurry, and above 4096 on either side is too large for some phones.
- **Same canvas for poses.** Give extra battle poses the same canvas size and the same drawing scale as the normal picture, so that she stays the same size when she attacks.
- **No text, border or shadow.** The game draws those.

All pictures follow section 2 of the [concept document](CONCEPT.md): the cast are school students, so art is never sexual and shows no nudity.

## Measuring her head

The game sizes each girl by her body and head. It reads them from `data/art/picture_sizes.tres`, which has one line for each battle picture:

```
"s3_hero/form_1/battle_front": Vector4i(635, 1241, 138, 337),
```

The numbers are the file's width, its height, the row of the top of her hair and the row of her chin, in pixels from the top edge. Leave out ornaments, a stray hair or a ponytail that stands up. In a back picture the chin is 0, because it can't be seen.

This step is optional when you swap a picture. If the new file has a different size from the line, the game ignores the line and makes the whole picture, with any weapon, the normal height. If she then looks too small, measure her or ask an agent to. If the new file has exactly the same size but her head is in another place, change the line.

## Making pictures with PixAI

The user has chosen [PixAI](https://pixai.art) to make the art. **Credits are limited, so these are the user's rules for every agent:**

- Make **one picture per run**, never a set of four.
- Make **at most 10 runs for any one picture**. If the tenth is not good enough, choose the best of the ten.
- **Record every prompt**, so that the user can make new versions themselves.

`tools/art/pixai.py` follows these rules by itself. Always use it, and do not get around its limits.

**For the user:** the prompts and settings of every run are in `docs/art_prompts/`, one readable `.md` file for each character. Copy a prompt into PixAI, change what you like, and swap the result in as described above. PixAI pictures have a background, so remove it before using one as a battle picture or portrait.

**For agents**

1. Read the character's sheet in `docs/characters/` and use only approved designs.
2. Install the tools once: `pip install pillow "rembg[cpu]"`.
3. Write the prompt in a text file. Start from run 2 of `form_1/battle_front` in `docs/art_prompts/s3_hero.md`, whose style and proportions the user chose for everyone. Ask for a plain, flat background and the whole body, with modest clothes. Ask for "about five and a half heads tall", and never for a tall or slender girl, which gives eight heads. Do not try to enlarge the head of a reference picture, which overshoots.
4. Make one picture and look at it before making another:

   ```
   python3 tools/art/pixai.py generate s3_hero form_1/battle_front --prompt-file front.txt
   ```

5. Write down what was good or wrong: `python3 tools/art/pixai.py note s3_hero form_1/battle_front --run 1 "..."`.
6. For other pictures of the same girl, add a finished one as a reference, so that she looks the same: `--reference form_1/battle_front:1`. A reference cannot be combined with `--negative`.
7. Put the best one in the game: `python3 tools/art/pixai.py choose s3_hero form_1/battle_front --run 1`. This removes the background. It refuses to replace a picture that the user swapped in.
8. Cut her icon from the front picture, which costs no credits: `python3 tools/art/pixai.py icon s3_hero form_1 --box 222,75,330`. The numbers are the left edge, top edge and size of a square around her face.
9. Measure her head as described above.
10. Open the project in Godot once, then commit the pictures and their `.import` files together with `docs/art_prompts/`.

At 768 x 1280 with Tsubaki 3.5 in pro mode, a run costs 4,000 credits, or 4,900 with one reference picture. PixAI deletes pictures after a while, so download them right away. If a download fails, use `fetch`, which costs nothing. The PixAI key is never written in the repository or in a chat.

## Checking the pictures

This finds wrong names, missing transparency, files that are not really PNGs, and girls whose heads are not measured or don't match the others:

```
godot --headless --script res://tools/art/check_art.gd
```

Agents run it after adding or changing any of these pictures. The automated tests check them too. Errors must be fixed. Warnings are judgement calls.
