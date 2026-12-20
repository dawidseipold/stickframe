# CLAUDE.md

Instructions for Claude sessions working in this repository.

## Before anything
- Read [README.md](README.md), then [docs/DECISIONS.md](docs/DECISIONS.md). Newer decisions from Dawid win over older docs and over the legacy prototype. If something in the docs contradicts what Dawid tells you now, follow Dawid and update the docs in the same PR.
- **Ask, don't assume.** Dawid wants every ambiguity asked before work starts (2026-12-15). Do not add features, camera shots, render paths or style changes he did not ask for; propose them and wait.
- **Never change the visual style** ([docs/STYLE.md](docs/STYLE.md)). New modules are welcome; a different look is not.

## Before animating anything (human or AI)
1. Read [docs/animation/PRINCIPLES.md](docs/animation/PRINCIPLES.md) and look at every image in `docs/animation/img/`.
2. Read [docs/animation/MOTION_RULES.md](docs/animation/MOTION_RULES.md) and the matching pattern in [docs/animation/patterns/](docs/animation/patterns/README.md). For a topic you haven't animated before, read the matching section of [docs/animation/RESOURCES.md](docs/animation/RESOURCES.md) and [docs/animation/12_PRINCIPLES.md](docs/animation/12_PRINCIPLES.md).
3. Write a short storyboard first (one line per shot or phase: what the viewer learns, where the weight is, what drives the motion). Show it to Dawid for anything bigger than a single move.
4. Check the result without effects and camera first, then with them.
5. The full stage-by-stage process, with Dawid's approval gates, is [docs/animation/WORKFLOW.md](docs/animation/WORKFLOW.md).

## Skills
Claude Code skills in [.claude/skills/](.claude/skills/) turn the docs above into step-by-step procedures. They point to the docs instead of copying them, so the docs stay the source of truth.
- [animate-move](.claude/skills/animate-move/SKILL.md): animate one move; writes the storyboard first and stops for Dawid's OK.
- [review-animation](.claude/skills/review-animation/SKILL.md): silhouette-first review, problems listed with frame numbers.
- [plan-cinematic](.claude/skills/plan-cinematic/SKILL.md): script, storyboard and shot list; never adds shots Dawid didn't ask for.
- [make-doc-image](.claude/skills/make-doc-image/SKILL.md): doc illustrations from real frames of red with measured overlays.

## Effects
- Visual effects are made by ChatGPT (Dawid 2026-12-20). Claude does not design effect looks: it keeps [docs/fx/](docs/fx/README.md) and the effect issues complete (every requirement Dawid states) and gives Dawid short prompts per issue.

## Workflow
- Code, comments, commits and docs in English. Talk to Dawid in Polish if he writes in Polish.
- Work on GitHub issues. Before starting one, check it is not assigned to someone else, assign `dawidseipold` and add `status:in-progress`.
- Branches off `main`: `feature/<issue>-<name>`, `fix/<issue>-<name>`, `docs/<name>`. Merge through pull requests, only after Dawid says it's OK.
- When a branch is ready, give Dawid the exact commands to test it locally (`git fetch origin`, `git checkout <branch>`, `git pull`) and what to look at.
- **Commits and PRs must not show Claude as author.** Set `git config user.name` / `user.email` to the owner (`dawidseipold <67937816+dawidseipold@users.noreply.github.com>`), and don't add `Co-Authored-By: Claude`, `Claude-Session` or "Generated with Claude Code" lines.

## Code rules (once code exists)
- Godot **4.8**, **GDScript**, static typing everywhere. `snake_case` files, `PascalCase` classes.
- The plugin lives in `addons/stickframe/`. Editor-only code must never be required by the runtime part (`addons/stickframe/runtime/`), so a game can export without the editor.
- No magic numbers: tunables live in resources or settings that the UI can edit.
- Everything time-based is deterministic (fixed step, seeded randomness) so a bake can be reproduced exactly.
