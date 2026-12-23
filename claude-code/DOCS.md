# Home Assistant Add-on: Claude Code

Claude Code in your browser, for maintaining a Home Assistant installation.

This is a terminal, without an IDE. It lets Claude work on the installation it
is attached to (configuration, automations, dashboards, the entity registry),
and nothing else is bundled in.

## Installation

The add-on lives in an add-on repository, which Home Assistant has to be told
about once:

1. Open **Settings → Add-ons → Add-on Store**, choose **Repositories** from the
   ⋮ menu, and add
   `https://github.com/Tom-Joad/ha-addon-claude-code`.
2. Install **Claude Code** from the section that appears.
3. Start it, open the **Claude** panel in the sidebar, and run `/login` once to
   sign in with your Claude account.

The first start downloads the Claude Code binary, which takes a minute or two.

The login is stored in `/data`, so it survives restarts and updates. You only do
it again if you remove the add-on or restore onto a fresh machine.

## What it does with your configuration

The add-on mounts the Home Assistant configuration directory at `/config` and
starts Claude there. This has two consequences:

- A `CLAUDE.md` in that directory is picked up automatically at the start of
  every session. That is the place for instructions specific to your house:
  which entities are off limits, which conventions you use, what Claude should
  ask about rather than decide.
- The add-on ships its own instructions as well, for what holds on any Home
  Assistant installation: never restart Core unprompted, never write into
  `.storage` directly, verify a change after making it. Your file is
  read after the add-on's, so where the two disagree, yours wins.

Besides `/config`, the add-on sees the other add-ons' configurations
(`/app_configs`) and `/share`, both read only. `/backup` is not mapped; backups
go through the Supervisor (`ha backups`), which this add-on may use.

The add-on also gets the Supervisor and Home Assistant APIs, and ships the `ha`
CLI, which is what makes `ha core check`, Core logs, and the WebSocket API
reachable from the session. The CLI reads the add-on's Supervisor token by
itself, so there is nothing to configure.

## Configuration

```yaml
log_level: info
cleanup_period_days: 14
claude_version: latest
resume_session: false
remote_control: disabled
remote_control_name: Home Assistant
packages: []
init_commands: []
```

### Option: `log_level`

How much the add-on writes to its own log: `debug`, `info` (the default),
`notice`, `warning`, `error` or `fatal`. Raise it to `debug` while chasing a
startup problem and set it back afterwards.

`trace` is accepted but logs at `debug`, and the log says so. At `trace` the
underlying library writes the complete add-on options into the log with every
option it reads, init commands included, and an init command may carry a
credential.

### Option: `cleanup_period_days`

How long session transcripts are kept. They accumulate at roughly 800 KB per
hour of session. On an SD card or eMMC that write load is worth limiting, which
is why the default here is lower than Claude Code's own default of 30 days.

### Option: `claude_version`

`latest`, `stable`, or an exact version such as `2.1.226`. Anything else,
including a version with a suffix such as `2.1.226-beta.1`, is reported in the
log and treated as `latest`.

Both channels are resolved to a concrete version at startup, so the add-on can
tell an up-to-date install from one that needs replacing without downloading
anything to find out. Following a channel therefore picks up new releases, and
pinning an exact version holds it there. Claude Code's own updater is switched
off in every `remote_control` mode (`DISABLE_AUTOUPDATER`), so only the add-on
changes the version, and only at start.

After an update only the build in use is kept. Each one is close to 300 MB, and
nothing else removes the one it replaced, so a handful of updates would
otherwise cost a gigabyte on storage that rarely has one to spare.

The Claude Code binary is around 300 MB and is deliberately **not** part of the
add-on image. It is downloaded into `/data` on first start and only replaced
when the version actually changes. The image stays small, updates need no
rebuild, and an add-on update does not rewrite 300 MB to the disk.

The binary comes from Anthropic (`downloads.claude.ai`). Before the add-on
switches to a newly downloaded build, it compares the build's SHA-256 with the
checksum in Anthropic's release manifest for that version and your platform. If
they differ, the build is discarded, the log shows an `ERROR` with the expected
and the actual checksum, and the add-on keeps the build it had; with none
installed it doesn't start. The checksum comes from the same host over TLS, so
it is no signature (see `SECURITY.md`), and the binary runs with the add-on's
rights. The add-on image itself is signed, but what is downloaded at start is
not part of that signature.

