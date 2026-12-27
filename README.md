# Magia EX

A single-player roguelite gacha tactics RPG about magical girls who fly around a three-dimensional grid, fighting witches, demons and their monsters. Made in Godot for Windows, Linux and Android.

A whole run can be played, from choosing a protagonist to the last boss, and a short tutorial run explains how. Many pictures are still simple stand-ins, and progress between runs is not made yet.

- [Concept document](docs/CONCEPT.md): the shared vision
- [Task list](TASKS.md): what needs doing, in order
- [Content guide](docs/CONTENT_GUIDE.md): how to add events, items, girls and enemies
- [Art guide](docs/ART_GUIDE.md): how to add pictures
- [Rules for agents](CLAUDE.md)

## Open and run the game

1. Install [Godot 4.8](https://godotengine.org/download/archive/4.8-stable/), the standard version (not .NET). Everyone uses the same version.
2. In Godot's project list choose **Import**, then pick `project.godot` in this folder.
3. Press **F5** to run the game.

From a terminal, `godot --path .` runs the game and `godot --path . --editor` opens the editor.

## Run the tests

```
tools/run_tests.sh
```

This runs all tests without graphics and fails if any test fails. If your Godot program has another name, put it in front: `GODOT=/path/to/godot tools/run_tests.sh`. To run some of the files, add part of their name, such as `tools/run_tests.sh timeline`. On Windows, use Git Bash.

## Make builds

In the editor, get the export templates once with **Editor > Manage Export Templates**. Then use **Project > Export**, or a terminal:

```
mkdir -p build/windows build/linux build/android
godot --headless --export-release Windows build/windows/MagiaEX.exe
godot --headless --export-release Linux build/linux/MagiaEX.x86_64
godot --headless --export-debug Android build/android/MagiaEX.apk
```

Android also needs the Android SDK and a debug key, set up as in [Godot's guide](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html). Never put a signing key or its password in this repository.

Every change to `main` also makes all three builds on GitHub. To download them, open the newest finished run on the [Builds page](https://github.com/Microglian/Magia-EX/actions/workflows/builds.yml) and look under **Artifacts**.

Tested so far: the Linux build has been run with graphics. The Windows build starts without graphics but has not been seen on a real computer. The Android build is signed correctly but has not been started.

## Folders

| Folder | Contents |
| --- | --- |
| `core/` | Game rules as plain code, with no scene nodes |
| `game/` | Scenes, and the code that displays the rules |
| `ui/` | Shared interface parts |
| `data/` | Content such as units, abilities, maps and text |
| `assets/` | Art, fonts and sound |
| `tests/` | Automated tests, written with [GUT](https://github.com/bitwes/Gut) |
| `tools/` | Scripts for development |
