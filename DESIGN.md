# Planchette: design

Status: design only, no code yet (started 2026-12-18), and parked until the Hardcoded modpack is finished.

## The idea

Planchette is a data-driven GUI framework for Hex Casting's stack-based visual programming language.

A board, a screen the player opens and works with, is described entirely by data: facets, values that patterns
build on Hex's stack. Planchette draws the board from that data and turns what the player does on it into casts.
A board is not a thing in the world: it is a hex. Like any hex, it can be cast from a staff or stored in a trinket,
cypher or artifact, so opening a board is using that item. The framework only does input and output: what a board
shows and does is the player's own Hex.

Its core is the Elm Architecture: a board is a state, a view that describes the board from the state, and an update
that turns the board's events into a new state. Every pattern but one only describes; Open Board is the only
pattern that acts.

Boards are small tools a player builds for themselves, like a storage board, not large applications. The design
keeps the concepts few, and does not trade that for scale.

The name is the pointer on a spirit board: the player points at what they want, and something unseen answers. Here
the board is the screen, and pointing at an entry runs a hex that acts somewhere out of sight.

Its first use is in the Hardcoded modpack: a storage board for Hexal's Mote Nexus that the player builds, instead of
the ready-made terminal the pack's own mod has had since its 1.1.0.

## Goals

- Boards are hexes, built in play from building blocks. Nothing is crafted ready-made, and nothing is placed.
- A framework, not a feature: boards are data, and any hex can build one.
- Declarative: describing a board costs nothing and changes nothing; only Open Board acts.
- Small: few concepts, for small boards.
- Logic stays in Hex: facets show iotas and raise events, and hexes decide what happens.
- General: nothing in the framework is about the Mote Nexus. Hexal support, if any, is only drawing its motes well
  (under investigation).
- Behaves like the rest of Hex: costs media, respects ambit, can mishap, and is documented in the Hex Notebook.
- No reach of its own: a board works where its caster is. Reaching a far-away base (its media, its storage) is built
  into the hex with Hexal's wisps, like any other remote work.

Not goals, for now:
- Pixel positions and styling. Layout facets arrange their contents; the framework does the rest.
- Large boards: big component hierarchies, or sending only what changed.
- Displays in the world (HUD overlays, floating text).
- Replacing Hex's own casting grid.

## Words

- **Board**: the open screen. It exists while it is open (Escape always closes it); to use it again, cast the hex
  again.
- **State**: one iota the board keeps: which page or sub-menu is showing, say. Null if a board needs none.
- **View**: a hex that turns the state into a description.
- **Description**: the tree of facets that says what a board looks like at one moment. Its root is one facet.
- **Facet**: one part of a description, a value of its own type. Layout facets (Column, Row) arrange other facets;
  content facets show things (a list, a search bar; later maybe a label, a button, a slot to put items in); a
  Timer facet shows nothing and sends a message now and then.
- **Message**: any iota a facet carries, to say which event happened: a short label, a number, or a hex.
- **Event**: something that happens on a board: an entry clicked, a timer firing, the board closing. It brings its
  facet's message and its own data (the entry clicked, the kind of click, the search text).
- **Update**: a hex that takes the state, a message and the event's data, and leaves the new state.
- **Screen state**: what only the screen knows: scroll position, the text typed so far, which field has focus. The
  framework keeps it while the board is open, and hands what matters to the update in events.

The pattern names below are placeholders. The real ones follow Hex's style ("...'s Gambit", "...'s Distillation")
and are still to be chosen.

## The core: state, view, update

**Open Board** (view, update, state) opens a board:

1. The framework casts the view with the state on its stack. The view leaves one facet: the description.
2. The board shows it.
3. On an event, the framework casts the update with three iotas on its stack, always the same three: the state,
   the facet's message, and a list of the event's data (for a click: the entry, the kind of click, the search
   text; for a timer: empty). The top iota the update leaves is the new state; an empty stack is a mishap.
