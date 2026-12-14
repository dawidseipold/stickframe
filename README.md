# Stickframe

**Stickframe** is an animation, move and combo editor for stickman fighting games. You pose a simple stick rig on keyframes, time it like hand-drawn animation, attach the gameplay data of a move (hitboxes, frame data, skill rules) to the same timeline, and export it all for the game engine.

It is a standalone tool with its own repository. Games use it as a dependency; they don't contain it. The first game using it is *The Destroyers* (Godot 4.8).

> Status: **early planning**. A browser prototype is being built; these docs describe the intent, not a finished design. Details will be decided in a design session once the prototype is shared.

## Documentation
- [Overview](docs/OVERVIEW.md): what Stickframe is, who it's for, the main parts.
- [Features](docs/FEATURES.md): planned features per area, at a high level.
- [Architecture](docs/ARCHITECTURE.md): the planned building blocks and how a game consumes the output.
- [Roadmap](docs/ROADMAP.md): rough stages.
- [Open questions](docs/OPEN_QUESTIONS.md): what still has to be decided.

## Repository rules
- Code, comments, commits and docs in English.
- Work on branches off `main` and merge through pull requests.
- Commit messages follow Conventional Commits (`feat:`, `fix:`, `docs:` ...).
