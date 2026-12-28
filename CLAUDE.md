# CLAUDE.md: Grand Theft Friendo

A city game in Godot 4.8, put together from what the other games already make: buildings from city-gen, MakeHuman people, cars from the toolkit's car-gen. Do not write a new generator for something one of those already does.

- Mainline is `main`.
- The toolkit is the submodule `lib/edub-toolkit`; its [CLAUDE.md](lib/edub-toolkit/CLAUDE.md) applies here too. Toolkit changes are committed and pushed there first, then the pin moves.
- city-gen is the submodule `lib/city-gen`, under the same rule. Its class docs say what is safe on a worker thread.
- Models are not in git. A new one is a section in `built_models.cfg`, built by the editor ([manual](lib/edub-toolkit/docs/tools/blender/built-models.md)). The exception is `assets/models/people/`: finished MakeHuman people, built by hand from `config/characters/` (README, "Characters").
- This repository is public and the toolkit is private: link to toolkit code, never copy it in.
- Releases: `.github/workflows/release.yml`, started by hand (README, "Make a release"). Anything brought in from someone else goes in `CREDITS.md` in the same commit.
- An agent checks that things run; how they look and feel is the human's call.