4. The framework casts the view again with the new state, and the board shows the new description. Screen state
   carries over where the new description has the same shape (scroll position, search text).

Steps 3 and 4 repeat until the board is closed.

- **Escape always closes a board,** even while typing in the search bar, and no hex can stop it: whatever a board
  does, the player can always get out. A board may ask for one last event when it closes (a Close Facet in its
  description), to clean up: telling a wisp to stop, say. That event comes after the board has closed. The state the
  update leaves is dropped, the view does not run again, and Open Board mishaps in it.

- **The view is read-only.** Its casts run in an environment that refuses spells, so it can read the world and
  compute, but not change anything. It runs after every event, so it must be safe to run.
- **The update acts.** It is where the player's spells go: taking items out of a mote, sending a wisp work. Elm keeps
  its update pure and has the runtime carry out effects it describes; Planchette doesn't, because acting on the world
  is what a board is for, and Hex already accounts for spells (media, ambit, mishaps).
- **Messages are plain values.** A description holds no logic of its own, as a layout file in a data-driven GUI
  binds an event to a name and keeps the code elsewhere. A message can still be a hex: an update that casts the
  messages it gets gives every facet its own behaviour, which suits a building block stored in a focus.
- **Sub-menus and pages are states**: the view shows the one the state names.

Why this shape: a facet can't hold a hex that re-opens its own board, because that board's description holds the
facet, and a Hex value can't contain itself. With the view and the update held by the board, outside the
description, nothing needs to.

## Patterns (first set, proposed)

Describing (pure, like Hex's list and math patterns: no media, no effect on the world):

1. **List Facet** (entries, message -> facet): a list showing the entries. A click sends the message, with the
   entry's iota, the kind of click (a number: left, right, shift-left) and the search text as the event's data.
2. **Search Facet** (-> facet): a search bar. It filters the list facets of its board by display name, on the board
   itself, without casting anything.
3. **Column** (list of facets -> facet) and **Row** (list of facets -> facet): arrange facets top to bottom, or side
   by side.
4. **Timer Facet** (seconds, message -> facet): shows nothing; sends its message every so many seconds while it is in
   the description. The view decides when there is one: only while a wisp is working, say.
5. **Close Facet** (message -> facet): shows nothing; when the board closes, for any reason, its message is sent
   as one last event, with an empty list as the event's data. See the core, on Escape.

Acting (the only one):

6. **Open Board** (view, update, state): opens a board for the caster when the cast ends, replacing one that is
   already open (which counts as closing it). Costs media. It works only in a cast the player started: from a staff,
   an item, or the update of their own board, but not in its closing event. A wisp or a spell circle can't open a
   board, so nothing can open one on a player who has just pressed Escape.

## Facets as values

Each kind of facet is a value type of its own (an iota type the framework registers). That keeps the behaviour
defined:

- A facet is made only by its pattern, which checks the inputs then. A facet is therefore always valid.
- A view that leaves anything but one facet is a mishap; so is a Column or Row given anything but facets.
- Patterns can tell the kinds apart, and a mishap can name the kind it expected.
- On the stack they show what they are: "List Facet (12 entries)", "Column (2 facets)".
- They are stored and passed like any other value: in a focus, a spellbook, or to a wisp.
- Hex caps any one value at 1024 parts (depth 256). A description is one value, so a board shows about a thousand
  entries at most; paging through the state is the way past that. Messages are usually small, which leaves the cap
  to the entries.

## Media and casting

- **Describing** costs nothing: facet patterns are pure, so any cast can build a description, a wisp's included.
- **Opening** is an ordinary cast and pays as its item does: a trinket or cypher from its own media, an artifact
  also from the player's inventory, a staff from the inventory. The first run of the view is part of it.
- **Events**: the update and the view after it are cast in casting environments of the framework's own that pay
  from the item the board was opened with, the same way. If that item has left the hand or run out of media, they
  mishap. A Timer facet's events cost the same, so a timer slowly drains its trinket.
  The closing event pays the same way; if it can't, it mishaps, and the board is closed anyway.
- **Caster and ambit** are the player's, as for casting from an item: a board reaches what its caster could reach
  from where they stand. Whoever casts the hex is the caster, so a trinket given to a friend opens with the friend's
  media and the friend's Nexus.
- **Remote work**: Hex takes a cast's media from the cast's own environment, so an update can't spend a wisp's
  media. To use a far-away base, the update hands the work to a wisp there through Hexal's links, and the wisp does
  it and pays for it. Its results show the next time the view runs: after the next event, or the next tick of a
  Timer facet.
- An update or view that mishaps or runs out of media stops; the board keeps its last description and state and
  shows a short status line.
- Events are rate-limited. Long hexes are stopped by Hex's usual evaluation limit.
- Filtering by search text happens on the board, not in a hex: filtering thousands of records in Hex on every
  keystroke would be slow and could hit that limit.

## Drawing a board

- The server keeps the open board: its view, update, state and current description. The client gets the
  description, draws it, and sends events back with the screen state they need.
- The whole description goes to the client after every update. Boards are small, so that is enough.
- Layout facets arrange their contents to fit the screen. A list facet is a grid of slots that scrolls (27, chest
  sized, unless there is room for more).
- Iotas are drawn as:
  - items and item types: their icon, with a count;
  - Hexal motes: their item and record count ("Cobblestone x320", as Hexal names them), if Hexal support stays
    (under investigation);
  - anything else: Hex's own text for the iota.

## Example: a Mote Nexus board in a trinket

- State: null.
- View: list the motes in the player's Nexus (Hexal's patterns); a List Facet of them; a Search Facet; a Column with
  the search bar above the list.
