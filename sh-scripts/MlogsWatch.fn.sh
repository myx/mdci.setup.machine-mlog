#!/usr/bin/env bash

if [ -z "$MMDAPP" ] ; then
	set -e
	export MMDAPP="$( cd "$( dirname "$0" )/../../../../.." && pwd )"
	echo "$0: Working in: $MMDAPP" >&2
	[ -d "$MMDAPP/.local" ] || ( echo "⛔ ERROR: expecting '.local' directory." >&2 && exit 1 )
fi

MlogsWatch(){

	local MDSC_CMD='MlogsWatch'
	[ -z "$MDSC_DETAIL" ] || echo "> $MDSC_CMD $(printf '%q ' "$@")" >&2

	set -e

	case "${1:-}" in
		--help|--help-syntax)
			echo "📘 syntax: MlogsWatch.fn.sh [<project-selector>] [--last 1h|1d] [--scope LOGSQL]" >&2
			echo "📘 follows live from now by default; --last replays history first" >&2
			if [ "$1" = "--help" ] ; then
				. "$( cd "$( dirname "${BASH_SOURCE[0]}" )/../sh-lib/help" && pwd )/Help.MlogsWatch.include"
			fi
			return 0
		;;
	esac

	local hasLast='' hasFollow='' watchArg
	for watchArg in "$@" ; do
		case "$watchArg" in
			--last|--last=*) hasLast=1 ;;
			--follow) hasFollow=1 ;;
		esac
	done

	local -a watchArgs=()
	[ -n "$hasLast" ] || watchArgs+=(--last 0)
	[ -n "$hasFollow" ] || watchArgs+=(--follow)

	if ! type MlogsGrep > /dev/null 2>&1 ; then
		. "$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )/MlogsGrep.fn.sh"
	fi

	MlogsGrep "${watchArgs[@]}" "$@"
}

case "$0" in
	*/sh-scripts/MlogsWatch.fn.sh)
		MlogsWatch "$@"
	;;
esac
