# Changelog

All notable changes to the add-on are listed here. Versions follow
[semantic versioning](https://semver.org/): from 1.0.0 on, a change that needs
action when updating (a removed or renamed option, moved state) only comes
with a new major version, and its entry says what to do.

## 1.4.2 - 2027-01-02

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `sqlite-libs` 3.54.1-r2 (CVE-2026-154739, CVE-2026-154740)
  - `sqlite` 3.54.1-r2 (CVE-2026-154739, CVE-2026-154740)

## 1.4.1 - 2026-12-30

### Changed
- Updated distribution packages, picked up by rebuilding the image:
  - `musl` 1.2.6-r9
- Home Assistant CLI 6.2.0 (was 6.1.1).

### CI
- A release no longer raises `version` in `config.yaml`. The version is
  offered in a pull request of its own once every architecture's image is
  published and its signature verified, so Home Assistant never asks for an
  image that is not there yet. The checks allow `config.yaml` to lag behind
  the newest released version, never to run ahead of it.

## 1.4.0 - 2026-12-23

### Added
- New option `resume_session`, off by default: after a restart of the add-on,
  the terminal continues its last session instead of starting a new one.

## 1.3.0 - 2026-12-22

### Fixed
- When a new Claude Code version doesn't start, the add-on goes back to the
  previous build instead of deleting it. The failed version is not downloaded
  again at every start; the log says how to retry.
- A Claude Code download on a very slow line (below 100 kB/s) is given up
  after about a minute per attempt. Before, it could hold the terminal back
  for up to two hours.
- Each entry in `packages` is installed once. Before, a list of N entries was
  worked through N times.
- Your own `SessionStart` hooks in `settings.json` stay when they share an
  entry with the add-on's hook.
- Documentation: other add-ons' configurations are mounted at `/app_configs`,
  not `/addon_configs`.

### Changed
- An init command is stopped after 10 minutes, so that one that never ends no
  longer keeps the terminal from opening. End a command that is meant to keep
  running with `&`.
- Updated dependencies:
  - hassio-addons/base from 21.1.1 to 22.0.0

## 1.2.11 - 2026-12-18

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `busybox-binsh` 1.37.0-r35 (CVE-2026-124747)
  - `busybox` 1.37.0-r35 (CVE-2026-124747)
  - `ssl_client` 1.37.0-r35 (CVE-2026-124747)

## 1.2.10 - 2026-12-17

### Changed
- The `ha` command line tool is now 6.1.1 (was 6.0.0): `ha repl` opens an
  interactive prompt.

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `busybox` 1.37.0-r34 (CVE-2026-38753, CVE-2026-38754)
  - `sqlite-libs` 3.54.1-r1 (CVE-2026-119586)
  - `sqlite` 3.54.1-r1 (CVE-2026-119586)

## 1.2.9 - 2026-12-11

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `nginx` 1.30.9-r0 (CVE-2026-137663, CVE-2026-141128, CVE-2026-141132, CVE-2026-141133, CVE-2026-141135, CVE-2026-141138)

## 1.2.8 - 2026-12-10

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `pyc` 3.14.11-r0 (CVE-2026-115791)
  - `python3-pyc` 3.14.11-r0 (CVE-2026-115791)
  - `python3-pycache-pyc0` 3.14.11-r0 (CVE-2026-115791)
  - `python3` 3.14.11-r0 (CVE-2026-115791)

## 1.2.7 - 2026-12-09

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `sqlite-libs` 3.54.1-r0 (CVE-2026-119373, CVE-2026-119374, CVE-2026-119379)
  - `sqlite` 3.54.1-r0 (CVE-2026-119373, CVE-2026-119374, CVE-2026-119379)

## 1.2.6 - 2026-12-08

### Docs
- Plainer wording in the README, the add-on documentation and the local install guide.

### Changed
- Updated dependencies:
  - hassio-addons/base from 21.1.0 to 21.1.1
- Updated distribution packages, picked up by rebuilding the image:
  - `nginx` 1.30.8-r2

## 1.2.5 - 2026-12-01

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `busybox` 1.37.0-r32 (CVE-2026-140044)
  - `libcrypto3` 3.5.9-r2 (CVE-2026-124709)
  - `libssl3` 3.5.10-r0 (CVE-2026-107494, CVE-2026-120666, CVE-2026-121482, CVE-2026-84785, CVE-2026-84786)
  - `libssl3` 3.5.9-r2 (CVE-2026-124709)
  - `nginx` 1.30.8-r1
- Base image `hassio-addons/base` 21.1.0.

## 1.2.4 - 2026-11-26

### Security
- `ha` CLI 6.0.0 (was 5.6.0): built with current Go and `golang.org/x/net`/`x/text`,
  which fixes CVE-2026-111943, CVE-2026-78667, CVE-2026-78669, CVE-2026-97031,
  CVE-2026-46600, CVE-2026-56851 and CVE-2026-56852 in the bundled binary.
- Base image `hassio-addons/base` 21.0.12.

## 1.2.3 - 2026-11-26

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `nginx` 1.30.8-r0 (CVE-2026-132779)

## 1.2.2 - 2026-11-24

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `python3` 3.14.10-r2

## 1.2.1 - 2026-11-19

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `libssl3` 3.5.9-r1 (CVE-2026-107496, CVE-2026-88822, CVE-2026-88823, CVE-2026-95691, CVE-2026-95692)
  - `nginx` 1.30.7-r0 (CVE-2026-113425, CVE-2026-118899, CVE-2026-121810, CVE-2026-123007, CVE-2026-123633, CVE-2026-123634)

## 1.2.0 - 2026-11-15

### Added
- The GitHub CLI `gh` is part of the image, next to `git`. A login with
  `gh auth login` is kept in `/data/home` across restarts and updates.

### Fixed
- In `server` mode the log no longer fills with a new copy of Remote
  Control's status block every second. The add-on now logs the block only when
  it changes (connected, a session attached or renamed, reconnecting), and
  event lines as they come.
- Sessions opened from claude.ai in `server` mode are named after
  `remote_control_name` (for example `Home Assistant-lucky-knuth`) instead of
  the container's host name (`b46aad3a-claude-code-lucky-knuth`).

## 1.1.0 - 2026-11-12

### Changed
- `/backup` is no longer mapped into the add-on, and the add-on configurations
  (`/addon_configs`) and `/share` are read only. A writable `/backup` let every
  session read and delete every backup. Backups still work through the
  Supervisor (`ha backups new`, `ha backups list`). Nothing to do when
  updating, unless an init command or a habit of yours wrote into one of
  these folders.
- Add-on backups leave out the Claude Code build (about 330 MB). After a
  restore the add-on downloads it again at the first start.
- The published image carries its own name, description, authors, vendor and
  URL labels instead of empty ones and those of the base image, and names the
  commit it was built from.

### Fixed
- An empty or blank `remote_control_name` no longer starts Remote Control with
  an empty session name; it falls back to `Home Assistant`.
- In the local test mode the log no longer claims that only `172.30.32.2` may
  connect.

### Docs
- DOCS.md describes `remote_control_name`, the mapped folders and what backups
  leave out.

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `git-init-template` 2.54.1-r0 (CVE-2026-105437, CVE-2026-111760, CVE-2026-114466)
  - `git` 2.54.1-r0 (CVE-2026-105437, CVE-2026-111760, CVE-2026-114466)
- `log_level: trace` no longer writes the add-on options, init commands
  included, to the log. The add-on lowers trace to debug at start and says so;
  a configuration that names trace stays valid.

## 1.0.7 - 2026-11-10

### Fixed
- An init command that uses an unset variable, calls `exit` or overwrites a
  loop variable no longer stops the add-on from starting. Each command runs in
  its own shell; a failing one is logged with its exit code and the next one
  runs.
- Init commands are no longer written to the log. Only their position is
  logged (`init command 2 of 3`), so a token inside a command stays out of the
  log, diagnostics and bug reports.
- `packages` entries are installed one by one as written. An entry that starts
  with `-` or contains a space is skipped with a warning instead of reaching
  `apk` as an option or being split in two.
- A pinned `claude_version` or `stable` now holds in every `remote_control`
  mode. Claude Code's own updater is switched off everywhere, so it no longer
  moves the version during a session and triggers a 300 MB download at the next
  start.
- `claude_version` with a suffix (`2.1.226-beta.1`) is refused with a warning
  and treated as `latest`. It never matched the installed version, so every
  start downloaded Claude Code again. A release channel's answer is only used
  when it is a plain version.
- An empty `settings.json` is treated as `{}`, so the add-on's settings
  (transcript retention, memory folder, Remote Control) are applied again.
  A file that isn't a JSON object is still left untouched.
- Stopping or updating the add-on with `remote_control: server` no longer waits
  for the restart delay of the Remote Control service. It used to run into the
  Supervisor's stop timeout and end in a SIGKILL; a stop now takes a few
  seconds.

### Security
- The `ha` CLI downloaded while building the image is checked against its
  SHA-256.
- A Claude Code build is checked against the SHA-256 in Anthropic's release
  manifest before the add-on switches to it. On a mismatch the download is
  deleted, the log shows an `ERROR` with the expected and the actual checksum,
  and the add-on keeps the previous build (or doesn't start when there is
  none). The add-on downloads the build itself now instead of running
  Anthropic's installer script or `claude install`.

### Docs
- `SECURITY.md` and `DOCS.md` say that the Claude Code binary is downloaded at
  start, is not covered by the image signature and runs with the add-on's rights.

### Changed
- Updated dependencies:
  - hassio-addons/base from 21.0.10 to 21.0.11 in /claude-code

## 1.0.6 - 2026-11-03

### Changed
- Updated dependencies:
  - hassio-addons/base from 21.0.9 to 21.0.10 in /claude-code

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `libexpat` 2.10.0-r0 (CVE-2026-117610, CVE-2026-118370)

## 1.0.5 - 2026-10-28

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `python3` 3.14.10-r1

## 1.0.4 - 2026-10-27

### Security
- `curl` and `libcurl` 8.23.0-r0 (CVE-2026-92392). 1.0.2 and 1.0.3 named them,
  but both images still contained 8.22.0.

### Fixed
- The base image pins exact package versions, and the upgrade during the build
  left those packages alone. The build now drops these pins first, so every
  package is upgraded.

## 1.0.3 - 2026-10-27

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `python3` 3.14.10-r0 (CVE-2026-114583, CVE-2026-115557, CVE-2026-12345)
  - `curl` and `libcurl` 8.23.0-r0 (CVE-2026-92392): announced for 1.0.2, but
    its image did not contain them.

### Fixed
- The image build reused the cached package layer of the previous version, so
  `apk upgrade` did not run again and 1.0.2 shipped curl 8.22.0. Every new
  version now runs the package step again.

## 1.0.2 - 2026-10-26

### Security
- Security updates of the distribution packages, picked up by rebuilding the image:
  - `curl` 8.23.0-r0 (CVE-2026-92392)
  - `libcurl` 8.23.0-r0 (CVE-2026-92392)

## 1.0.1 - 2026-10-22

Security updates, nothing to do when updating.

- nginx 1.30.6 (six CVEs fixed, among them session forgery with TLS session
  tickets and an HTTP/3 request body injection) and musl 1.2.6-r3
  (CVE-2026-107891). The image now upgrades its Alpine packages when it is
  built, so it no longer waits for a new base image to get them.
- The `ha` CLI 5.6.0 (was 5.5.0): newer Go libraries, three of its eight
  known HIGH vulnerabilities gone; the rest await a CLI release built with
  the fixed libraries.
- Base image 21.0.9.

## 1.0.0 - 2026-10-21

The first stable release: the options and where the add-on keeps its state
are settled, and change only with a new major version.

- **Removed:** the option `import_existing_state`. It copied state once from
  `<config>/.claude` when moving from a setup that ran Claude Code elsewhere.
  Nothing to do when updating: a value still saved for it is ignored (the
  Supervisor logs it as an unknown option until the configuration is saved
  again), and state imported earlier stays where it is.
- The add-on has its own icon and logo in the add-on store.

## 0.1.9 - 2026-10-20

- Same add-on as 0.1.8, which was never published: its release build
  stopped at the new secret scan, which doesn't run for releases. Update
  from 0.1.7 straight to 0.1.9.

## 0.1.8 - 2026-10-20 (not published)

- The add-on is built on the current base image (`hassio-addons/base`
  21.0.8, Alpine 3.24.2) instead of 21.0.1. The base image was named behind
  a build argument, where Dependabot couldn't see it, so it was never
  updated; it is now on the Dockerfile's `FROM` line, and future base images
  arrive as pull requests.
- The repository's checks run shellcheck over every script and scan the
  history for secrets on every change.

## 0.1.7 - 2026-10-20

- **Security:** the terminal is reachable only through Home Assistant's
  Ingress. ttyd used to listen on a port of the Supervisor's internal network,
  where every other add-on could open it without a Home Assistant login and
  get a root shell with this add-on's Supervisor token (`manager` role). ttyd
  now listens on a socket inside the container, and nginx in front of it
  accepts only the Ingress proxy (`172.30.32.2`), as Home Assistant requires
  for Ingress add-ons. Update right away if other add-ons run next to this one.

## 0.1.6

- PyYAML is now installed (`py3-yaml`), so `import yaml` works out of the box
  for reading Home Assistant's YAML files. Note that `yaml.safe_load` rejects
  Home Assistant's `!include` and `!secret` tags; those need a custom loader.

## 0.1.5

- The `ha` CLI is now installed. The add-on's own instructions have always
  pointed at it — `ha core check` before asking for a restart, `ha core logs`
  to see what happened — but the base image does not carry it, so those
  commands failed with `not found`. It reads the add-on's Supervisor token by
  itself and needs no configuration.

## 0.1.4

- Text in the terminal can be selected and copied again. Claude Code captures
  mouse events for its own selection, which in a browser terminal means the
  drag never reaches xterm.js and the copy it makes instead ends up in
  `pbcopy`, `xclip`, or the tmux paste buffer — never in the browser's
  clipboard. The add-on now sets `CLAUDE_CODE_DISABLE_MOUSE=1`, so the terminal
  handles selection itself: drag, then Ctrl+Shift+C (Cmd+C on macOS). This was
  most visible at `/login`, where the OAuth URL could not be copied out at all.
  Mouse capture can be restored for one session with
  `env -u CLAUDE_CODE_DISABLE_MOUSE claude`.
- The Alpine package versions are no longer pinned to exact releases. The pins
  had aged out of the repository and broke the build without freezing anything
  the pinned base image tag does not already fix. tmux moves from 3.6b to 3.7c
  as a result.

## 0.1.3

- Remote Control is now off by default. A fresh installation stays local: no
  session is registered, nothing is stored on Anthropic servers, and telemetry
  and non-essential traffic are switched off with it. Set `remote_control` to
  `session` or `server` to turn it on.
- An unreadable configuration now falls back to `disabled` rather than to
  `server`, so a failure to read the setting cannot end in a connection nobody
  asked for.

Existing installations keep whatever they have configured; this only changes
what a new installation starts out with.

## 0.1.2

Fixes from a review pass, plus two more that verifying those fixes uncovered.

Worth applying rather than skipping: on the default `claude_version: latest`,
updating never took effect, and the add-on wrote roughly 300 MB to the
persistent volume on every start trying again. Everything here failed quietly,
which is the reason it went unnoticed.

- `claude_version: stable` froze the version. A channel was never resolved to a
  concrete version, so after the first install the freshness check could not
  tell "up to date" from "unknown" and always chose to do nothing. Both `latest`
  and `stable` are now resolved before the check, and a value that is neither a
  channel nor a version is reported and treated as `latest` instead of being
  handed to the installer to reject.
- The state import carried over the very symlink it replaces. `cp -a` preserves
  symlinks, so the old `projects/<project>/memory` link into the configuration
  directory came along and kept pointing at the old location, ready to dangle
  once that location was cleaned up. Imported symlinks that lead outside `/data`
  are now dropped, and named in the log.
- The Remote Control mode was read in two places with different fallbacks, so a
  failed configuration read removed the Remote Control service while the rest of
  the add-on carried on as if it were enabled. Both callers now share one
  function, which also reports an unreadable or unknown value instead of
  silently treating it as "not server".
- `claude-memory-baseline update` on an empty memory directory wrote an empty
  baseline, which `sha256sum` rejects as malformed -- so every later session
  start reported a mismatch that looked like memory loss. It now refuses, and
  `check` ignores an empty baseline it finds.
- Updating never actually updated. The official installer delegates to
  `claude install` without `--force`, which sees an existing installation and
  leaves the launcher pointing at the old build, so the version stayed put and
  every single start downloaded 300 MB and concluded it still had to update.
  With a binary already present the add-on now calls `claude install --force`
  directly, which also skips the installer's redundant download of its own copy,
  and it warns if the version still does not match afterwards.
- Superseded builds are removed. Nothing cleaned up the previous build, so each
  update left another ~300 MB behind on the persistent volume.
- The Remote Control restart delay was cut short. s6 kills a `finish` script
  after 5 seconds by default, well before the intended 15, so the service
  respawned faster than designed after an immediate failure. The service
  directory now ships a `timeout-finish` that allows for it.

## 0.1.1

- Fix the terminal failing to start with `iface hassio ... DOESN'T EXIST`. ttyd
  was told to bind an interface named `hassio`, which only exists for add-ons
  running with `host_network`. This add-on is an ordinary member of the
  Supervisor bridge, so it now binds normally and is reached through Ingress.

## 0.1.0

First release.

- Claude Code in the browser through Home Assistant Ingress: ttyd serving a
  tmux session, so reloading the page or closing the tab does not interrupt a
  running task.
- All Claude Code state on the persistent volume via `CLAUDE_CONFIG_DIR` and
  `HOME`, so the login and the accumulated memory survive restarts and updates.
- The Claude Code binary is installed into `/data` rather than baked into the
  image, and only re-downloaded when the version changes.
- Remote Control with three modes: `server`, `session`, and `disabled`.
- Add-on instructions shipped as a managed `CLAUDE.md`, loaded before any
  project instructions.
- One-time, non-destructive import of state from an earlier setup under
  `<config>/.claude`.
- Options for transcript retention, Claude Code version, extra packages, and
  init commands.
