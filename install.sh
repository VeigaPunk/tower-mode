#!/bin/sh
# Copy the tower skill bundle (tower/SKILL.md, tower/swarm/SKILL.md) into a
# skills directory. Never overwrites, never deletes, never writes backups: a
# file that is already there and differs is reported as skipped and left as it
# is. Symlinks already in place are followed, not replaced.
#
#   sh install.sh omp [--skills-dir DIR]   default DIR: $HOME/.agents/skills
#   sh install.sh skill [DIR]              default DIR: $HOME/.agents/skills
set -eu

usage() {
	echo "usage: sh install.sh omp [--skills-dir DIR]" >&2
	echo "       sh install.sh skill [DIR]" >&2
	exit 64
}

src=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)/tower
target=${1:-}
case $target in
omp)
	if [ $# -eq 1 ]; then
		dir="$HOME/.agents/skills"
	elif [ $# -eq 3 ] && [ "$2" = --skills-dir ]; then
		dir=$3
	else
		usage
	fi
	;;
skill)
	if [ $# -gt 2 ]; then usage; fi
	dir=${2:-"$HOME/.agents/skills"}
	;;
*) usage ;;
esac

rc=0
for rel in SKILL.md swarm/SKILL.md; do
	dest="$dir/tower/$rel"
	mkdir -p -- "$(dirname -- "$dest")"
	if [ ! -e "$dest" ]; then
		cp -- "$src/$rel" "$dest"
		echo "created $dest"
	elif cmp -s -- "$src/$rel" "$dest"; then
		echo "unchanged $dest"
	else
		echo "skipped $dest (differs, left untouched)" >&2
		rc=1
	fi
done
exit "$rc"