- Update: take items out of the clicked mote (the event's entry) into the player's inventory, with Hexal's patterns;
  leave the state as it was. The view runs again, so the counts update.
- The trinket's hex: push the view, the update and null, and cast Open Board.
- The search bar filters by name without any hex.
- Where the Nexus or a media supply has to be reached from afar, that is a wisp's job (see Media and casting).
- Putting items in: Hexal's Mediafy Item, or a slot facet later.
- Crafting: a crafting table. The built-in terminal's crafting grid has no equivalent at first.

## Dependencies

- Hex Casting 0.12.0 (NeoForge, Minecraft 1.21.1). Only pre-release builds exist; pin one and expect API changes.
  Its casting environments can refuse a pattern before it runs (`CastingEnvironment.precheckAction`), which is how
  the view's environment refuses spells.
- MoreIotas and Hexal: under investigation (see To investigate). Whether Planchette needs either, and if so as a
  requirement or an option, isn't decided. The current draft uses MoreIotas for text and Hexal for drawing motes.
- NeoForge 1.21.1 first, for the pack. Most Hex addons are on Fabric 1.20.1: worth a port only for a wide release.

## Documentation and tests

- Hex Notebook pages for every pattern, as Hex addons ship them, and one on the loop of state, view and update.
- Tests in the Hardcoded pack's harness: server selftests for the patterns, the loop, the read-only view and media,
  a client scene for drawing a board.

## Build and repository

- Same setup as the pack's own mod (`hardcoded-mod/`): ModDevGradle, a `build.ps1` that copies the jar into the
  pack's `mods/`, compiled against the pack's Hex Casting jar (and MoreIotas' and Hexal's, depending on the
  investigation).
- This repository is a submodule of the pack at `planchette-mod/`. On GitHub: VictorAlbertsson/Planchette.

## Decisions

- 2026-12-18: no blocks. A board is a hex built from building-block patterns. Stored in an item, it is opened and
  operated with that item's media. Remote media is the player's to build, with Hexal's wisps. This replaces the
  first draft, where an interface was written onto a block with one spell per widget.
- 2026-12-18: each kind of facet is a value type of its own, not a plain list: easier to implement, and less
  undefined behaviour.
- 2026-12-18: the name is Planchette (the working name was Hex Widgets). Screens are boards; the views a board is
  made of are facets.
- 2026-12-18: parked. The Hardcoded modpack gets to a finished state first.
- 2026-12-18: data-driven in the industry's sense. The patterns describe layout and events; Open Board is the only
  pattern that acts. This dropped Set Entries and Read Search Text from the earlier draft: events carry their data.
- 2026-12-18: the Elm Architecture is the core: state, a read-only view, an update, and messages in the facets.
  Without Elm's commands: the update casts spells itself. Subscriptions are a Timer facet. Boards are small, so
  Elm's weak spot, combining components, is accepted; hex messages soften it.
  Rejected on the way:
  - Hexes in the facets, cast on their events (callbacks). Code in the layout, deeper nesting (a callback inside the
    view inside the trinket's hex), and more of the size cap spent on code.
  - Each event handing its hex the description it came from, edited by pure patterns and opened again. It needs
    names for facets inside a description, and every hex has to re-open the board itself.
- 2026-12-18: Escape always closes a board, and nothing can prevent it. A last event when it closes is allowed, but
  it can't keep the board open: it comes after closing, its state is dropped, and it can't open a board. Only a
  cast the player started can open one.
- 2026-12-18: MoreIotas and Hexal are marked for investigation (see To investigate), not decided.

## To investigate

The user marked both of these for investigation on 2026-12-18. Until that is done, nothing in this design commits
Planchette to either mod: where the design mentions them, it describes the current assumption.

### MoreIotas

- What Planchette would use it for: text. The current draft gives every click event the search text as a MoreIotas
  string, and labels or text fields would need text too. Hex Casting has no text value of its own: its value types
  are booleans, numbers, vectors, entities, lists, patterns, null, garbage and continuations.
- Required or optional. If optional, what an event carries without it (null, say), and whether that stays defined.
- Other ways to carry text, and what they would cost players who use MoreIotas anyway.
- Its state: the 1.21.1 build the pack ships is an unofficial port (y9dev), of a mod by Talia under the MIT license
  (as its jar declares). Who maintains the port, and whether a public release can depend on it.

### Hexal

- What Planchette would use it for: drawing motes as their item and record count. Everything else Hexal brings
  (wisps, links, the Mote Nexus) is used by players' hexes, not by Planchette.
- If optional: touching Hexal's classes only when it is loaded, on the client (drawing) and on the server.
- Whether drawing motes belongs in Planchette at all, or in a general way of drawing iotas that add-ons fill in.
- The rule that only casts the player started can open a board: whether it can be enforced without knowing Hexal's
  wisp environment, by allowing the player's own casting environments instead of refusing wisps by name.
- Its state: the 1.21.1 build is an unofficial port (y9dev), and the Hardcoded pack ships it patched (the
  "motefix" build).
- Testing without it: the test harness always loads Hexal, and GeckoLib, which only Hexal needs, so nothing would
  catch an accidental dependency. A switch that leaves both out would (`NO_HEXAL=1`, say).

## Open questions

1. Media costs: what Open Board costs, and whether each event costs something on top of its casts, so that clicking
   fast isn't free.
2. When the item that opened the board leaves the hand while it is open. Proposed: events mishap and the board
   stays.
3. Closing a board from the update, as well as with Escape: a view that leaves null, say.
4. The shortest Timer facet interval.
5. Telling spells from other patterns in the view's environment: confirm it can be done through `precheckAction`
   for addon patterns too (Hexal's, MoreIotas').
6. License. Hex Casting is MIT; the pack's own mod is All Rights Reserved.
7. Does the pack keep its built-in Nexus terminal until this exists? For now, yes: it stays as a stopgap.
8. The patterns' real names, in Hex's style.

## Milestones

1. This design agreed.
2. Skeleton: the facet values (list, column), Open Board with a view, drawing a board and syncing it.
3. The loop: the update, messages and events, their casting environments and media, the read-only view.
4. The search facet, Row, the Timer and Close facets.
5. Notebook pages, tests, and the Nexus board in the pack (with a hint in the Cryptic Journal).
6. Release in the pack; a public release later, if wanted.
