# MAGIC.md — setup.feature-mlog

Team-owned notes for the magic-* team on the VictoriaLogs project. The authentication this project depends on is `setup.feature-victoria-services`, and that project's own `MAGIC.md` carries it. The namespace programme is in the `util.repository-mel` namespace-root `MAGIC.md`, which is read before anything else in this tree is trusted.

## Project name

This project is `setup.machine-mlog`. It provides `standard/setup.machine-mlog` and requires `cloud.all/setup.feature-victoria-services`.

## Names are ours, values naming the outside world are not

- A variable's NAME is ours. Its VALUE is not, whenever that value names something outside this tree: a package, an `rc.d` service, a `sysrc` prefix, a user, a group, a path on a server.
- So `MLOG_SERVICE_NAME` (`victoria_logs`) and `MLOG_SERVICE_USER` (`victoria-logs`) keep VictoriaLogs' own names, as does the `victoria-logs` in `OS_PACKAGES`. They differ by a separator and are not interchangeable.

## The transplant is the clean case, and it is the reference one

- The install step reads its settings from `${MLOG_*}` parameters. The `README.md` lists each one with its default.
- A value that a parameter replaces is changed in the parameter, never in the install body.

## What each extracted constant became

- `MLOG_LISTEN_ADDRESS` is the VictoriaLogs listener, used by the nginx upstream and by the service arguments alike.
- `MLOG_AUTH_INSERT` and `MLOG_AUTH_READ` are the two `$remote_user` patterns: the insert gate on `/insert/`, and `^(grafana|devops.*)$` on `/`.
- `MLOG_RETENTION_PERCENT`, `MLOG_RETENTION_PERCENT_SMALL` and `MLOG_SMALL_DISK_KBYTES` are the 85 and 92 retention percentages and the total-disk threshold that selects between them.
- `MLOG_MIN_FREE_DIVISOR`, `MLOG_MIN_FREE_FLOOR_GB` and `MLOG_MIN_FREE_CAP_GB` are the free-disk triple: a percentage of the disk, bounded below and above.

## `^promtail` was superseded by `^fluent-bit`, 2026-09-22

- The insert gate matches a username, never a secret. The secret paired with it is supplied per host and is not in the repository.
- A shipper named `promtail` is not run in this fleet. A reader who finds no `promtail` anywhere has found a decision, not an oversight.

## It depends on authentication it does not itself establish

- Both gates read `$remote_user`, and nothing in this project sets it. `setup.feature-victoria-services` does, and this project's `project.inf` requires it by name.
- A reader tracing a 403 from this service checks that the required project is actually in the host's dependency set before looking anywhere else.

## Log rotation imported from ndm, 2026-09-22

- `data/newsyslog.conf.d/mlog.conf` rotates the log file VictoriaLogs writes. Nothing inside it is renamed: the log path, the `victoria-logs:wheel` owner and group, and the daemon pid file all name VictoriaLogs itself.
- No sync line is needed. `setup.machine-freebsd` declares `image-prepare:sync-source-files:**:data/newsyslog.conf.d:newsyslog.conf.d`, and the `**` matches every project in the host sequence.

## Consult trace

- No consult record is kept here.

## Old-name residue that is deliberate, not missed

- None. No install body, data file or parameter in this package carries a former name.
