# setup.machine-mlog

A VictoriaLogs log server: the FreeBSD tuning pass, an nginx front with an `.htpasswd` gate, and VictoriaLogs behind it. It provides `standard/setup.machine-mlog` and requires only `standard/setup.machine-freebsd` and `standard/setup.feature-myx.common`.

## What it installs

- `host/install/common-mlog.0.freebsd.txt`: the FreeBSD tuning pass.
- `host/install/common-mlog.2.nginx.txt`: nginx, and the `.htpasswd` file that makes nginx set `$remote_user`. The two gates below read that variable.
- `host/install/common-mlog-setup.txt`: the `victoria-logs` package, its `rc.d` service and the nginx locations with the two `$remote_user` gates.
- `data/newsyslog.conf.d/mlog.conf`: log rotation of VictoriaLogs' own log file, collected by the `**` sync of `setup.machine-freebsd`.
- `data/fluent-bit/mlog-logs.yaml` and `mlog-metrics.yaml`: the fluent-bit inputs for the host's own logs and metrics.
- `data/fluent-bit-parsers/victoria-parsers.yaml`: the sole definition of the `victoria-multiline` and `victoria-parser` parsers that `mlog-logs.yaml` names.

## What an instance sets

An instance project declares, as `image-install:context-variable:` lines:

| variable | effect |
|---|---|
| `MLOG_DOMAIN` | the host name nginx answers to; required |
| `MLOG_HTTP_PORT` | the plain port nginx listens on; default `24080`. Set it to the guest's own NAT range, for example `21080` |

The credential is per host and is never in a project file. The nginx step resolves it from `MLOG_HTPASSWD`, then `NGINX_HTPASSWD`, then `HTPASSWD`, one `user:password` pair per line.

## Google sign-in for browsers

Setting `MLOG_OAUTH_CLIENT_ID` on a host turns on Google sign-in for the browser path `/`, through `oauth2-proxy` and nginx `auth_request`. Log shippers keep Basic Auth on `/insert/` with the `^fluent-bit` gate. With no client id set, `/` keeps the Basic Auth gate, so a host is never locked out.

Per host, never in a project file:

| variable | what it is |
|---|---|
| `MLOG_OAUTH_CLIENT_ID` | the Google OAuth client id; its presence turns the sign-in on |
| `MLOG_OAUTH_CLIENT_SECRET` | the Google OAuth client secret |
| `MLOG_OAUTH_COOKIE_SECRET` | a random secret of 16, 24 or 32 bytes for the session cookie |
| `MLOG_OAUTH_ALLOWED_EMAILS` | space-separated Google accounts that may sign in |
| `MLOG_OAUTH_EMAIL_DOMAIN` | a Google Workspace domain that may sign in, instead of or beside the list |

The install stops with an error if the client id is set without the two secrets, or without a list of allowed accounts or a domain. In Google Cloud, create a Web application OAuth client with the authorised redirect URI `https://<MLOG_DOMAIN>/oauth2/callback`. TLS ends at the gateway, so the session cookie is marked secure.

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
- No certificate is fetched or referenced. The guest serves plaintext on `${MLOG_HTTP_PORT}`, and TLS ends at the gateway.
- Both gates read `$remote_user`, which the nginx step sets through `auth_basic`. A 403 on every request means the `.htpasswd` credential is missing on the host.

## The credential loop

The `.htpasswd` file is built with a heredoc whose delimiter is deliberately **unquoted**: `done << EOF_HTPASSWD`, never `done << 'EOF_HTPASSWD'`. An unquoted delimiter expands `$HTPASSWD` and keeps its line structure. A quoted one writes the literal text `$HTPASSWD` into the file and creates no account. A here-string, `done <<< $HTPASSWD`, would field-split the value, collapse every credential onto one line, and write only the first user with a corrupted password. The deploy transport pipes the generated script to `bash`, so the here-string would run and the fault would be silent. The password is quoted in the `openssl passwd` line so a password containing a space survives.
