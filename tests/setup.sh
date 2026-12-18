#!/bin/bash
# Builds or refreshes Planchette's test server in tests/work (Windows, Git Bash). run.sh calls it before every run,
# and it is safe to re-run: only what is missing or out of date is fetched.
#   - a Java 21 runtime (Eclipse Temurin JRE);
#   - the NeoForge server, at the version in the Hardcoded pack's pack.toml;
#   - the mods in tests/mods.txt, from the pack's mods/ folder: downloads checked against the hashes in its
#     *.pw.toml files, and the jars bundled there. Jars no longer wanted are deleted;
#   - Planchette's own jar: the newest build in build/libs, when there is one.
# "setup.sh client" (run-client.sh) also builds the test client in tests/work/client: the same mods minus
# server-only ones in client/game/mods, and Minecraft and NeoForge's client side, by tools/client-setup.ps1.
# The pack's own test harness keeps the same downloads in ../tests/work. What it already has (the runtime, NeoForge,
# mod jars, the client's libraries and assets) is copied from there instead of downloaded.
# Set PL_TEST_WORK to keep the work folder elsewhere, and PL_SHARED_WORK to copy downloads from another folder.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/.." && pwd)
PACK=$(cd "$REPO/.." && pwd)
WORK=${PL_TEST_WORK:-$HERE/work}
SHARED=${PL_SHARED_WORK:-$PACK/tests/work}
SV=$WORK/server
UA='planchette-tests/1.0'
[ -f "$PACK/pack.toml" ] || { echo "setup: no pack.toml in $PACK: Planchette's tests run inside the Hardcoded pack's folder"; exit 1; }
mkdir -p "$WORK/dl" "$SV/mods"

val() { sed -n "s/^$1 = \"\\(.*\\)\"\\r\\?\$/\\1/p" "$2" | head -1; }
# fetch NAME URL: puts a download in dl/, copied from the shared folder's dl/ when it has it.
fetch() {
  [ -f "$WORK/dl/$1" ] && return 0
  if [ -f "$SHARED/dl/$1" ]; then cp "$SHARED/dl/$1" "$WORK/dl/$1"
  else curl -fsSL -A "$UA" -o "$WORK/dl/$1.part" "$2" && mv "$WORK/dl/$1.part" "$WORK/dl/$1"; fi
}

# Java 21
if ! ls "$WORK"/jre/*/bin/java.exe > /dev/null 2>&1; then
  echo "setup: unpacking a Java 21 runtime"
  fetch jre21.zip 'https://api.adoptium.net/v3/binary/latest/21/ga/windows/x64/jre/hotspot/normal/eclipse'
  rm -rf "$WORK/jre"; mkdir -p "$WORK/jre"
  unzip -q "$WORK/dl/jre21.zip" -d "$WORK/jre"
fi
JAVA=$(ls -d "$WORK"/jre/*/bin/java.exe | head -1)

# NeoForge server: run.sh needs only its libraries folder.
NF=$(val neoforge "$PACK/pack.toml")
if [ ! -f "$SV/libraries/net/neoforged/neoforge/$NF/win_args.txt" ]; then
  if [ -f "$SHARED/server/libraries/net/neoforged/neoforge/$NF/win_args.txt" ]; then
    echo "setup: copying the NeoForge $NF server from $SHARED"
    rm -rf "$SV/libraries"; cp -r "$SHARED/server/libraries" "$SV/"
  else
    echo "setup: installing the NeoForge $NF server"
    fetch "neoforge-$NF-installer.jar" "https://maven.neoforged.net/releases/net/neoforged/neoforge/$NF/neoforge-$NF-installer.jar"
    (cd "$SV" && "$JAVA" -jar "$WORK/dl/neoforge-$NF-installer.jar" --install-server . > "$WORK/install.log" 2>&1) ||
      { echo "setup: NeoForge install failed, see $WORK/install.log"; exit 1; }
  fi
fi

