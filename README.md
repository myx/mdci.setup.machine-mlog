# setup.machine-mlog

A VictoriaLogs log server: the FreeBSD tuning pass, an nginx front, Google sign-in for browsers through `oauth2-proxy`, and VictoriaLogs behind it. It provides `standard/setup.machine-mlog` and requires only `standard/setup.machine-freebsd` and `standard/setup.feature-myx.common`.

## What it installs

- `host/install/common-mlog.0.prepare.txt`: the FreeBSD tuning pass.
- `host/install/common-mlog.2.nginx.txt`: nginx, and the `.htpasswd` file for the log shippers on `/insert/`.
- `host/install/common-mlog.2.setup.txt`: the `victoria-logs` and `oauth2-proxy` setup, the nginx locations, and the sign-in gates.
- `data/newsyslog.conf.d/mlog.conf`: log rotation of VictoriaLogs' own log file, collected by the `**` sync of `setup.machine-freebsd`.
- `data/fluent-bit/mlog-logs.yaml` and `mlog-metrics.yaml`: the fluent-bit inputs for the host's own logs and metrics.
- `data/fluent-bit-parsers/victoria-parsers.yaml`: the sole definition of the `victoria-multiline` and `victoria-parser` parsers that `mlog-logs.yaml` names.

## Who gets in

- **Browsers, path `/`:** Google sign-in. nginx asks `oauth2-proxy` through `auth_request`, and an unauthenticated browser is sent to the Google login. Only the accounts or the domain named in the instance may sign in.
- **Log shippers, path `/insert/`:** Basic Auth with the `^fluent-bit` user name, because fluent-bit cannot sign in with Google. The `.htpasswd` credential is `MLOG_HTPASSWD`, then `NGINX_HTPASSWD`, then `HTPASSWD`, one `user:password` pair per line.

## Commands

Instance commands, installed in `/usr/local/sbin`:

- `mlog-daemon-status` — checks VictoriaLogs, nginx and oauth2-proxy, the local VictoriaLogs health endpoint, and the storage path.
- `mlog-daemon-restart [service…]` — restarts the server stack; with no arguments it restarts VictoriaLogs, nginx and oauth2-proxy.
- `mlog-query [--query LOGSQL] [--last WINDOW] [--follow]` — queries the local VictoriaLogs store. The rig calls this command on the derived servers.

Rig commands in `sh-scripts/`, run from the Deploy console:

- `MlogsGrep.fn.sh [<project-selector>] [--last 1h|1d] [--follow] [--scope LOGSQL]` — selects MLOG clients, resolves each client's `VLOGS_HOST`, derives the server set, and asks only those servers for the host-scoped query. Default window: last hour.
- `MlogsWatch.fn.sh [<project-selector>] [--last 1h|1d] [--scope LOGSQL]` — `MlogsGrep --follow` with default `--last 0` (now).
- `MlogUpdate.fn.sh <project-selector>` — a full deploy of the selected client or server settings.

The older `MlogCheckClients`, `MlogCheckServers`, `MlogUpdateClients` and
`MlogUpdateServers` helpers remain available as base checks and updates.

## What an instance sets

| variable | effect |
|---|---|
| `MLOG_DOMAIN` | the host name nginx answers to; required |
| `MLOG_HTTP_PORT` | the plain port nginx listens on; default `24080`. Set it to the guest's own NAT range, for example `21080` |
| `MLOG_OAUTH_CLIENT_ID` | the Google OAuth client id; required, an instance project setting |
| `MLOG_OAUTH_ALLOWED_EMAILS` | Google accounts that may sign in, comma separated; an instance project setting. This or the domain is required |
| `MLOG_OAUTH_EMAIL_DOMAIN` | a Google Workspace domain that may sign in, instead of or beside the list; an instance project setting |
| `MLOG_OAUTH_CLIENT_SECRET` | the Google OAuth client secret; an instance project setting |

All of them are `define:` lines in the instance project, as `MLOG_DOMAIN` is. The value `TBD` counts as missing. A missing value is reported as a warning, everything else installs, and the Google login fails until the values are set. The session cookie secret is made on the host the first time and kept across deploys.

In Google Cloud, create an OAuth client of type Web application with the authorised redirect URI `https://<MLOG_DOMAIN>/oauth2/callback`. TLS ends at the gateway, so the session cookie is marked secure.

## Defaults this project declares

| variable | default | effect |
|---|---|---|
| `MLOG_LISTEN_ADDRESS` | `127.0.0.1:9428` | the VictoriaLogs listener, used by the nginx upstream and by the service arguments |
| `MLOG_AUTH_INSERT` | `^fluent-bit` | the `$remote_user` pattern allowed to write logs |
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
- The `$remote_user` gate on `/insert/` runs before `auth_basic` challenges, so an empty user gets an explicit 401 with a `WWW-Authenticate` header. Without it a client without credentials would get 403 and never see a challenge.

## The credential loop

The `.htpasswd` file is built with a heredoc whose delimiter is deliberately **unquoted**: `done << EOF_HTPASSWD`, never `done << 'EOF_HTPASSWD'`. An unquoted delimiter expands `$HTPASSWD` and keeps its line structure. A quoted one writes the literal text `$HTPASSWD` into the file and creates no account. A here-string, `done <<< $HTPASSWD`, would field-split the value, collapse every credential onto one line, and write only the first user with a corrupted password. The deploy transport pipes the generated script to `bash`, so the here-string would run and the fault would be silent. The password is quoted in the `openssl passwd` line so a password containing a space survives.
