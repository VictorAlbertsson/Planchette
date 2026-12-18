#!/bin/bash
# Runs Planchette's client tests (Windows, Git Bash): a real client on this PC with Planchette (the newest build in
# build/libs, if any) and only the mods it needs (tests/mods.txt), playing the scripted scenes in tests/client/ and
# taking screenshots. A Minecraft window opens on this PC's screen for the length of the run.
#   tests/run-client.sh
# Environment switches:
#   SCENES=title,staff  only these scene files (tests/client/scene_NN_<name>.js). Default: all.
#   CLIENT_SIZE=WxH     the window size, default 2560x1440 with GUI scale 4, as the Hardcoded pack's player has it.
#                       Windows may shrink a window bigger than the screen; the screenshots and SHOT lines show what
#                       it got.
#   GUI_SCALE=n         default 4.
#   JVM_ARGS="..."      extra Java options for the client.
# Setup (setup.sh client): NeoForge's client and the vanilla libraries and assets, and the mods minus server-only
# ones, all in tests/work/client. The game directory, tests/work/client/game, gets the harness scripts fresh each run;
# the world is created fresh by the harness (seed "planchette-selftest", peaceful, commands on).
# Output, in tests/work/client-out: the screenshots (NN-<scene>-<name>.png), the client log, the harness log
# (startup.log), any crash report, and log-scan.txt (the client log's errors and warnings, counted and grouped).
# Exit code 0 only when the harness finished, no check failed and the game didn't crash.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
WORK=${PL_TEST_WORK:-$HERE/work}
G=$WORK/client/game
OUT=$WORK/client-out
SIZE=${CLIENT_SIZE:-2560x1440}
bash "$HERE/setup.sh" client || exit 1
JAVA=$(ls -d "$WORK"/jre/*/bin/java.exe | head -1)

# Scenes
SCENE_FILES=()
if [ -z "${SCENES:-}" ]; then
  for f in "$HERE"/client/scene_*.js; do SCENE_FILES+=("$f"); done
else
  for s in ${SCENES//,/ }; do
    f=$(ls "$HERE"/client/scene_[0-9][0-9]_"$s".js 2>/dev/null | head -1)
    [ -n "$f" ] || { echo "== no scene called $s (tests/client/scene_NN_$s.js)"; exit 2; }
    SCENE_FILES+=("$f")
  done
fi

# The game directory: fresh, with the harness.
cd "$G" || exit 1
rm -rf kubejs config defaultconfigs saves screenshots logs crash-reports options.txt
mkdir -p kubejs/startup_scripts
cp "$HERE/client/00_harness.js" "${SCENE_FILES[@]}" kubejs/startup_scripts/
PLJAR=$(ls mods | grep -E '^planchette-' | head -1)
printf '// Written by run-client.sh.\nconst PL_JAR = %s\n' "$([ -n "$PLJAR" ] && echo "'$PLJAR'" || echo null)" \
  > kubejs/startup_scripts/00_build.js
# Silent, no onboarding or tutorial, no pause when the window loses focus.
printf '%s\n' version:3955 "guiScale:${GUI_SCALE:-4}" pauseOnLostFocus:false onboardAccessibility:false \
  skipMultiplayerWarning:true joinedFirstServer:true tutorialStep:none soundCategory_master:0.0 narrator:0 \
  renderDistance:8 simulationDistance:6 maxFps:60 fullscreen:false > options.txt

# Launch arguments: setup's, with the game directory and window size filled in.
GW=$(cygpath -w "$G" | sed 's/\\/\\\\\\\\/g')
sed "s|\${game_directory}|$GW|" "$WORK/client/client_args.txt" > "$WORK/client/run_args.txt"
printf '"--width"\n"%s"\n"--height"\n"%s"\n' "${SIZE%x*}" "${SIZE#*x}" >> "$WORK/client/run_args.txt"

echo "== client: $(ls mods | wc -l) mods; Planchette: ${PLJAR:-none built yet (build/libs)}; scenes: $(for f in "${SCENE_FILES[@]}"; do basename "$f" .js | sed 's/^scene_[0-9]*_//'; done | tr '\n' ' ')(window $SIZE)"
timeout 1200 "$JAVA" -Xmx4G ${JVM_ARGS:-} "@$(cygpath -w "$WORK/client/run_args.txt")" < /dev/null > "$WORK/client-run.log" 2>&1
code=$?

# Results
rm -rf "$OUT"; mkdir -p "$OUT"
[ -d screenshots ] && cp screenshots/*.png "$OUT/" 2>/dev/null
[ -d crash-reports ] && cp crash-reports/* "$OUT/" 2>/dev/null
cp logs/latest.log "$OUT/client.log" 2>/dev/null
cp logs/kubejs/startup.log "$OUT/startup.log" 2>/dev/null
cp "$WORK/client-run.log" "$OUT/stdout.log"
grep -hE '\[CLIENTTEST\]' "$OUT/startup.log" 2>/dev/null | sed -E 's/^.*\[CLIENTTEST\]/[CLIENTTEST]/'
echo "== KubeJS script errors:"
grep -hE '^\[[0-9:]+\] \[ERROR\] ! .*\.js#[0-9]+' logs/kubejs/*.log 2>/dev/null | cut -c1-220

# The client log: errors and warnings, grouped by logger, with the commonest messages.
{
  echo "== client log: $(grep -cE '/ERROR\]' "$OUT/client.log" 2>/dev/null) errors, $(grep -cE '/WARN\]' "$OUT/client.log" 2>/dev/null) warnings"
  for lvl in ERROR WARN; do
    echo "== $lvl lines by logger"
    grep -E "/$lvl\]" "$OUT/client.log" 2>/dev/null | sed -E 's/^\[[^]]*\] \[[^]]*\] \[([^]/]*)[^]]*\].*/\1/' | sort | uniq -c | sort -rn | head -25
    echo "== $lvl messages (digits masked), commonest first"
    grep -E "/$lvl\]" "$OUT/client.log" 2>/dev/null | sed -E 's/^\[[^]]*\] \[[^]]*\] //; s/[0-9]+/N/g' | cut -c1-200 | sort | uniq -c | sort -rn | head -40
  done
} > "$OUT/log-scan.txt"
head -1 "$OUT/log-scan.txt"

pass=$(grep -cE '\[CLIENTTEST\] PASS ' "$OUT/startup.log" 2>/dev/null); fail=$(grep -cE '\[CLIENTTEST\] FAIL ' "$OUT/startup.log" 2>/dev/null)
skip=$(grep -cE '\[CLIENTTEST\] SKIP ' "$OUT/startup.log" 2>/dev/null)
shots=$(ls "$OUT"/*.png 2>/dev/null | wc -l); crashes=$(ls crash-reports 2>/dev/null | wc -l)
done_line=$(grep -cE '\[CLIENTTEST\] DONE ' "$OUT/startup.log" 2>/dev/null)
echo "== client: ${pass:-0} passed, ${fail:-0} failed, ${skip:-0} skipped; $shots screenshots; crash reports: $crashes; finished: $([ "${done_line:-0}" -gt 0 ] && echo yes || echo no); exit code $code"
echo "== output: $OUT"
[ "${fail:-0}" = 0 ] && [ "$crashes" = 0 ] && [ "${done_line:-0}" -gt 0 ]
