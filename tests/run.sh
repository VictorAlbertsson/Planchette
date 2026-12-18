#!/bin/bash
# Runs Planchette's server tests on a local dedicated server (Windows, Git Bash): tests/run.sh
# The server loads Planchette (the newest build in build/libs, if any) and only the mods it needs (tests/mods.txt),
# in a fresh world (seed "planchette-selftest"). Its tests are the KubeJS scripts in tests/selftest/: 00_runner.js
# runs them once the server has started, prints one "[SELFTEST] PASS|FAIL|SKIP name: detail" line per check, and
# stops the server. Logs are kept in tests/work/logs.
# Environment switches:
#   JVM_ARGS="..."  extra Java options for the server.
# Exit code 0 only when the runner finished, no check failed, at least one passed, and nothing crashed.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/.." && pwd)
PACK=$(cd "$REPO/.." && pwd)
WORK=${PL_TEST_WORK:-$HERE/work}
SV=$WORK/server
LOGS=$WORK/logs
bash "$HERE/setup.sh" || exit 1
JAVA=$(ls -d "$WORK"/jre/*/bin/java.exe | head -1)
NF=$(sed -n 's/^neoforge = "\(.*\)"\r\?$/\1/p' "$PACK/pack.toml")

cd "$SV" || exit 1
rm -rf kubejs config defaultconfigs world logs crash-reports
mkdir -p kubejs/server_scripts
cp "$HERE"/selftest/*.js kubejs/server_scripts/
# Which Planchette jar the tests run against, for the checks that need it (null: none built yet).
PLJAR=$(ls mods | grep -E '^planchette-' | head -1)
printf '// priority: 90\n// Written by run.sh.\nconst PL_JAR = %s\n' "$([ -n "$PLJAR" ] && echo "'$PLJAR'" || echo null)" \
  > kubejs/server_scripts/00_build.js
echo "eula=true" > eula.txt
printf '%s\n' online-mode=false level-seed=planchette-selftest level-name=world view-distance=4 simulation-distance=4 \
  max-tick-time=-1 spawn-protection=0 server-port=25598 enable-status=false > server.properties

echo "== server: $(ls mods | wc -l) mods; Planchette: ${PLJAR:-none built yet (build/libs)}"
timeout 900 "$JAVA" -Xmx3G ${JVM_ARGS:-} "@libraries/net/neoforged/neoforge/$NF/win_args.txt" nogui < /dev/null > "$WORK/run.log" 2>&1
code=$?
rm -rf "$LOGS"; mkdir -p "$LOGS"; cp -r logs/. "$LOGS/" 2>/dev/null; cp "$WORK/run.log" "$LOGS/stdout.log"

grep -hE '\[SELFTEST\]' "$LOGS/kubejs/server.log" 2>/dev/null | sed -E 's/^.*\[SELFTEST\]/[SELFTEST]/'
echo "== KubeJS script errors:"
# Errors while running ("! name.js#12: ...") and while loading ("! ...Exception: ... (server_scripts:name.js#12)").
grep -hE '^\[[0-9:]+\] \[ERROR\] ! .*\.js#[0-9]+' "$LOGS"/kubejs/*.log 2>/dev/null | cut -c1-220
pass=$(grep -cE '\[SELFTEST\] PASS ' "$LOGS/kubejs/server.log" 2>/dev/null)
fail=$(grep -cE '\[SELFTEST\] FAIL ' "$LOGS/kubejs/server.log" 2>/dev/null)
skip=$(grep -cE '\[SELFTEST\] SKIP ' "$LOGS/kubejs/server.log" 2>/dev/null)
finished=$(grep -cE '\[SELFTEST\] DONE ' "$LOGS/kubejs/server.log" 2>/dev/null)
crashes=$(ls crash-reports 2>/dev/null | wc -l)
if [ "${finished:-0}" = 0 ]; then
  # No runner output: usually the server didn't start (a missing mod is named here).
  echo "== the runner didn't finish; the server log's errors:"
  grep -E '/(ERROR|FATAL)\]|[Mm]issing or unsupported' "$LOGS/stdout.log" 2>/dev/null | head -15 | cut -c1-240
fi
stop=clean; grep -q 'Exception stopping the server' "$LOGS/latest.log" 2>/dev/null && stop='exception while stopping (see latest.log)'
echo "== server: ${pass:-0} passed, ${fail:-0} failed, ${skip:-0} skipped; finished: $([ "${finished:-0}" -gt 0 ] && echo yes || echo no); crash reports: $crashes; exit code $code; shutdown: $stop"
echo "== logs: $LOGS"
[ "${fail:-0}" = 0 ] && [ "$crashes" = 0 ] && [ "${pass:-0}" -gt 0 ] && [ "${finished:-0}" -gt 0 ]
