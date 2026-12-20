# MlogsWatch

A thin variant of `MlogsGrep` that follows live. It defaults to `--last 0`
(now), so it shows no history until `--last` is supplied. With `--last 1h` it
replays one hour of history and then follows.

## Syntax

    MlogsWatch.fn.sh [<project-selector>] [--last 1h|1d] [--scope LOGSQL]

## Equivalence

    MlogsWatch.fn.sh --last 1h

is the same as:

    MlogsGrep.fn.sh --last 1h --follow

## Defaults

- `--last 0` when no `--last` is supplied.
- `--follow` always on; a supplied `--follow` is not duplicated.

## Requirements

Requires `MlogsGrep`; it loads `MlogsGrep.fn.sh` if the function is not already
defined. Run from the Deploy console.
