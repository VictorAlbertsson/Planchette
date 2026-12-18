# Planchette: development notes

The build isn't set up yet: these are the facts and the plan for when work starts. The test harness is ready
(`tests/`, see Testing). Everything about Hex Casting, Hexal and MoreIotas below was read from the jars the pack
ships (2026-12-18).

## This PC

- Windows 11. Shells: Git Bash and Windows PowerShell 5.1. Perl is available; Python is not.
- Java 21 JDKs live under `~/.gradle/jdks` (Gradle installed them). Their `javap` reads the dependency jars.
- The user plays the pack in Prism Launcher on another PC. This PC has the repository, the test server and a client
  harness that runs the real pack client here. For files from the user's PC (configs, logs, crash reports), ask the
  user and name the file; don't search this disk for them.
- Memory is limited: run the server tests and the client harness one at a time, in the background. If a run is
  killed for lack of memory, report it rather than restarting it.

## Target

Minecraft 1.21.1, NeoForge 21.1.268 (the pack's version), Java 21.

## Dependencies

All in the pack's `../mods/`. None are bundled into Planchette's jar.

| Jar | What | Source |
|---|---|---|
| `hexcasting-neoforge-1.21.1-0.12.0-devel-pre-68.jar` | Hex Casting | No 1.21.1 release exists. CI build 68 from ci.blamejared.com (petrakat/Hexcasting, branch 1.21). The pack's HexJSNeo is built for it: they move together. |
| `paucal-0.7.1-pre-27+1.21.1-neoforge.jar` | Hex Casting's library | Pre-release from maven.blamejared.com (at.petra-k:paucal). |
| `hexal-neoforge-1.21.1-0.3.0-4+1.21.1-neoforge-motefix.jar` | Hexal: wisps, motes, the Mote Nexus | Unofficial port (github.com/y9dev/Hexal, release v1.21.1-port.1), patched by the pack: a stub that crashed when a hex added two motes is removed. |
| `moreiotas-neoforge-1.21.1-0.1.0-7+1.21.1.jar` | MoreIotas: text (strings) and more | Unofficial port, from y9dev.github.io/hex-maven. |

Whether Planchette depends on MoreIotas and Hexal, and how, is under investigation (DESIGN.md, To investigate). The
test harness loads both for now, and the API pointers below cover both.

These are pre-release or unofficial builds, and the pack accepts that: nothing else covers them on 1.21.1 NeoForge.
Pin the versions, and expect Hex's API to change between builds. Hex Casting's own repository is
github.com/FallingColors/HexMod.

## Building (plan)

Copy the setup of `../hardcoded-mod/`, which builds the same way:
- `settings.gradle`: the foojay toolchain resolver (0.9.0) and NeoForged's maven.
- `build.gradle`: plugin `net.neoforged.moddev` 2.0.149, Java toolchain 21,
  `compileOnly files("../mods/${hexcasting_jar}", ...)` for the jars above (their names in `gradle.properties`),
  and a reproducible jar (`preserveFileTimestamps = false`, `reproducibleFileOrder = true`).
- `gradle.properties`: minecraft_version 1.21.1, neo_version 21.1.268, the mod's ID, version and license (the
  license is an open question in DESIGN.md).
- `build.ps1`: finds a Java 21 JDK (`JAVA_HOME`, else `~/.gradle/jdks`), runs `gradlew build`, and copies the jar to
  `../mods/` as `planchette-<version>.jar`, replacing older builds. Then run `packwiz refresh` in the pack.
- `.gitattributes` is already here (text files LF everywhere, including `gradlew`; `.bat` CRLF; jars and images
  binary), and so is `.gitignore`.

Like the pack's own mod, it builds only inside the pack's folder, because it needs `../mods/`.

When the jar joins the pack: add a row to the bundled-jars table in `../README.md`, and document the tests there.
The pack already keeps this folder out of the pack itself (`../.packwizignore`).

## Hex Casting's API: where to look

Packages are under `at.petrak.hexcasting`. No sources ship in the jars: unzip a jar into a scratch folder and read
classes with `javap -p` (signatures) or `javap -c` (bytecode).

- **Registries** (`common.lib.HexRegistries`): `ACTION` holds `ActionRegistryEntry`s (patterns); `IOTA_TYPE` holds
  `IotaType<?>`s (value types, for the facets).
- **Patterns**: `api.casting.ActionRegistryEntry(HexPattern prototype, Action action)`. Kinds of action in
  `api.casting.castables`:
  - `ConstMediaAction`: operators with a fixed cost, for the pure facet patterns.
  - `SpellAction` (`execute(List<Iota>, CastingEnvironment)` returning a `Result`): spells, for Open Board.
  - `OperationAction`, and `SpecialHandler`.
- **Values** (`api.casting.iota`): `Iota`, `IotaType`; built-ins such as `ListIota`, `NullIota`, `PatternIota`,
  `DoubleIota`, `EntityIota`. The size cap is `IotaType.isTooLargeToSerialize`: depth 256 and 1024 parts in all,
  counted with `Iota.size()` and `Iota.depth()`.
