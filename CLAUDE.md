# Planchette: notes for working sessions

Read these first:
- `README.md`: what Planchette is.
- `DESIGN.md`: the design, the decisions already made (with the rejected alternatives), what is marked for
  investigation (MoreIotas and Hexal) and the open questions.
- `DEVELOPMENT.md`: this PC, the dependencies, how to build and test, and pointers into Hex Casting's API.

## Status

- Design only: no mod code yet. The design was worked out with the user on 2026-12-18. The test harness (`tests/`,
  server and client) is ready for the code, with sample checks of its own.
- **Parked.** The user wants the Hardcoded modpack finished first: "I want to first get the modpack to a finished
  state before I start adding my own hexes, and especially such an ambitious undertaking". Don't start building
  until the user picks it up again; don't bring it up while pack work remains.
- The GitHub repository (VictorAlbertsson/Planchette) may not exist yet. The user creates repositories on the
  website; there is no GitHub CLI here. Check `git log` and `git status` for what is committed and pushed.

## How the user works

- **The user decides; I propose.** DESIGN.md's Decisions are settled: don't reopen them unless the user does. Its
  open questions are the user's to answer. Give a recommendation, not a survey.
- **Names are the user's.** They chose Planchette, "board" for a screen and "facet" for a part of one. Pattern names
  still to be chosen should follow Hex's style ("...'s Gambit", "...'s Distillation").
- **Discuss before changing; implement only after an explicit go-ahead.** This is the user's rule in the pack's
  TODO.md, and it holds here.
- **Commit only when asked.** In the pack every commit bumps the version (`pack.toml`, message "X.Y.Z: ..."). Whether
  that rule covers this repository isn't settled: ask before the first commit that changes code. Commits are signed
  (the user's global Git config); never bypass signing or hooks.
- **Pushing:** over SSH through Windows' own client. This repository's config has
  `core.sshCommand = C:/Windows/System32/OpenSSH/ssh.exe` (set it again in a fresh clone): Git Bash's ssh can't
  reach the key in Windows' agent. Fetches use HTTPS. The pack records this repository as a submodule: after a push
  here, the pack needs `git add planchette-mod` and a commit of its own.
- **Testing:** changes are tested in the pack's harness (DEVELOPMENT.md), and results are reported as they are,
  failures included, with the output.
- **Writing:** Markdown lines at most 120 characters (table rows excepted). Plain, concrete English. Absolute dates
  (YYYY-MM-DD).
- **Privacy:** never put the user's name, email or other personal details into requests to outside services; use a
  generic User-Agent.
- **Mood:** Hardcoded is "an atmospheric/mysterious survival-adventure modpack, inspired by RLCraft but with a unique
  theme and character". Features and names are judged by whether they fit that, which is why the mod is Planchette
  and not "Hex Widgets". Player-facing hints (the pack's Cryptic Journal) show rather than tell: direct advice only
  where a player couldn't work it out.

## Where things are

- This repository is the submodule `planchette-mod/` of the Hardcoded modpack, whose root is `..`. The pack:
  - packwiz; Minecraft 1.21.1, NeoForge 21.1.268.
  - `../README.md` records the pack's quirks and lists every bundled jar.
  - `../TODO.md` is the user's task list, with their rules at the top.
- `../hardcoded-mod/` is the pack's own Java mod (also a submodule). It is the model for this repository's build,
  and it holds the Mote Nexus terminal that Planchette is meant to replace.
- `../mods/` holds the jars to compile against. `../tests/` is the test harness.

## Why Planchette exists

The pack's long-term magic is Hex Casting. Its Hexal add-on stores items as motes in a Mote Nexus, with no way to
browse them. The pack's own mod gained a ready-made terminal for that (hardcoded-mod 1.1.0): a chest-sized window
with a search bar and a crafting grid, listing records the way Hexal names them ("Cobblestone x320"). The user then
said they weren't sold on a ready-made solution, and proposed spells that build interfaces instead. That became
Planchette.

Pack rules that a Mote Nexus board should keep:
- Records are never merged by the interface. Every insert makes a new record, as Mediafy Item does; merging is
  Stacking Distillation's job, which gives players a reason to compress their storage (the user's rule, 2026-12-17).
- The built-in terminal stays in the pack as a stopgap until Planchette exists. Its recipe book support was dropped.

When Planchette reaches the pack, it also needs Hex Notebook pages, and a hint in the pack's Cryptic Journal (a
Patchouli book in `../patchouli_books/hardcoded_guidebook/`, which has a Hexes chapter).