# The mod list, and Planchette's newest build.
mapfile -t ENTRIES < <(tr -d '\r' < "$HERE/mods.txt" | sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^$/d')
PLJAR=$(ls -t "$REPO"/build/libs/planchette-*.jar 2>/dev/null | grep -v -E -- '-(sources|javadoc)\.jar$' | head -1 || true)

# sync_mods DIR SKIP_SIDE [SOURCE_DIR...] fills DIR with the listed mods except those for SKIP_SIDE only. A jar
# already in a SOURCE_DIR is copied from there; the hash check is the same either way.
sync_mods() {
  local dir=$1 skip=$2 e f fn url fid hf h got j s src fetched=0 removed=0
  local -a matches
  local -A want=()
  shift 2
  mkdir -p "$dir"
  for e in "${ENTRIES[@]}"; do
    case $e in
      *.pw.toml)
        f=$PACK/mods/$e
        [ -f "$f" ] || { echo "setup: tests/mods.txt: $e isn't in the pack's mods/"; exit 1; }
        [ "$(val side "$f")" = "$skip" ] && continue
        fn=$(val filename "$f"); url=$(val url "$f"); hf=$(val hash-format "$f"); h=$(val hash "$f")
        # CurseForge metadata has no url, only a file-id; its CDN path is files/<id / 1000>/<id % 1000>/<filename>.
        if [ -z "$url" ] && [ "$(val mode "$f")" = "metadata:curseforge" ]; then
          fid=$(sed -n 's/^file-id = \([0-9]*\).*/\1/p' "$f")
          url="https://edge.forgecdn.net/files/$((fid / 1000))/$((fid % 1000))/$fn"
        fi
        want[$fn]=1
        [ -f "$dir/$fn" ] && continue
        src=
        for s in "$@"; do [ -f "$s/$fn" ] && { src=$s/$fn; break; }; done
        if [ -n "$src" ]; then cp "$src" "$dir/$fn.part"
        # From inside the folder: Git Bash mangles some file names in an absolute path given to curl.
        else (cd "$dir" && curl -fsSL -A "$UA" -o "$fn.part" "$url"); fi
        got=$("${hf}sum" "$dir/$fn.part" | cut -d' ' -f1)
        if [ "$got" != "$h" ]; then rm -f "$dir/$fn.part"; echo "setup: $fn: $hf mismatch"; exit 1; fi
        mv "$dir/$fn.part" "$dir/$fn"; fetched=$((fetched + 1)) ;;
      *)
        shopt -s nullglob; matches=( "$PACK"/mods/$e ); shopt -u nullglob
        if [ ${#matches[@]} -ne 1 ]; then
          echo "setup: tests/mods.txt: $e matches ${#matches[@]} jars in the pack's mods/, not one"; exit 1
        fi
        fn=$(basename "${matches[0]}"); want[$fn]=1
        cmp -s "${matches[0]}" "$dir/$fn" || { cp "${matches[0]}" "$dir/$fn"; fetched=$((fetched + 1)); } ;;
    esac
  done
  if [ -n "$PLJAR" ]; then
    fn=$(basename "$PLJAR"); want[$fn]=1
    cmp -s "$PLJAR" "$dir/$fn" || { cp "$PLJAR" "$dir/$fn"; fetched=$((fetched + 1)); }
  fi
  for j in "$dir"/*.jar; do
    [ -f "$j" ] || continue
    [ -n "${want[$(basename "$j")]:-}" ] || { rm -f "$j"; removed=$((removed + 1)); }
  done
  if [ $fetched -gt 0 ] || [ $removed -gt 0 ]; then echo "setup: ${dir#$WORK/}: $fetched mods added or updated, $removed removed"; fi
  return 0
}
sync_mods "$SV/mods" client "$SHARED/server/mods" "$SHARED/client/game/mods"

# The test client (setup.sh client)
if [ "${1:-}" = client ]; then
  sync_mods "$WORK/client/game/mods" server "$SV/mods" "$SHARED/client/game/mods" "$SHARED/server/mods"
  NFJSON=install/versions/neoforge-$NF/neoforge-$NF.json
  if [ ! -f "$WORK/client/$NFJSON" ] && [ -f "$SHARED/client/$NFJSON" ]; then
    echo "setup: copying the client's libraries and assets from $SHARED"
    mkdir -p "$WORK/client"; rm -rf "$WORK/client/install"; cp -r "$SHARED/client/install" "$WORK/client/"
  fi
  [ -f "$WORK/client/$NFJSON" ] || fetch "neoforge-$NF-installer.jar" \
    "https://maven.neoforged.net/releases/net/neoforged/neoforge/$NF/neoforge-$NF-installer.jar"
  out=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$HERE/tools/client-setup.ps1")" \
    -Work "$(cygpath -w "$WORK")" -NeoForge "$NF" -Java "$(cygpath -w "$JAVA")" 2>&1) ||
    { echo "$out" | tr -d '\r'; echo "setup: the client setup failed"; exit 1; }
  echo "$out" | tr -d '\r' | grep -v '^setup: client ready' || true
fi
exit 0