- **Casting environments** (`api.casting.eval.env`):
  - `PlayerBasedCastEnv`, the base for a player's casts, with `StaffCastEnv` below it.
  - `PlayerBasedSpiralPatternCastEnv`, with `PackagedItemCastEnv(ServerPlayer, InteractionHand)` below it: casting
    from trinkets, cyphers and artifacts. Its `extractMediaEnvironment` shows how an item pays.
  - `CircleCastEnv`, for spell circles.
  - Hexal's wisps: `ram.talia.hexal.api.casting.eval.env.WispCastEnv`.
  Planchette's environments for the update and the view would build on the player-based ones.
- **Refusing patterns**: `CastingEnvironment.precheckAction(PatternShapeMatch)` throws a `Mishap` to refuse a
  pattern before it runs, and `actionKey(PatternShapeMatch)` gives the pattern's ID. This is the hook for the
  read-only view.
- **Running a hex**: `api.casting.eval.vm.CastingVM(CastingImage, CastingEnvironment)`, or `CastingVM.empty(env)`,
  then `queueExecuteAndWrapIotas(List<Iota>, ServerLevel)`.
- **MoreIotas**: text is `ram.talia.moreiotas.api.casting.iota.StringIota`; its types are in
  `ram.talia.moreiotas.common.lib.hex.MoreIotasIotaTypes`.
- **Hexal's motes**: `ram.talia.hexal.api.casting.iota.MoteIota`; storage in
  `ram.talia.hexal.api.mediafieditems.MediafiedItemManager` and `ItemRecord`; the Nexus block entity is
  `ram.talia.hexal.common.blocks.entity.BlockEntityMediafiedStorage`. The pack's terminal reads them in
  `../hardcoded-mod/src/main/java/com/hardcoded/nexus/`.

## Testing

Planchette has its own test harness in `tests/`, adapted from the pack's and cut down to what Planchette needs. Run
it in Git Bash, from this folder.

- **Server**: `bash tests/run.sh`. A fresh dedicated server, in a fresh world (seed "planchette-selftest"), with
  Planchette and only the mods in `tests/mods.txt`. The tests are KubeJS scripts in `tests/selftest/`:
  `00_runner.js` runs them once the server is up, prints `[SELFTEST] PASS|FAIL|SKIP <name>: <detail>` per check,
  and stops the server. Tests use `plCheck`, `plTest` and `plLater` (see the runner's header; `zz_harness.js` is an
  example). The exit code is 0 only when the runner finished, nothing failed, something passed and nothing crashed.
  Logs are kept in `tests/work/logs`.
- **Client**: `bash tests/run-client.sh`, with `SCENES=a,b` to choose scenes. A real client on this PC with the same
  mods: a window opens for the length of the run. Scenes are `tests/client/scene_NN_<name>.js`, written with the
  `hcScene` / `hc.*` framework in `tests/client/00_harness.js`: 'title' scenes play on the title screen, 'world'
  scenes in a fresh world. `scene_10_staff.js` opens Hex's casting grid from a staff, the template for board scenes.
  Screenshots and logs go to `tests/work/client-out`. The harness never moves the mouse (it would move this PC's
  cursor), so check tooltips through the screen's code.
- **Planchette's jar** is the newest build in `build/libs`. Until one exists, the checks that need it are skipped.
  `PL_JAR` in the scripts names the jar under test.
- **The mods**: `tests/mods.txt` names files in the pack's `../mods/`, so the tests run on the pack's exact versions.
  Add a line when Planchette needs another mod; NeoForge names a missing one in the log, and run.sh prints it.
- **Setup**: `tests/setup.sh`, run by both, builds `tests/work/` (git-ignored): a Java 21 runtime, the NeoForge
  server and client at the pack's version, and the mods, hash-checked. Whatever the pack's harness has already
  downloaded (`../tests/work`) is copied instead of fetched again.
- Run the server and the client one at a time: memory is limited.

When Planchette ships in the pack, the pack's own harness (`../tests/run.sh`, `../tests/run-client.sh`) runs it with
the whole pack: tests of how it fits the pack (the Nexus board, the journal hint) go there. Before bumping Hex
Casting, `../tests/tools/linkcheck.ps1` checks an add-on's jar against a Hex Casting jar.

KubeJS (Rhino) pitfalls found in these harnesses:
- A test file that fails to load doesn't fail the run: its checks just never print. After adding a file, look for its
  check names in the output, and under "== KubeJS script errors".
- Scripts on one side share one scope: give top-level names a prefix (`pl` on the server, `hc` on the client).
- `const` inside a `try` or `if` block can fail with "redeclaration of var": use `let`.
- A Java `long` becomes a JS number and loses precision: compute such values in Java and expose a helper.
- Pick an overload explicitly with `obj['method(signature)']`.
- KubeJS blocks `io.netty.*` (no network buffers) and FML's `ModList` (use `Platform.isLoaded`). Where a test needs
  them, the mod provides a small test helper, as the pack's own mod does (`NexusSyncPayload.throughCodec`).
