# shellcheck shell=bash
# ==============================================================================
# Home Assistant Add-on: Claude Code
# Helpers shared between the stage-2 hook and the init service
# ==============================================================================

# The Remote Control mode is read from two separate processes: the stage-2 hook,
# which decides whether the service exists at all, and the init service, which
# writes the settings that go with it. If those two ever reach different
# conclusions the add-on lands in a state that no option describes -- the
# service missing while the logs and settings say it is running. Reading it
# through one function keeps them in step, and pins down what happens when the
# value cannot be read at all: fall back to the documented default instead of to
# an empty string, which matches neither branch.
#
# That default is 'disabled', which is also the safer direction to fail in: a
# configuration the add-on could not read must not end up opening a connection
# the user never asked for.
remote_control_mode() {
    local mode
    mode=$(bashio::config 'remote_control' 'disabled')

    if [[ ! "${mode}" =~ ^(disabled|session|server)$ ]]; then
        bashio::log.warning \
            "Could not read a valid remote_control value (got '${mode}')," \
            "assuming 'disabled'."
        mode="disabled"
    fi

    printf '%s' "${mode}"
}

# Both the version the add-on wants and the one it finds installed are compared
# as plain strings, so both have to be cut the same way: exactly X.Y.Z. A suffix
# such as -beta.1 or a stray "\r" on one side only means the two never match,
# and every start reinstalls roughly 300 MB.
readonly VERSION_PATTERN='^[0-9]+\.[0-9]+\.[0-9]+$'

# Prints the version a release channel answered with, or fails when the answer
# is anything other than a plain X.Y.Z (plus a line ending).
parse_channel_version() {
    local answer="${1}"

    answer="${answer%$'\n'}"
    answer="${answer%$'\r'}"
    [[ "${answer}" =~ ${VERSION_PATTERN} ]] || return 1

    printf '%s' "${answer}"
}

# Prints the settings file's content as one compact JSON object. A file without
# content (a full disk or a power cut can leave one) counts as {}; anything that
# is not a JSON object fails. Without the check "jq ." accepts an empty file and
# prints nothing, and every later step then writes an empty file back.
read_settings_json() {
    local file="${1}" content

    content=$(<"${file}") || return 1
    if [[ -z "${content//[[:space:]]/}" ]]; then
        printf '{}'
        return 0
    fi

    printf '%s' "${content}" | jq -ec 'select(type == "object")'
}

