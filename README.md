# setup.machine-mlog

VictoriaLogs on top of the nginx front that `setup.feature-victoria-services` puts up. It provides `standard/setup.machine-mlog`. It is an overlay, not a standalone service: it requires `cloud.all/setup.feature-victoria-services`.

It installs the `victoria-logs` package and its `rc.d` service, the two `$remote_user` gates on the nginx locations, and the log rotation of its own log file (`data/newsyslog.conf.d/mlog.conf`, collected by the `**` sync of `setup.machine-freebsd`). The fluent-bit inputs for the host's own logs and metrics are `data/fluent-bit/mlog-logs.yaml` and `data/fluent-bit/mlog-metrics.yaml`.

## What an instance sets

An instance project declares, as `image-install:context-variable:` lines:

| variable | effect |
|---|---|
| `MLOG_DOMAIN` | the host name nginx answers to; required |
| `MLOG_HTTP_PORT` | the plain port nginx listens on; default `24080`. Set it to the guest's own NAT range, for example `21080` |

The host's credential is `MLOG_HTPASSWD`, read by `setup.feature-victoria-services`. It is per host and is never in a project file.

## Defaults this project declares

| variable | default | effect |
|---|---|---|
| `MLOG_LISTEN_ADDRESS` | `127.0.0.1:9428` | the VictoriaLogs listener, used by the nginx upstream and by the service arguments |
| `MLOG_AUTH_INSERT` | `^fluent-bit` | the `$remote_user` pattern allowed to write logs |
| `MLOG_AUTH_READ` | `^(grafana\|devops.*)$` | the pattern allowed to read |
| `MLOG_SERVICE_NAME` | `victoria_logs` | the `rc.d` service and its `sysrc` prefix |
| `MLOG_SERVICE_USER` | `victoria-logs` | the package, its user and its group |
| `MLOG_MIN_FREE_DIVISOR`, `MLOG_MIN_FREE_FLOOR_GB`, `MLOG_MIN_FREE_CAP_GB` | `20`, `2`, `50` | the free-space floor: five percent of the disk, held between 2 GB and 50 GB |
| `MLOG_RETENTION_PERCENT`, `MLOG_RETENTION_PERCENT_SMALL`, `MLOG_SMALL_DISK_KBYTES` | `85`, `92`, `524288000` | the retention percentage, and the one used on a disk under 500 GB |

The body also reads these with `:-` defaults and does not declare them: `MLOG_STORAGE_DATA_PATH` (`/srv/mlog`), `MLOG_MAX_DISK`, `MLOG_MEMORY_PERCENT`, `MLOG_MAX_CONCURRENT_REQUESTS`, `MLOG_MAX_QUERY_DURATION`, `MLOG_MAX_QUERY_TIMERANGE`, `MLOG_RETENTION_PERIOD`. A caller that sets one overrides it. `MLOG_STORAGE_DATA_PATH` moves the data directory.

## Rules that are easy to break

- `MLOG_SERVICE_NAME` and `MLOG_SERVICE_USER` are not the same name and must not be unified. The underscore form is the `rc.d` service. The hyphen form is the package, its user and its group. Swap either and the install still runs, then the service silently fails to start.
- A value that names something outside this tree stays as the upstream software writes it: a package, an `rc.d` service, a `sysrc` prefix, a user, a group, a path on a server.
- The insert gate matches a username, never a secret. The secret paired with it is supplied per host and is not in the repository.
- No certificate is fetched or referenced. The guest serves plaintext on `${MLOG_HTTP_PORT}`.
- Both gates read `$remote_user`, which this project does not set. `setup.feature-victoria-services` sets it. A 403 on every request means that project is missing from the host's dependency set.
