#!/usr/bin/env bash

if [ -z "$MMDAPP" ] ; then
	set -e
	export MMDAPP="$( cd "$( dirname "$0" )/../../../../.." && pwd )"
	echo "$0: Working in: $MMDAPP" >&2
	[ -d "$MMDAPP/.local" ] || ( echo "⛔ ERROR: expecting '.local' directory." >&2 && exit 1 )
fi

MlogsGrep(){

	local MDSC_CMD='MlogsGrep'
	[ -z "$MDSC_DETAIL" ] || echo "> $MDSC_CMD $(printf '%q ' "$@")" >&2

	set -e

	local fromEnv='' last='1h' follow='' scope=''
	local -a selectorArgs=() commandArgs=()

	case "${1:-}" in
		--help|--help-syntax)
			echo "📘 syntax: MlogsGrep.fn.sh [<project-selector>] [--last 1h|1d] [--follow] [--scope LOGSQL]" >&2
			if [ "$1" = "--help" ] ; then
				. "$( cd "$( dirname "${BASH_SOURCE[0]}" )/../sh-lib/help" && pwd )/Help.MlogsGrep.include"
			fi
			return 0
		;;
	esac

	while [ $# -gt 0 ] ; do
		case "${1:-}" in
			--select-from-env)
				fromEnv=1
				shift
			;;
			--last)
				[ $# -ge 2 ] || { echo "⛔ ERROR: --last needs a value." >&2 ; set +e ; return 1 ; }
				last="$2"
				commandArgs+=(--last "$2")
				shift 2
			;;
			--last=*)
				last="${1#--last=}"
				commandArgs+=("$1")
				shift
			;;
			--follow)
				follow=1
				commandArgs+=(--follow)
				shift
			;;
			--scope)
				[ $# -ge 2 ] || { echo "⛔ ERROR: --scope needs a value." >&2 ; set +e ; return 1 ; }
				scope="$2"
				commandArgs+=(--scope "$2")
				shift 2
			;;
			*)
				selectorArgs+=("$1")
				shift
			;;
		esac
	done

	if [ -z "$fromEnv" ] ; then
		if [ ${#selectorArgs[@]} -eq 0 ] ; then
			selectorArgs=(--select-merged-provides standard/setup.feature-mlog-logger)
		fi
		Require ListDistroProjects
		ListDistroProjects "${selectorArgs[@]}" --select-execute-default MlogsGrep "${commandArgs[@]}"
		return 0
	fi

	if [ -z "${MDSC_SELECT_PROJECTS:-}" ] ; then
		echo "⛔ ERROR: no MLOG clients were selected." >&2
		set +e ; return 1
	fi

	Require DeployProjectSsh
	Require ExecuteParallel

	local clientHosts='' serverProjects='' exitStatus=0
	local clientProject vlogsHost clientHost serverProject

	for clientProject in $MDSC_SELECT_PROJECTS ; do
		case "$clientProject" in
			*/setup.instance-*) ;;
			*) continue ;;
		esac
		clientHost="${clientProject##*/}"
		clientHost="${clientHost#setup.instance-}"
		clientHost="${clientHost%%.*}"

		vlogsHost="$( DeployProjectSsh --project "$clientProject" --print-context-variables 2> /dev/null | sed -n 's/^VLOGS_HOST=//p' )" || vlogsHost=''
		if [ -z "$vlogsHost" ] ; then
			continue
		fi
		serverProject="$( ListDistroProjects --one-project "setup.instance-${vlogsHost}" 2> /dev/null )" || serverProject=''
		if [ -z "$serverProject" ] ; then
			echo "⚠️ WARN: no server project is in the workspace for ${vlogsHost}" >&2
			exitStatus=1
			continue
		fi
		case " $serverProjects " in
			*" $serverProject "*) ;;
			*) serverProjects="$serverProjects $serverProject" ;;
		esac
		case " $clientHosts " in
			*" $clientHost "*) ;;
			*) clientHosts="$clientHosts $clientHost" ;;
		esac
	done

	serverProjects="${serverProjects# }"
	clientHosts="${clientHosts# }"

	if [ -z "$serverProjects" ] ; then
		echo "⛔ ERROR: no MLOG servers were derived from the selected clients." >&2
		set +e ; return 1
	fi

	local hostExpr='' clientHost
	for clientHost in $clientHosts ; do
		[ -z "$hostExpr" ] || hostExpr="${hostExpr} OR "
		hostExpr="${hostExpr}${clientHost}"
	done

	local query
	if [ -z "$hostExpr" ] ; then
		query="${scope:-*}"
	else
		query="host:(${hostExpr})"
		[ -z "$scope" ] || query="${query} ${scope}"
	fi

	local queryCommand="/usr/local/sbin/mlog-query --last $( printf '%q' "$last" ) --query $( printf '%q' "$query" )"
	[ -z "$follow" ] || queryCommand="${queryCommand} --follow"

	local previousSelect="${MDSC_SELECT_PROJECTS:-}"
	MDSC_SELECT_PROJECTS="$serverProjects"
	export MDSC_SELECT_PROJECTS
	ExecuteParallel --select-from-env --no-sleep --execute-command "$queryCommand" || exitStatus=$?
	if [ -n "$previousSelect" ] ; then
		MDSC_SELECT_PROJECTS="$previousSelect"
		export MDSC_SELECT_PROJECTS
	else
		unset MDSC_SELECT_PROJECTS
	fi

	return "$exitStatus"
}

case "$0" in
	*/sh-scripts/MlogsGrep.fn.sh)
		MlogsGrep "$@"
	;;
esac