# Reads settings.json and prints it with the add-on's SessionStart hooks (one
# argument each) as the last entry. Only the add-on's own hooks (and
# claude-persist, which an earlier setup used) are taken out first: other hooks
# of the same entry stay.
with_session_start_hook() {
    jq -c '
        $ARGS.positional as $own
        | def ours: (.command? // "") | tostring
            | IN($own[]) or contains("claude-persist");
        .hooks.SessionStart = (
            [ (.hooks.SessionStart // [])[]
              | if any(.hooks[]?; ours)
                then .hooks |= map(select(ours | not)) | select(.hooks | length > 0)
                else . end
            ]
            + [ { hooks: [ $own[] | { type: "command", command: . } ] } ]
        )' --args "$@"
}

# -------------------------------------------------------- terminal session
#
# Which conversation the terminal continues after a restart (resume_session).
# "claude --continue" would take the most recent one in /config, and in server
# mode the Remote Control service works in that directory too. So a
# SessionStart hook (claude-session-record) notes the ID of each conversation
# the terminal opens, and only that one is resumed.

readonly SESSION_ID_PATTERN='^[0-9a-fA-F-]{36}$'

# In /data, so it survives the restart.
terminal_session_file() {
    printf '%s/terminal-session' "${CLAUDE_CONFIG_DIR:-/data/claude}"
}

# In /run, so it only holds for this start of the add-on. ADDON_RUN_DIR exists
# for the test suite.
addon_run_dir() {
    printf '%s' "${ADDON_RUN_DIR:-/run/claude-addon}"
}

# Reads a SessionStart hook's input and notes the session, if it is an
# interactive one in the terminal: the service's sessions lack
# TTYD (set by the ttyd service for every tmux window), a "claude -p" has another
# entry point, and a background session ("claude --bg") has a job directory
# and nobody attending it.
record_terminal_session() {
    local id file

    [[ "${TTYD:-}" == 1 && "${CLAUDE_CODE_ENTRYPOINT:-}" == cli ]] || return 0
    [[ -z "${CLAUDE_JOB_DIR:-}" && "${CLAUDE_CODE_SESSION_ATTENDED:-1}" != 0 ]] || return 0
    id=$(jq -r '.session_id // empty' 2>/dev/null) || return 0
    [[ "${id}" =~ ${SESSION_ID_PATTERN} ]] || return 0

    # Tells start_terminal_claude that Claude Code got as far as a session.
    : > "$(addon_run_dir)/terminal-started" || true

    # Also runs on resume and compaction, where the ID stays: no write then.
    file=$(terminal_session_file)
    [[ "$(cat "${file}" 2>/dev/null)" != "${id}" ]] || return 0
    printf '%s\n' "${id}" > "${file}.tmp" && mv -f "${file}.tmp" "${file}"
}

# Starts Claude in the terminal. The init service leaves a "resume" file when
# resume_session is on; it is used up by the first terminal, so closing that
# one and opening another starts a new conversation as usual.
start_terminal_claude() {
    local id='' run status=0
    run=$(addon_run_dir)

    if [[ $# -eq 0 && -e "${run}/resume" ]]; then
        rm -f "${run}/resume"
        id=$(cat "$(terminal_session_file)" 2>/dev/null) || id=''
    fi

    if [[ "${id}" =~ ${SESSION_ID_PATTERN} ]]; then
        rm -f "${run}/terminal-started"
        claude --resume "${id}" || status=$?
        # The conversation can be gone (cleanup_period_days) or empty; Claude
        # Code then exits before any session starts. The exit code alone does
        # not say so: a session that ran for hours can end with an error too.
        if (( status == 0 )) || [[ -e "${run}/terminal-started" ]]; then
            return "${status}"
        fi
        echo 'The last session could not be resumed; starting a new one.'
    fi

    claude "$@"
}

# ------------------------------------------------------- Claude Code download
#
# Anthropic publishes every release as
#   <releases>/<version>/manifest.json            (platforms.<platform>.checksum)
#   <releases>/<version>/<platform>/claude        (the binary)
# and its own installer (claude.ai/install.sh) checks the binary against that
# SHA-256 before it uses it. The add-on does the same, so a binary that does
# not match the manifest is never switched to.
#
# This only moves the trust to the manifest's host: the checksum is fetched
# from the same place as the binary, over TLS. It catches a corrupt or
# truncated download and a binary that was replaced without its manifest; it
# is not a signature.

# Prints the manifest platform name for a machine (uname -m) and a libc
# ("musl" or "glibc"), as the official installer names them.
claude_platform() {
    local machine="${1}" libc="${2}" arch

    case "${machine}" in
        x86_64 | amd64) arch="x64" ;;
        aarch64 | arm64) arch="arm64" ;;
        *) return 1 ;;
    esac

    if [[ "${libc}" == "musl" ]]; then
        printf 'linux-%s-musl' "${arch}"
    else
        printf 'linux-%s' "${arch}"
    fi
}

# Same musl test as the official installer.
detect_libc() {
    if [[ -f /lib/libc.musl-x86_64.so.1 || -f /lib/libc.musl-aarch64.so.1 ]] \
        || ldd /bin/ls 2>&1 | grep -q musl; then
        printf 'musl'
    else
        printf 'glibc'
    fi
}

# Prints the SHA-256 the manifest lists for a platform; fails unless it is 64
# lower-case hex digits (a missing platform, an error page, a changed format).
manifest_checksum() {
    local manifest="${1}" platform="${2}" checksum

    checksum=$(printf '%s' "${manifest}" \
        | jq -er --arg platform "${platform}" '.platforms[$platform].checksum // empty' \
            2>/dev/null) || return 1
    [[ "${checksum}" =~ ^[a-f0-9]{64}$ ]] || return 1

    printf '%s' "${checksum}"
}

# Downloads one release's binary to <destination> and checks it against the
# manifest. On failure nothing is left at <destination>.
#
#   download_verified_binary <releases-url> <version> <platform> <destination>
#
# Returns 0 when the binary matches the manifest, 1 when a download failed,
# 2 when the manifest has no valid checksum for the platform, 3 when the
# checksum differs (CLAUDE_EXPECTED_SHA256 and CLAUDE_ACTUAL_SHA256 are set
# for the caller to log).
download_verified_binary() {
    local base="${1}" version="${2}" platform="${3}" destination="${4}"
    local manifest

    CLAUDE_EXPECTED_SHA256=""
    CLAUDE_ACTUAL_SHA256=""

    manifest=$(curl -fsSL --retry 3 --retry-delay 5 --max-time 60 \
        "${base}/${version}/manifest.json" 2>/dev/null) || return 1
    CLAUDE_EXPECTED_SHA256=$(manifest_checksum "${manifest}" "${platform}") || return 2

    # The terminal waits for this. Below 100 kB/s the build can't arrive within
    # the 30 minutes anyway, so such a line is given up after a minute, and no
    # further attempt starts once five minutes are over: without both, a slow
    # line held the terminal back for four times 30 minutes.
    if ! curl -fsSL --retry 3 --retry-delay 5 --retry-max-time 300 --max-time 1800 \
        --speed-limit 100000 --speed-time 60 \
        -o "${destination}" "${base}/${version}/${platform}/claude" 2>/dev/null; then
        rm -f "${destination}"
        return 1
    fi

    CLAUDE_ACTUAL_SHA256=$(sha256sum "${destination}" | cut -d' ' -f1)
    if [[ "${CLAUDE_ACTUAL_SHA256}" != "${CLAUDE_EXPECTED_SHA256}" ]]; then
        rm -f "${destination}"
        return 3
    fi

    return 0
}

# Makes a verified binary the one the launcher runs: moved into the versions
# directory (the same filesystem, so the move is atomic), then the launcher
# symlink is replaced in one step. The previous build stays untouched until
# the caller prunes it.
#
#   activate_claude_binary <binary> <version> <versions-dir> <launcher>
activate_claude_binary() {
    local binary="${1}" version="${2}" versions_dir="${3}" launcher="${4}"

    mkdir -p "$(dirname "${launcher}")" || return 1
    chmod 755 "${binary}" || return 1
    mv -f "${binary}" "${versions_dir}/${version}" || return 1
    point_launcher "${versions_dir}/${version}" "${launcher}"
}

# Points the launcher at an installed build, in one step.
point_launcher() {
    local build="${1}" launcher="${2}"

    ln -sfn "${build}" "${launcher}.new" || return 1
    mv -fT "${launcher}.new" "${launcher}"
}

# claude remote-control redraws its status block about once a second (cursor
# up, clear, print again) whether or not its output is a terminal. In the
# add-on log every redraw became a new copy of the block: some fifty lines a
# minute that said nothing new. This reads that output, removes the escape
# sequences and the keyboard hints (nobody can press a key here), and prints a
# block only when its content differs from the one printed before it.
# Timestamped event lines ("[12:00:00] Session started ...") pass through as
# they come. A block is complete at the next redraw, or once the output has
# been quiet for a second.
filter_remote_control_output() {
    local line='' pending='' block='' printed='' key status
    local -r redraw=$'\e\\[[0-9]*A\e\\[J'
    local -r link=$'^(.*)\e\\]8;;([^\e\a]+)(\e\\\\|\a)([^\e]*)\e\\]8;;(\e\\\\|\a)(.*)$'
    local -r csi=$'\e\\[[0-9;?]*[A-Za-z]'

    flush_block() {
        [[ -n "${block}" ]] || return 0
        # The first line carries a spinner and, while reconnecting, running
        # timers; neither is a change worth a new block.
        local first="${block%%$'\n'*}"
        first="${first#*[[:space:]]}"
        key="${first//[0-9]/}"$'\n'"${block#*$'\n'}"
        if [[ "${key}" != "${printed}" ]]; then
            printf '%s' "${block}"
            printed="${key}"
        fi
        block=''
    }

    while :; do
        if IFS= read -r -t 1 line; then
            status=0
        else
            status=$?
        fi

        if (( status > 128 )); then
            # Timed out; keep a partial line for the next read.
            pending+="${line}"
            flush_block
            continue
        fi
        line="${pending}${line}"
        pending=''
        if (( status != 0 )) && [[ -z "${line}" ]]; then
            flush_block
            return 0
        fi

        if [[ "${line}" =~ ${redraw} ]]; then
            flush_block
            while [[ "${line}" =~ ${redraw} ]]; do
                line="${line/"${BASH_REMATCH[0]}"/}"
            done
        fi
        # Hyperlinks become "text URL", so the session link stays in the log.
        while [[ "${line}" =~ ${link} ]]; do
            line="${BASH_REMATCH[1]}${BASH_REMATCH[4]} ${BASH_REMATCH[2]}${BASH_REMATCH[6]}"
        done
        while [[ "${line}" =~ ${csi} ]]; do
            line="${line/"${BASH_REMATCH[0]}"/}"
        done
        line="${line//$'\r'/}"
        line="${line%"${line##*[![:space:]]}"}"

        if [[ -z "${line}" || "${line}" =~ ^space\ to\ (show|hide)\ QR\ code ]]; then
            :
        elif [[ "${line}" =~ ^\[[0-9]{2}:[0-9]{2}:[0-9]{2}\] ]]; then
            flush_block
            printf '%s\n' "${line}"
        else
            block+="${line}"$'\n'
        fi

        if (( status != 0 )); then
            flush_block
            return 0
        fi
    done
}
