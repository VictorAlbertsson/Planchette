# Hex Widgets: design

Status: design only, no code yet (started 2026-12-18). "Hex Widgets" is a working name.

## The idea

A Hex Casting addon whose spells build graphical interfaces. A player casts patterns that put widgets on an
interface (a list of items, a search bar) and binds hexes to what happens there. The interface shows what the hexes
give it, and runs them when it is used. The addon only does input and output; the logic is the player's own Hex.

Its first use is in the Hardcoded modpack: a storage interface for Hexal's Mote Nexus that the player builds,
instead of the ready-made terminal the pack's own mod has had since its 1.1.0.

## Goals

- Interfaces are built in play, with spells. Nothing is crafted ready-made.
- Logic stays in Hex: widgets show iotas and raise events, and hexes decide what happens.
- General: nothing in the addon is about the Mote Nexus. Hexal support is only drawing its motes well.
- Behaves like the rest of Hex: costs media, respects ambit, can mishap, and is documented in the Hex Notebook.

Not goals, for now:
- Free-form layouts or a full UI toolkit. A few widget kinds in a fixed arrangement.
- Displays in the world (HUD overlays, floating text).
- Replacing Hex's own casting grid.

## Concepts

- **Interface**: a saved set of widgets, with their hexes and state, kept on a block (see below). Using the block
  opens its screen.
- **Widget**: one part of the screen. First kinds: a list view and a search field. Later, maybe: label, button,
  slot to put items in, number field.
- **View**: the iotas a list view shows. Hexes set it.
- **Event**: something the player does in the screen: opening it, clicking an entry, submitting the search text.
- **Handler**: a hex (a list of iotas, as a focus or spellbook page holds one) stored with a widget, run on an event.

## Where an interface lives

Casting a whole interface each time it is needed would be tedious, so it is written onto something once.

- **A block** (proposed first): stays in the base, can hold its own media like a spell circle's impetus, has a
  natural ambit around it. Suits a storage interface.
- **An item**: portable, takes media and ambit from whoever holds it. Possible later.

Building one is a spell per widget, aimed at the block, plus a spell that clears it. That is easier to learn and
document than one spell taking a description of the whole screen.

## Spells (first set, proposed)

Names are placeholders and the patterns are still to be drawn. "Pos" is the interface block's position.

1. **Add List View** (pos, open hex, click hex): adds a list view. The open hex runs when the screen opens and is
   expected to fill the view. The click hex runs when an entry is clicked, with that entry's iota and the kind of
   click (a number: left, right, shift-left) on its stack.
2. **Add Search Field** (pos): adds a search field above the list view. It filters what the list shows by display
   name, in the screen itself, without casting anything.
3. **Set View** (pos, list): sets what the list view shows. Meant for handlers.
4. **Read Search Text** (pos -> text): the current search text, as a MoreIotas string. Costs nothing.
5. **Clear Interface** (pos): removes all widgets.

## Running handlers

- Each event is a cast in a casting environment of the addon's own, as Hexal's wisps and spell circles have theirs.
- The caster is the player using the screen, so that player's permissions and Hexal mote storage apply.
- Ambit is around the block.
- A handler that mishaps or runs out of media stops, and the screen shows a short status line; nothing else happens.
- Events are rate-limited per interface. Long hexes are stopped by Hex's usual evaluation limit.
- Filtering by search text happens in the screen, not in a hex: filtering thousands of records in Hex on every
  keystroke would be slow and could hit that limit.

## The screen

- The server owns the state: it sends the widgets and the view to the client, which draws them; clicks and text
  go back to the server.
- Iotas are drawn as:
  - items and item types: their icon, with a count;
  - Hexal motes: their item and record count ("Cobblestone x320", as Hexal names them);
  - anything else: Hex's own text for the iota.
- The layout is a chest-sized grid (27 entries) that scrolls, with the search field on top.

## Example: a Mote Nexus interface

- Open hex: list the motes the player's Nexus holds (Hexal's patterns), then Set View.
- Click hex: take items out of the clicked mote into the player's inventory (Hexal's patterns), then Set View again.
- The search field filters by name without any hex.
- Putting items in: cast Hexal's Mediafy Item, or a slot widget later.
- Crafting: a crafting table next to it. The built-in terminal's crafting grid has no equivalent at first.

## Dependencies

- Hex Casting 0.12.0 (NeoForge, Minecraft 1.21.1). Only pre-release builds exist; pin one and expect API changes.
- MoreIotas, for text. Required for Read Search Text, or made optional with that spell.
- Hexal: optional, for drawing motes.
- NeoForge 1.21.1 first, for the pack. Most Hex addons are on Fabric 1.20.1: worth a port only for a wide release.

## Documentation and tests

- Hex Notebook pages for every pattern, as Hex addons ship them.
- Tests in the Hardcoded pack's harness: server selftests for the spells and events, a client scene for the screen.

## Build and repository

- Same setup as the pack's own mod (`hardcoded-mod/`): ModDevGradle, a `build.ps1` that copies the jar into the
  pack's `mods/`, compiled against the pack's Hex Casting and Hexal jars.
- This repository is a submodule of the pack at `hex-widgets-mod/`. On GitHub: VictorAlbertsson/Hex-Widgets.

## Open questions

1. Block, item, or both?
2. Who pays for events: the block's own media, the player's, or nobody for cheap ones (opening, reading the text)?
3. Who may use a block's interface in multiplayer? Handlers run as the player using it, so another player would see
   their own Nexus, not the owner's. Is that right, or should a block run as its owner?
4. One spell per widget (proposed), or one spell taking a description list?
5. MoreIotas required or optional?
6. Name and license. Hex Casting is MIT; the pack's own mod is All Rights Reserved.
7. Does the pack keep its built-in Nexus terminal until this exists?

## Milestones

1. This design agreed.
2. Skeleton: the block, a list view filled by a test command, the screen and its syncing.
3. The first spells, the casting environment and costs.
4. The search field.
5. Notebook pages, tests, and the Nexus interface in the pack (with a hint in the Cryptic Journal).
6. Release in the pack; a public release later, if wanted.
