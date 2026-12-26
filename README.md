# Magia EX

A single-player roguelite gacha tactics RPG about magical girls who fly around a three-dimensional grid, fighting witches, demons and their monsters. Made in Godot for Windows, Linux and Android.

The project is at the prototype stage.

- [Concept document](docs/CONCEPT.md): the shared vision
- [Task list](TASKS.md): what needs doing, in order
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
