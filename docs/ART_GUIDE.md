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
| `icon.png` | Small square face picture | Optional |
| `cutin.png` | Wide picture for her EX technique | Optional |

**Enemies** use the same file names, but have no form folders: `assets/enemies/ghoul_crawler/battle_front.png`.

Not every picture has to exist. A missing pose uses the normal front or back picture, a missing back uses the front, and a missing front shows a simple placeholder.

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
- **Any size.** About 1024 x 1536 is a good size for battle pictures. Below 512 pixels tall looks blurry, and above 4096 on either side is too large for some phones.
- **Same canvas for poses.** Give extra battle poses the same canvas size and the same drawing scale as the normal picture, so that she stays the same size when she attacks.
- **No text, border or shadow.** The game draws those.

All pictures follow section 2 of the [concept document](CONCEPT.md): the cast are school students, so art is never sexual and shows no nudity.

## Checking the pictures

This finds wrong names, missing transparency and files that are not really PNGs:

```
godot --headless --script res://tools/art/check_art.gd
```

Agents run it after adding or changing any of these pictures. The automated tests check them too. Errors must be fixed. Warnings are judgement calls.
