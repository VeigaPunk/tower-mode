#!/bin/sh
# tower-mode installer. Touches only what it installed: a file that differs
# from both this release and the receipt is skipped.
# shellcheck disable=SC2329  # finish, save and prune run from the EXIT trap
set -eu

here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
nl='
'

usage() {
	cat <<'EOF'
usage: sh install.sh [--check | [--dry-run] [--uninstall]] TARGET
  omp [--skills-dir DIR]    tower skill bundle for OMP
  skill [DIR]               the same bundle for any agent CLI
DIR defaults to ~/.agents/skills
exit: 0 done, 1 something skipped or --check found a difference, 64 usage, 75 locked
EOF
}
bad() {
	usage >&2
	exit 64
}

if [ $# -eq 1 ] && [ "$1" = --help ]; then
	usage
	exit 0
fi
check='' dry='' uninstall='' target='' operand='' skills_dir=''
while [ $# -gt 0 ]; do
	arg=$1
	shift
	case $arg in
	--check) [ -z "$check" ] || bad; check=1 ;;
	--dry-run) [ -z "$dry" ] || bad; dry=1 ;;
	--uninstall) [ -z "$uninstall" ] || bad; uninstall=1 ;;
	--skills-dir)
		[ -z "$skills_dir" ] && [ $# -gt 0 ] || bad
		skills_dir=$1
		shift
		case $skills_dir in -* | '' | *"$nl"*) bad ;; esac
		;;
	-* | '' | *"$nl"*) bad ;;
	*)
		if [ -z "$target" ]; then target=$arg
		elif [ -z "$operand" ]; then operand=$arg
		else bad; fi
		;;
	esac
done
[ -z "$check" ] || [ -z "$dry$uninstall" ] || bad
case $target:${operand:+operand}:${skills_dir:+dir} in
omp:: | omp::dir | skill:: | skill:operand:) ;;
*) bad ;;
esac

# --- receipt: "file CRC SIZE PATH" per file, "dir PATH" per directory created.
state=${XDG_STATE_HOME:-$HOME/.local/state}/tower-mode
receipt='' tmp='' locked='' loaded='' rc=0

add() { receipt=${receipt:+$receipt$nl}$1; }
# recorded PATH: "file CRC SIZE" of PATH, or nothing.
recorded() {
	printf '%s\n' "$receipt" | want=$1 awk '$1 != "dir" {
		path = $0; sub(/^[^ ]+ [^ ]+ [^ ]+ /, "", path)
		if (path == ENVIRON["want"]) print $1, $2, $3
	}'
}
forget() {
	left=$(printf '%s\n' "$receipt" | want=$1 awk '{
		path = $0; sub(/^[^ ]+ [^ ]+ [^ ]+ /, "", path)
		if ($0 != "" && ($1 == "dir" || path != ENVIRON["want"])) print
	}')
	receipt=$left # not assigned directly: an interrupted awk must not empty it
}
# record SUM PATH
record() {
	[ "$(recorded "$2")" != "file $1" ] || return 0
	forget "$2"
	add "file $1 $2"
}
mkdirs() {
	[ ! -d "$1" ] || return 0
	mkdirs "$(dirname -- "$1")"
	add "dir $1"
	mkdir -- "$1" || [ -d "$1" ]
}
# Remove the recorded directories that are empty, deepest first.
prune() {
	dirs=$(printf '%s\n' "$receipt" | sed -n 's/^dir //p' | LC_ALL=C sort -r)
	receipt=$(printf '%s\n' "$receipt" | grep -v '^dir ')
	while IFS= read -r dir; do
		[ -n "$dir" ] || continue
		rmdir -- "$dir" 2>/dev/null || [ ! -d "$dir" ] || add "dir $dir"
	done <<EOF
$dirs
EOF
}
# stage FILE, write to "$tmp", then commit FILE: an atomic replacement that
# keeps the mode of an existing FILE.
stage() {
	mkdirs "$(dirname -- "$1")"
	tmp=$(dirname -- "$1")/.$(basename -- "$1").tmp.$$
	rm -f -- "$tmp"
	[ ! -e "$1" ] || cp -p -- "$1" "$tmp"
}
commit() {
	mv -f -- "$tmp" "$1"
	tmp=''
}
save() {
	if printf '%s\n' "$receipt" | grep -q '^file '; then
		[ -z "$uninstall" ] || prune
		if [ "$receipt" != "$(cat -- "$state/receipt" 2>/dev/null)" ]; then
			tmp=$state/receipt.tmp
			printf '%s\n' "$receipt" >"$tmp" || return 1
			commit "$state/receipt" || return 1
		fi
		rmdir -- "$state/lock"
	else
		rm -f -- "$state/receipt" || return 1
		rmdir -- "$state/lock" || return 1
		prune
		rmdir -- "$state" 2>/dev/null || :
	fi
}
finish() {
	code=${1:-$?}
	set +e
	trap '' HUP INT TERM
	trap - EXIT
	[ -z "$tmp" ] || rm -f -- "$tmp"
	if [ -n "$loaded" ]; then
		save || { echo "install.sh: cannot save $state/receipt" >&2; code=1; }
	elif [ -z "$check$dry" ]; then
		[ -z "$locked" ] || rmdir -- "$state/lock"
		prune
	fi
	exit "$code"
}

