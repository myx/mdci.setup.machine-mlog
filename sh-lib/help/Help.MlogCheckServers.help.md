# MlogCheckServers

Fleet-level server check from the central CDCI rig. It runs the local
`mlog-daemon-status` command on every selected server instance with
`ExecuteParallel`.

The server instance shows the local VictoriaLogs, nginx and oauth2-proxy state.
This rig command checks a filtered set of servers from the deployment inventory.

## Syntax

    MlogCheckServers.fn.sh [<project-selector>] [<ssh arguments>...]

With no arguments, the selector is
`--select-merged-provides standard/setup.machine-mlog`.

## Requirements

Run from the Deploy console, where `ExecuteParallel` is loaded.

## Examples

    MlogCheckServers.fn.sh
    MlogCheckServers.fn.sh --select-projects mlog
    MlogCheckServers.fn.sh --select-merged-provides standard/setup.machine-mlog
