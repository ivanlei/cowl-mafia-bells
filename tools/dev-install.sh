#!/bin/sh
# Copy the relay overrides, the hbell command and the data files into the
# running KoLmafia, and say what changed.  The test fixture goes in as a data
# file so the ASH tests can read it.
set -e
root="${KOLMAFIA_ROOT:-$HOME/Library/Application Support/KoLmafia}"
here=$(cd "$(dirname "$0")/.." && pwd)
for d in relay data scripts; do
	[ -d "$root/$d" ] || { echo "no KoLmafia $d folder at $root"; exit 1; }
done

install_one() {
	src="$1"; dst="$2"
	if [ -f "$dst" ] && cmp -s "$src" "$dst"; then
		echo "  same      $dst"
	else
		[ -f "$dst" ] && echo "  replaced  $dst" || echo "  added     $dst"
		cp "$src" "$dst"
	fi
}

echo "installing into $root"
for f in "$here"/relay/*.ash; do install_one "$f" "$root/relay/$(basename "$f")"; done
for f in "$here"/relay/*.js; do install_one "$f" "$root/relay/$(basename "$f")"; done
for f in "$here"/data/*.txt; do install_one "$f" "$root/data/$(basename "$f")"; done
for f in "$here"/scripts/*.ash; do install_one "$f" "$root/scripts/$(basename "$f")"; done
for f in "$here"/tests/*.ash; do install_one "$f" "$root/scripts/$(basename "$f")"; done
install_one "$here/testdata/bell_choir.html" "$root/data/hellsbells_fixture.html"
