#!/bin/sh
# tests/run.sh [case...]  runs each case in tests/BiterYeetTests/cases.lua in its own headless Factorio
# tests/run.sh demo       opens Factorio on the showcase map
# Needs Factorio 2.1.25+ (--test-scenario). RENAI is a RenaiTransportation checkout or release zip.
# SPACE_AGE=1 enables Space Age, which the space_age_ cases need; they are skipped without it.
set -eu

FACTORIO=${FACTORIO:-/Applications/factorio.app/Contents/MacOS/factorio}
root=$(cd "$(dirname "$0")/.." && pwd)
RENAI=${RENAI:-$root/../RenaiTransportation}
SPACE_AGE=${SPACE_AGE:-0}
[ "$SPACE_AGE" = 1 ] && dlc=true || dlc=false
if [ "${1:-}" = demo ]; then
	# a fixed place and no cleanup: the Steam build restarts itself through Steam and still needs the mods afterwards
	work=$root/tests/.demo
	rm -rf "$work"
	mkdir "$work"
else
	work=$(mktemp -d)
	trap 'rm -rf "$work"' EXIT
fi

mkdir "$work/mods"
ln -s "$RENAI" "$work/mods/$(basename "$RENAI")"
ln -s "$root" "$work/mods/BiterYeet"
ln -s "$root/tests/BiterYeetTests" "$work/mods/BiterYeetTests"
cat > "$work/mods/mod-list.json" <<EOF
{"mods": [
	{"name": "base", "enabled": true},
	{"name": "RenaiTransportation", "enabled": true},
	{"name": "BiterYeet", "enabled": true},
	{"name": "BiterYeetTests", "enabled": true},
	{"name": "elevated-rails", "enabled": $dlc},
	{"name": "quality", "enabled": $dlc},
	{"name": "space-age", "enabled": $dlc}
]}
EOF

if [ "${1:-}" = demo ]; then
	# with your own profile, so your key bindings and settings apply; only the mod directory is temporary
	"$FACTORIO" --mod-directory "$work/mods" --load-scenario BiterYeetTests/nest-demo
	exit
fi

# own write-data so a test run never touches the user's saves, logs or lock file
cat > "$work/config.ini" <<EOF
[path]
read-data=__PATH__executable__/../data
write-data=$work/data
EOF

[ $# -gt 0 ] || set -- $(sed -n 's/^cases\.\([A-Za-z_]*\) = .*$/\1/p' "$root/tests/BiterYeetTests/cases.lua")

failed=0
for case in "$@"; do
	case $case in space_age_*)
		if [ "$SPACE_AGE" != 1 ]; then
			echo "SKIP $case"
			continue
		fi
	esac
	if "$FACTORIO" -c "$work/config.ini" --mod-directory "$work/mods" --instrument-mod BiterYeetTests \
		--test-scenario BiterYeetTests/run --test-arg "$case" > "$work/out.log" 2>&1; then
		echo "PASS $case"
	else
		failed=1
		echo "FAIL $case"
		grep -A12 -E "BiterYeetTests FAIL|Error " "$work/out.log" | sed 's/^/    /' || tail -20 "$work/out.log"
	fi
done
exit $failed