If the download fails, or its checksum doesn't match, while a working binary is
already present (after a slow or failed-over uplink, for instance), the add-on
logs a warning and starts with the version it has instead of refusing to come up.
The same holds for a new version that doesn't start on your machine: the add-on
goes back to the previous one and doesn't download the failed version again.
A download that stays below 100 kB/s for a minute is given up, so a slow line
delays the terminal by minutes, not hours.

### Option: `resume_session`

Off by default: after the add-on restarts, the terminal starts a new session.
Turned on, the first terminal you open after a restart continues the session
the terminal had open last. If that session is gone (see
`cleanup_period_days`) or was still empty, a new one starts.

Several tmux windows count as one terminal: the session started or resumed last
is the one that continues. Background sessions (`claude --bg`) and `claude -p`
don't count.

It only applies once per start of the add-on. If you exit Claude and open the
terminal again, you get a new session as usual.

With `remote_control: session`, Claude Code also reconnects to the Remote
Control session of that conversation. This happens when you open the terminal,
not when the add-on starts. With `remote_control: server`, the option only
affects the terminal: sessions of the service are never picked up here, and the
service resumes its own.

The add-on notes the terminal's session from the first start with a version
that has this option, so the update itself still begins a new one.

### Option: `remote_control`

Off by default. Turned on, it lets you continue a session from your phone,
tablet, or another browser through [claude.ai/code](https://claude.ai/code) or
the Claude mobile app. All traffic is outbound HTTPS; nothing listens for
incoming connections.

| Value | Behaviour |
| --- | --- |
| `disabled` | Default. The feature is off, and `DISABLE_TELEMETRY`, `DO_NOT_TRACK`, `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` and `DISABLE_GROWTHBOOK` are set. Claude Code talks to the Anthropic API and to nothing else. |
| `session` | No extra service. The terminal session connects itself, so the browser terminal, the web, and your phone all show the same session. |
| `server` | A dedicated service keeps a session available at all times, whether or not a browser terminal is open. Supports several concurrent sessions. |

The three values are one setting rather than several because Remote Control and
those environment variables are mutually exclusive: each of them disables the
feature-flag lookup that Remote Control availability depends on, and setting
both leaves you with a feature that reports itself as unavailable for no visible
reason.

Remote Control is off by default because turning it on means the session
transcript is stored on Anthropic servers for as long as the connection lasts,
so that the conversation stays in sync across your devices. Note that
`disabled` also switches off feature-flag evaluation in general, not only the
part Remote Control needs.

Requirements: a Claude Pro or Max subscription, signed in with `/login`. API keys
and long-lived tokens from `claude setup-token` cannot establish a Remote Control
session. Run `claude doctor` if something does not connect.

In `server` mode the service waits until you have signed in and starts on its
own afterwards. If the machine loses network for more than about ten minutes the
remote session times out and the process exits; the add-on restarts it, so the
connection comes back by itself.

### Option: `remote_control_name`

The name the `server` session shows up under in the session list on
claude.ai/code and in the Claude app. Sessions you open later in the same
environment carry it as a prefix, followed by a generated name such as
`Home Assistant-lucky-knuth`. Default `Home Assistant`; an empty or
blank name falls back to it. `disabled` and `session` don't use it.

The name only applies to sessions. The environment you pick on claude.ai/code
is listed under the name of the folder Remote Control runs in, `config`.

### Option: `packages` / `init_commands`

Extra Alpine packages and shell commands to run at startup. Failures in either
are logged but do not stop the add-on: a typo in an init command should not cost
you the terminal you would fix it from.

Each entry of `packages` is one package name. An entry that starts with `-` or
contains a space is skipped with a warning.

Each init command runs in its own `bash`, so an unset variable or an `exit`
ends only that command. The log names a command by its position (`init command
2 of 3`) and shows the exit code of a failing one, never the command itself, so
a credential inside it stays out of the log. What a command prints is still
logged.

The terminal opens once the init commands are done. A command that hasn't ended
after 10 minutes is stopped with a warning, and the next one runs. To start
something that keeps running, end the command with `&`.

## Tools in the image

Besides Claude Code the image carries `git`, the GitHub CLI `gh`, `jq`,
`python3` (with PyYAML), `sqlite3`, `curl`, and `ha`. Sign in to GitHub once in
the terminal with `gh auth login`; the login is kept in `/data/home` and
survives restarts and updates. For more, see the `packages` option.

## Where state is kept

Everything Claude Code owns lives on the add-on's persistent volume:

| Path | Contents |
| --- | --- |
| `/data/claude` | `CLAUDE_CONFIG_DIR`: credentials, global config, settings |
| `/data/claude/memory` | Curated memory, kept apart from the transcripts |
| `/data/claude/projects` | Session transcripts |
| `/data/claude/terminal-session` | ID of the terminal's last session, for `resume_session` |
| `/data/home` | `HOME`, including the installed binary under `.local`, `.gitconfig`, and the GitHub CLI login under `.config/gh` |

Curated memory is separated from transcripts on purpose: one is maintained, the
other is a recording you can throw away. The `autoMemoryDirectory` setting is
what puts it there.

Note that add-on backups include `/data`, and therefore include your credentials
(Claude Code's and, once you sign in, the GitHub CLI's) and your transcripts. If that is not what you want, exclude them.

The Claude Code build itself (about 330 MB, under
`/data/home/.local/share/claude/versions`) is left out of backups. After a
restore the add-on downloads it again at the first start, which needs network
access then.

## Session handling

The terminal runs inside tmux. Closing the browser tab, reloading the page, or
losing your connection does not interrupt what Claude is doing. Reopening the
panel reattaches to the same session, so a long-running task is not lost to an
accidental refresh.

If Claude exits, the pane drops to a shell in `/config` rather than dying, so
you can start it again without restarting the add-on.

A restart of the add-on ends the session. Turn on `resume_session` to have the
terminal continue it afterwards.

## Known limitations

**Selecting text in the terminal.** Claude Code captures mouse events to drive
its own selection and click handling. In a browser terminal that leaves nothing
to select: the drag is consumed by Claude Code and never reaches xterm.js, and
the copy Claude Code performs in its place goes to `pbcopy`, `xclip`, or the
tmux paste buffer. None of these reach the browser, so nothing arrives in
your clipboard either. Logging in is where this hurts first, because the OAuth
URL has to get out of the terminal somehow.

The add-on therefore sets
[`CLAUDE_CODE_DISABLE_MOUSE=1`](https://code.claude.com/docs/en/fullscreen#keep-native-text-selection),
which hands selection back to the terminal: drag with the mouse, then press
Ctrl+Shift+C, or Cmd+C on macOS. What this costs is click-to-position,
click-to-expand, and wheel scrolling inside Claude Code; PgUp and PgDn still
scroll, and tmux scrollback (`Ctrl+b` `[`) still works. For a session with
mouse capture back on, run `env -u CLAUDE_CODE_DISABLE_MOUSE claude`.

**Copy/paste on mobile browsers.** None of the above helps on a touch device.
The terminal is rendered by [xterm.js](https://xtermjs.org/) (via ttyd), which
draws text to a canvas instead of real DOM text. Touch devices can't select
canvas text the way they select a normal web page, so long-press-to-select and
the system copy/paste menu don't work reliably in Mobile Safari or Chrome. This
is an upstream limitation of xterm.js, not something specific to this add-on.
See [xterm.js#3727](https://github.com/xtermjs/xterm.js/issues/3727) and
[xterm.js#5377](https://github.com/xtermjs/xterm.js/issues/5377), both still
open with no fix. Enabling tmux mouse mode does not help either: even ttyd's
own tracker shows a selection can be made but nothing ends up on the clipboard
([ttyd#1454](https://github.com/tsl0922/ttyd/issues/1454)).

If you need to work from a phone or tablet, enable the `remote_control`
option and continue the session from the Claude mobile app or
[claude.ai/code](https://claude.ai/code) instead of the in-add-on terminal.
That is a native UI with normal text, so copy/paste behaves as expected.

## Support

Open an issue at
<https://github.com/Tom-Joad/ha-addon-claude-code/issues>.
