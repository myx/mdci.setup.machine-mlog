# MlogUpdateClients

Fleet-level client settings rollout from the central CDCI rig. It runs a full
`DeployProjectSsh` deploy on the selected client instances.

Change client settings in their instance projects first, for example a new
`VLOGS_HOST` or `VMETRICS_HOST`, then use this command for the filtered client
set.

## Syntax

    MlogUpdateClients.fn.sh <project-selector> [<ssh arguments>...]

The selector is required. With no arguments the command prints help.

## Requirements

Run from the Deploy console, where `DeployProjectSsh` is loaded.

## Examples

    MlogUpdateClients.fn.sh --select-projects ndmc
    MlogUpdateClients.fn.sh --select-merged-provides standard/setup.feature-mlog-logger
