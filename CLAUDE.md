# Working on Magia EX

1. Before starting, read `docs/CONCEPT.md` (the shared vision) and `TASKS.md` (the work to do).
2. Check `TASKS.md` regularly while working. Delete completed tasks, and add new ones so that an agent with no other context can understand them.
3. Keep `docs/CONCEPT.md` detailed and current. Text marked [Proposal] is not yet the user's decision.
4. When you aren't sure what design the user wants, ask the user.
5. The game is made in Godot and must work on Windows, Linux and Android.
6. The audience is hardcore subbed-anime fans. Use Japanese anime tropes. Nothing may feel localised to western sensibilities: no English expressions, jokes, memes or references. Voice lines are in Japanese.
7. The cast are school students. Romance and fanservice stay comedic and non-sexual, in text and in art.
8. Run `tools/run_tests.sh` before finishing any change to code or data. Rules in `core/` never use scene nodes. Declare every type in GDScript.
