# MAGIC.md — setup.feature-mlog

Team-owned notes for the magic-* team on the VictoriaLogs log server, which carries its own nginx front and htpasswd gate.

## Project name

This project is `setup.machine-mlog`. It provides `standard/setup.machine-mlog`, requires only `standard/setup.machine-freebsd` and `standard/setup.feature-myx.common`, and carries its own FreeBSD tuning pass, nginx front with the htpasswd gate, and fluent-bit parsers.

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

- Both gates read `$remote_user`. The nginx step of this project sets it through `auth_basic` and `auth_basic_user_file`; nginx populates `$remote_user` only after `auth_basic` has run.
- A reader tracing a 403 from this service checks first that the `.htpasswd` credential reached the host. Without it the gates never match: the service fails closed and presents as dead, not as unprotected.

## Log rotation imported from ndm, 2026-09-22

- `data/newsyslog.conf.d/mlog.conf` rotates the log file VictoriaLogs writes. Nothing inside it is renamed: the log path, the `victoria-logs:wheel` owner and group, and the daemon pid file all name VictoriaLogs itself.
- No sync line is needed. `setup.machine-freebsd` declares `image-prepare:sync-source-files:**:data/newsyslog.conf.d:newsyslog.conf.d`, and the `**` matches every project in the host sequence.

## Consult trace

- No consult record is kept here.

## Old-name residue that is deliberate, not missed

- None. No install body, data file or parameter in this package carries a former name.

## An unquoted here-string was corrupting credentials, and it was not a portability defect

- The `.htpasswd` file is built with a heredoc whose delimiter is deliberately **unquoted**: `done << EOF_HTPASSWD`, never `done << 'EOF_HTPASSWD'`. Unquoted, `$HTPASSWD` expands and its line structure survives; quoted, the literal text `$HTPASSWD` is written to the file and no account is created.
- A here-string, `done <<< $HTPASSWD`, field-splits an unquoted value. Several `user:password` pairs collapse onto one line, so the `while read -r LINE` loop runs once, only the first user is written, and its password is corrupted. The effect is silent.
- The deploy transport pipes the generated script to `bash`, so the here-string would run. The `#!/bin/sh` header on these fragments is inert and never selects the interpreter.

## The credential is parameterised, never carried in the tree

- The nginx step resolves `HTPASSWD` through `MLOG_HTPASSWD`, then `NGINX_HTPASSWD`, then `HTPASSWD`. A caller may scope the value per service or per host.
- No literal credential is present in this project. The value is supplied per host as an `image-install:context-variable`.

## `DOMAIN` has no reader in the nginx step

- `DOMAIN="${NGINX_DOMAIN:-${MLOG_DOMAIN}}"` is kept although no `server_name` directive in that step reads it. `NGINX_DOMAIN` is an operator-facing override, and dropping the assignment would remove that surface silently.
- The mlog listener names `${MLOG_DOMAIN}` directly and does not honour the override. Whether the override should reach that listener, or the assignment be dropped, is open.

## The fluent-bit parsers this project owns

- `data/fluent-bit-parsers/victoria-parsers.yaml` is the sole definition of `victoria-multiline` and `victoria-parser`. `data/fluent-bit/mlog-logs.yaml` names both: without this file that input set does not load.
- Nothing in `project.inf` names this directory. `fluent-bit.feature/project.inf` collects it with `image-prepare:sync-source-files:**:data/fluent-bit-parsers:fluent-bit/conf.d/parsers`, whose `**` mask reaches every project.

## No certificate is obtained by this project

- Nothing here fetches, configures or names a certificate source, and no `ssl_certificate` directive is left to fail. The guest serves plaintext on `${MLOG_HTTP_PORT}`. TLS ends at the gateway, which generates certificates from the structure file.
