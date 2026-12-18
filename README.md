# Planchette

A data-driven GUI framework for Hex Casting's stack-based visual programming language.

A board (a screen) is described entirely by data: facets, values that patterns build on Hex's stack, such as a list
that shows what a hex gives it and a search bar that filters it, carrying messages that say what happened when the
player points at an entry. Planchette draws the board from that data and turns what the player does into casts.

Its core is the Elm Architecture: a board is a state, a view that describes it, and an update that handles its
events. Only one pattern acts, Open Board; the rest describe layout and events. The logic is the player's own Hex;
the framework only does input and output. A board is a hex: cast it from a staff, or store it in a trinket and use
that. Boards are small tools a player builds for themselves, not large applications.

Status: design only, with a test harness ready in `tests/`; parked until the Hardcoded modpack is finished. See
[DESIGN.md](DESIGN.md) for the design and [DEVELOPMENT.md](DEVELOPMENT.md) for building and testing;
[CLAUDE.md](CLAUDE.md) has notes for working sessions.

It is developed for the Hardcoded modpack (NeoForge, Minecraft 1.21.1), where this repository is the submodule
`planchette-mod/`. Its first use there is a storage board for Hexal's Mote Nexus that players build themselves.