# --- files. $have is absent, same (as this release), old (an earlier
# release) or foreign.
skip() {
	echo "skipped $1 (differs, left untouched)" >&2
	rc=1
}
# decide PATH SUM: report PATH, or set $act to the work left to do.
decide() {
	act=''
	case ${check:+check}${uninstall:+uninstall}:$have in
	check:same) echo "ok $1" ;;
	check:absent) echo "missing $1" >&2; rc=1 ;;
	check:*) echo "differs $1" >&2; rc=1 ;;
	*:foreign) skip "$1" ;;
	uninstall:absent) echo "absent $1"; forget "$1" ;;
	uninstall:*) act=remove ;;
	:same) echo "unchanged $1"; record "$2" "$1" ;;
	:old) act=update ;;
	:absent) act=create ;;
	esac
	if [ -n "$dry" ] && [ -n "$act" ]; then
		echo "would $act $1"
		act=''
	fi
}

# Releases that predate the receipt: "CRC SIZE" of the files they installed.
released='3693571151 11229|6792475 11336|1015991387 13733'
# ours PATH: the file is as an earlier release left it.
ours() {
	was=$(cksum <"$1")
	[ "$(recorded "$1")" != "file $was" ] || return 0
	case "|$released|" in *"|$was|"*) return 0 ;; esac
	return 1
}

# put SRC DEST: a whole file. A symlink is never replaced or removed.
put() {
	sum=$(cksum <"$1")
	if [ ! -e "$2" ] && [ ! -L "$2" ]; then have=absent
	elif [ -L "$2" ] && [ -n "$uninstall" ]; then have=foreign
	elif cmp -s -- "$1" "$2" 2>/dev/null; then have=same
	elif [ -f "$2" ] && [ ! -L "$2" ] && ours "$2"; then have=old
	else have=foreign; fi
	decide "$2" "$sum"
	case $act in
	'') return 0 ;;
	remove)
		rm -f -- "$2"
		forget "$2"
		;;
	*)
		stage "$2"
		cat -- "$1" >"$tmp"
		commit "$2"
		record "$sum" "$2"
		;;
	esac
	echo "${act}d $2"
}

absolute() {
	case $1 in
	/*) printf '%s\n' "$1" ;;
	*) printf '%s\n' "$PWD/$1" ;;
	esac
}

trap finish EXIT
trap 'finish 129' HUP
trap 'finish 130' INT
trap 'finish 143' TERM
state=$(absolute "$state")
if [ -z "$check$dry" ]; then
	mkdirs "$state"
	if ! mkdir -- "$state/lock" 2>/dev/null; then
		[ -d "$state/lock" ] || { echo "install.sh: cannot write to $state" >&2; exit 1; }
		echo "install.sh: another run holds $state/lock; remove it if that run is gone" >&2
		exit 75
	fi
	locked=1
fi
if [ -f "$state/receipt" ]; then
	left=$(cat -- "$state/receipt")
	receipt=$left
fi
loaded=$locked

dir=$(absolute "${skills_dir:-${operand:-$HOME/.agents/skills}}")
for rel in SKILL.md swarm/SKILL.md; do
	put "$here/tower/$rel" "${dir%/}/tower/$rel"
done
exit "$rc"
