# MlogUpdateServers

Fleet-level server settings and targets rollout from the central CDCI rig. It
runs a full `DeployProjectSsh` deploy on the selected server instances.

Change server settings in their instance projects first, for example an added
target or a changed server setting, then use this command for the filtered server
set.

## Syntax

    MlogUpdateServers.fn.sh <project-selector> [<ssh arguments>...]

The selector is required. With no arguments the command prints help.

## Requirements

Run from the Deploy console, where `DeployProjectSsh` is loaded.

## Examples

    MlogUpdateServers.fn.sh --select-projects mlog
    MlogUpdateServers.fn.sh --select-merged-provides standard/setup.machine-mlog
