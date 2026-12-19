# MlogCheckClients

Fleet-level client check from the central CDCI rig. It runs the local
`mlog-client-status` command on every selected client instance with
`ExecuteParallel`.

The client instance shows the local shipper daemon state. This rig command
checks a filtered set of clients from the deployment inventory.

## Syntax

    MlogCheckClients.fn.sh [<project-selector>] [<ssh arguments>...]

With no arguments, the selector is
`--select-merged-provides standard/setup.feature-mlog-logger`.

## Requirements

Run from the Deploy console, where `ExecuteParallel` is loaded.

## Examples

    MlogCheckClients.fn.sh
    MlogCheckClients.fn.sh --select-projects ndmc
    MlogCheckClients.fn.sh --select-merged-provides standard/setup.feature-mlog-logger
