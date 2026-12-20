# MlogsGrep

Fleet-level MLOG log query from the central rig. The command selects client
instances by the project selector, resolves each client's `VLOGS_HOST`, derives
the MLOG servers from those endpoints, and runs `mlog-query` on only those
servers.

The default window is the last hour. `--follow` follows live; it can be
combined with `--last` to show history first and then follow.

## Syntax

    MlogsGrep.fn.sh [<project-selector>] [--last 1h|1d] [--follow] [--scope LOGSQL]

## Selection

With no selector, the default is
`--select-merged-provides standard/setup.feature-mlog-logger`. The server set is
not selected independently; it is derived from the selected clients' `VLOGS_HOST`
values.

The host scope is the selected clients' host labels, derived from the
`setup.instance-<host>.<domain>` project names. `--scope` adds a LogsQL filter.

## Options

- `--last 1h|1d|<window>` — history window, default `1h`.
- `--follow` — follow live after the window. `--last 1h --follow` is the same as
  `MlogsWatch.fn.sh --last 1h`.
- `--scope LOGSQL` — extra LogsQL scope filter.

## Requirements

Run from the Deploy console, where `ListDistroProjects`, `DeployProjectSsh` and
`ExecuteParallel` are loaded.
