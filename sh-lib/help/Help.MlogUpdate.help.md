# MlogUpdate

One selector/deploy macro for MLOG client and server settings. It runs a full
`DeployProjectSsh` deploy on the selected instances. Use the selector that
names the clients or servers whose settings changed.

## Syntax

    MlogUpdate.fn.sh <project-selector>

The selector is required. With no arguments the command prints help.

## Scope

The operator chooses clients or servers through the project selector. A client
selector updates shipper settings; a server selector updates the MLOG server
settings and targets.

## Requirements

Run from the Deploy console, where `ListDistroProjects` and `DeployProjectSsh`
are loaded.
