#!/usr/bin/env bash
# ==============================================================================
# Unit tests for the helpers in claude-code/rootfs/usr/lib/claude-addon/common.sh
# that need no Supervisor and no image: version parsing and the settings file.
#
# Usage: tools/dev/unit-test.sh
# ==============================================================================
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."

# shellcheck source=../../claude-code/rootfs/usr/lib/claude-addon/common.sh
source claude-code/rootfs/usr/lib/claude-addon/common.sh

WORK=$(mktemp -d)
trap 'rm -rf "${WORK}"' EXIT
failures=0

check() {
    local name="${1}" expected="${2}" actual="${3}"
    if [[ "${expected}" == "${actual}" ]]; then
        echo "ok: ${name}"
    else
        echo "FAIL: ${name}: expected '${expected}', got '${actual}'" >&2
        failures=$((failures + 1))
    fi
}

# parse_channel_version: only a plain X.Y.Z, optionally with a line ending.
channel() { parse_channel_version "${1}" 2>/dev/null || printf 'FAILED'; }
check 'channel: plain version' '2.1.230' "$(channel '2.1.230')"
check 'channel: trailing newline' '2.1.230' "$(channel $'2.1.230\n')"
check 'channel: CRLF' '2.1.230' "$(channel $'2.1.230\r\n')"
check 'channel: CR only' '2.1.230' "$(channel $'2.1.230\r')"
check 'channel: text after the version' 'FAILED' "$(channel '2.1.230 beta')"
check 'channel: suffix' 'FAILED' "$(channel '2.1.230-beta.1')"
check 'channel: second line' 'FAILED' "$(channel $'2.1.230\n2.1.231')"
check 'channel: html error page' 'FAILED' "$(channel '<html>404</html>')"
check 'channel: empty' 'FAILED' "$(channel '')"

# read_settings_json: empty means {}, anything but an object fails.
settings() {
    printf '%s' "${1}" > "${WORK}/settings.json"
    read_settings_json "${WORK}/settings.json" 2>/dev/null || printf 'FAILED'
}
check 'settings: empty file' '{}' "$(settings '')"
check 'settings: whitespace only' '{}' "$(settings $' \n\t\n')"
check 'settings: object' '{"a":1}' "$(settings '{ "a": 1 }')"
check 'settings: array' 'FAILED' "$(settings '[1]')"
check 'settings: string' 'FAILED' "$(settings '"x"')"
check 'settings: null' 'FAILED' "$(settings 'null')"
check 'settings: truncated' 'FAILED' "$(settings '{"a": ')"
check 'settings: missing file' 'FAILED' \
    "$(read_settings_json "${WORK}/none.json" 2>/dev/null || printf 'FAILED')"

# with_session_start_hook: the add-on's hook is there once, the user's stay.
hooks() { printf '%s' "${1}" | with_session_start_hook 'ours check' | jq -c '.hooks'; }
own='{"hooks":[{"type":"command","command":"ours check"}]}'
mine='{"matcher":"startup","hooks":[{"type":"command","command":"mine"}]}'
check 'hooks: added to empty settings' "{\"SessionStart\":[${own}]}" "$(hooks '{}')"
check 'hooks: not added twice' "{\"SessionStart\":[${own}]}" "$(hooks "{\"hooks\":{\"SessionStart\":[${own}]}}")"
check 'hooks: own entry kept' "{\"SessionStart\":[${mine},${own}]}" \
    "$(hooks "{\"hooks\":{\"SessionStart\":[${own},${mine}]}}")"
check 'hooks: own hook in the same entry kept' "{\"SessionStart\":[${mine},${own}]}" \
    "$(hooks '{"hooks":{"SessionStart":[{"matcher":"startup","hooks":[{"type":"command","command":"ours check"},{"type":"command","command":"mine"}]}]}}')"
check 'hooks: claude-persist removed' "{\"SessionStart\":[${own}]}" \
    "$(hooks '{"hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"/x/claude-persist run"}]}]}}')"
check 'hooks: other events untouched' "{\"Stop\":[${mine}],\"SessionStart\":[${own}]}" \
    "$(hooks "{\"hooks\":{\"Stop\":[${mine}]}}")"

check 'hooks: several own hooks, not added twice' \
    '{"SessionStart":[{"hooks":[{"type":"command","command":"a"},{"type":"command","command":"b"}]}]}' \
    "$(printf '{}' | with_session_start_hook a b | with_session_start_hook a b | jq -c .hooks)"

# record_terminal_session / start_terminal_claude: only the terminal's own
# session is noted, resumed once per start, and replaced when it is gone. The
# fake claude logs its arguments, exits with FAKE_STATUS when resumed, and runs
# the hook first unless the session is "gone".
SID=11111111-1111-4111-8111-111111111111
NEW=22222222-2222-4222-8222-222222222222
mkdir -p "${WORK}/fake" "${WORK}/run" "${WORK}/term"
cat > "${WORK}/fake/claude" <<'FAKE'
#!/usr/bin/env bash
echo "claude $*" >> "${CALLS}"
source claude-code/rootfs/usr/lib/claude-addon/common.sh
export CLAUDE_CODE_ENTRYPOINT=cli
if [[ "${1:-}" == --resume ]]; then
    [[ "${FAKE_GONE:-}" != 1 ]] || exit 1
    printf '{"session_id":"%s"}' "$2" | record_terminal_session
    exit "${FAKE_STATUS:-0}"
fi
printf '{"session_id":"%s"}' "${NEW}" | record_terminal_session
FAKE
chmod +x "${WORK}/fake/claude"
record() { # <terminal> <entrypoint> <input>; prints what is noted afterwards
    rm -f "${WORK}/term/terminal-session"
    printf '%s' "${3}" | CLAUDE_CONFIG_DIR="${WORK}/term" ADDON_RUN_DIR="${WORK}/run" \
        CLAUDE_ADDON_TERMINAL="${1}" CLAUDE_CODE_ENTRYPOINT="${2}" record_terminal_session
    cat "${WORK}/term/terminal-session" 2>/dev/null || printf 'none'
}
check 'record: the terminal' "${SID}" "$(record 1 cli "{\"session_id\":\"${SID}\"}")"
check 'record: not the service' 'none' "$(record '' cli "{\"session_id\":\"${SID}\"}")"
check 'record: not claude -p' 'none' "$(record 1 sdk-cli "{\"session_id\":\"${SID}\"}")"
check 'record: not a background session' 'none' \
    "$(CLAUDE_JOB_DIR=/x record 1 cli "{\"session_id\":\"${SID}\"}")"
check 'record: not an unattended session' 'none' \
    "$(CLAUDE_CODE_SESSION_ATTENDED=0 record 1 cli "{\"session_id\":\"${SID}\"}")"
check 'record: not an ID' 'none' "$(record 1 cli '{"session_id":"--help"}')"
check 'record: not JSON' 'none' "$(record 1 cli 'x')"

terminal() { # <resume on: 1> <noted id> [args]; prints the calls and the noted ID
    local resume="${1}" noted="${2}"
    shift 2
    rm -f "${WORK}/run/resume" "${WORK}/run/terminal-started" "${WORK}/calls" "${WORK}/term/terminal-session"
    [[ "${resume}" != 1 ]] || : > "${WORK}/run/resume"
    [[ -z "${noted}" ]] || printf '%s\n' "${noted}" > "${WORK}/term/terminal-session"
    terminal_again "$@"
}
terminal_again() {
    (
        export PATH="${WORK}/fake:${PATH}" CALLS="${WORK}/calls" NEW CLAUDE_ADDON_TERMINAL=1 \
            CLAUDE_CONFIG_DIR="${WORK}/term" ADDON_RUN_DIR="${WORK}/run"
        start_terminal_claude "$@" > /dev/null
    ) || true
    printf '%s|' "$(paste -sd, "${WORK}/calls")"
    cat "${WORK}/term/terminal-session"
}
check 'terminal: option off' "claude |${NEW}" "$(terminal 0 "${SID}")"
check 'terminal: resumes the noted session' "claude --resume ${SID}|${SID}" "$(terminal 1 "${SID}")"
check 'terminal: the next one starts fresh' "claude --resume ${SID},claude |${NEW}" "$(terminal_again)"
check 'terminal: nothing noted yet' "claude |${NEW}" "$(terminal 1 '')"
check 'terminal: noted ID is garbage' "claude |${NEW}" "$(terminal 1 '--help')"
check 'terminal: session is gone' "claude --resume ${SID},claude |${NEW}" "$(FAKE_GONE=1 terminal 1 "${SID}")"
check 'terminal: a resumed session that ends with an error' "claude --resume ${SID}|${SID}" \
    "$(FAKE_STATUS=1 terminal 1 "${SID}")"

# claude_platform: the manifest's platform names, as the official installer picks them.
check 'platform: x86_64 musl' 'linux-x64-musl' "$(claude_platform x86_64 musl)"
check 'platform: aarch64 musl' 'linux-arm64-musl' "$(claude_platform aarch64 musl)"
check 'platform: x86_64 glibc' 'linux-x64' "$(claude_platform x86_64 glibc)"
check 'platform: arm64 glibc' 'linux-arm64' "$(claude_platform arm64 glibc)"
check 'platform: unknown machine' 'FAILED' "$(claude_platform riscv64 musl 2>/dev/null || printf 'FAILED')"

# manifest_checksum: a valid SHA-256 for the platform, nothing else.
sum64=$(printf 'a%.0s' $(seq 1 64))
manifest="{\"version\":\"9.9.9\",\"platforms\":{\"linux-x64-musl\":{\"checksum\":\"${sum64}\",\"size\":3},
  \"linux-arm64-musl\":{\"checksum\":\"too-short\"}}}"
mchecksum() { manifest_checksum "${1}" "${2}" 2>/dev/null || printf 'FAILED'; }
check 'manifest: checksum of the platform' "${sum64}" "$(mchecksum "${manifest}" linux-x64-musl)"
check 'manifest: platform missing' 'FAILED' "$(mchecksum "${manifest}" linux-x64)"
check 'manifest: malformed checksum' 'FAILED' "$(mchecksum "${manifest}" linux-arm64-musl)"
check 'manifest: not JSON' 'FAILED' "$(mchecksum '<html>404</html>' linux-x64-musl)"
check 'manifest: empty' 'FAILED' "$(mchecksum '' linux-x64-musl)"

# download_verified_binary / activate_claude_binary against a fake release
# tree read through file:// URLs: 1.0.0 matches its manifest, 2.0.0 lists a
# different checksum, 3.0.0 has no manifest, 4.0.0 has no entry for the platform.
REL="${WORK}/releases"
mkdir -p "${REL}"/{1.0.0,2.0.0,4.0.0}/linux-x64-musl
for v in 1.0.0 2.0.0 4.0.0; do printf 'fake claude %s\n' "${v}" > "${REL}/${v}/linux-x64-musl/claude"; done
good=$(sha256sum "${REL}/1.0.0/linux-x64-musl/claude" | cut -d' ' -f1)
printf '{"platforms":{"linux-x64-musl":{"checksum":"%s"}}}' "${good}" > "${REL}/1.0.0/manifest.json"
printf '{"platforms":{"linux-x64-musl":{"checksum":"%s"}}}' "${sum64}" > "${REL}/2.0.0/manifest.json"
printf '{"platforms":{"linux-x64":{"checksum":"%s"}}}' "${good}" > "${REL}/4.0.0/manifest.json"

verify() {
    local code=0
    rm -f "${WORK}/dl"
    download_verified_binary "file://${REL}" "${1}" linux-x64-musl "${WORK}/dl" || code=$?
    printf '%s' "${code}"
}
check 'download: matching checksum' '0' "$(verify 1.0.0)"
download_verified_binary "file://${REL}" 1.0.0 linux-x64-musl "${WORK}/dl"
check 'download: matching binary is kept' 'fake claude 1.0.0' "$(< "${WORK}/dl")"
code=0
download_verified_binary "file://${REL}" 2.0.0 linux-x64-musl "${WORK}/dl" || code=$?
check 'download: mismatch is refused' '3' "${code}"
check 'download: mismatch reports expected' "${sum64}" "${CLAUDE_EXPECTED_SHA256}"
check 'download: mismatch reports actual' \
    "$(sha256sum "${REL}/2.0.0/linux-x64-musl/claude" | cut -d' ' -f1)" "${CLAUDE_ACTUAL_SHA256}"
check 'download: mismatching binary is deleted' 'gone' "$([[ -e "${WORK}/dl" ]] || printf gone)"
check 'download: no manifest' '1' "$(verify 3.0.0)"
check 'download: platform not in manifest' '2' "$(verify 4.0.0)"
check 'download: no leftover after failures' 'gone' "$([[ -e "${WORK}/dl" ]] || printf gone)"

# activate_claude_binary: a verified binary becomes the launcher's target and
# a previous build stays until pruned.
VERS="${WORK}/share/versions"
LAUNCH="${WORK}/bin/claude"
mkdir -p "${VERS}"
printf 'old\n' > "${VERS}/0.9.0"
mkdir -p "${WORK}/bin" && ln -s "${VERS}/0.9.0" "${LAUNCH}"
download_verified_binary "file://${REL}" 1.0.0 linux-x64-musl "${VERS}/.download-1.0.0"
activate_claude_binary "${VERS}/.download-1.0.0" 1.0.0 "${VERS}" "${LAUNCH}"
check 'activate: launcher points at the new build' "${VERS}/1.0.0" "$(readlink "${LAUNCH}")"
check 'activate: new build is executable' 'yes' "$([[ -x "${VERS}/1.0.0" ]] && printf yes)"
check 'activate: previous build is kept' 'old' "$(< "${VERS}/0.9.0")"
point_launcher "${VERS}/0.9.0" "${LAUNCH}"
check 'launcher: back to the previous build' "${VERS}/0.9.0" "$(readlink "${LAUNCH}")"
check 'activate: no download file left' 'gone' "$([[ -e "${VERS}/.download-1.0.0" ]] || printf gone)"

# claude-memory-baseline: silent without a baseline, reports drift without
# failing the session start, refuses an empty baseline.
baseline() {
    local code=0 out
    out=$(LC_ALL=C CLAUDE_CONFIG_DIR="${WORK}/cfg" bash claude-code/rootfs/usr/bin/claude-memory-baseline "$@" 2>&1) \
        || code=$?
    printf '%s|%s' "${code}" "${out}"
}
baseline_code() { local out; out=$(baseline "$@"); printf '%s' "${out%%|*}"; }
check 'baseline: no argument' '2' "$(baseline_code)"
check 'baseline: unknown command' '2' "$(baseline_code verify)"
check 'baseline: check without anything' '0|' "$(baseline check)"
check 'baseline: update without a memory dir' '1' "$(baseline_code update)"
mkdir -p "${WORK}/cfg/memory/sub"
check 'baseline: update of an empty memory dir is refused' '1' "$(baseline_code update)"
check 'baseline: nothing written for an empty memory dir' 'none' \
    "$([[ -e "${WORK}/cfg/memory-baseline.sha256" ]] || printf none)"
printf 'one\n' > "${WORK}/cfg/memory/a.md"
printf 'two\n' > "${WORK}/cfg/memory/sub/b.md"
check 'baseline: update' '0|Baseline updated: 2 file(s) in '"${WORK}/cfg/memory" "$(baseline update)"
check 'baseline: check, unchanged' '0|' "$(baseline check)"
printf 'changed\n' > "${WORK}/cfg/memory/a.md"
rm "${WORK}/cfg/memory/sub/b.md"
out=$(baseline check)
check 'baseline: drift does not fail the session start' '0' "${out%%|*}"
check 'baseline: drift names the changed file' 'yes' "$(grep -q '^./a.md: FAILED$' <<<"${out}" && printf yes)"
check 'baseline: drift names the missing file' 'yes' "$(grep -q 'sub/b.md' <<<"${out}" && printf yes)"
: > "${WORK}/cfg/memory-baseline.sha256"
check 'baseline: an empty baseline is no mismatch' '0|' "$(baseline check)"

# Folder mappings in config.yaml: /config writable, the add-on configurations
# and /share read only, /backup not at all.
mapping() { yq -r ".map[] | select(.type == \"${1}\") | .read_only" claude-code/config.yaml; }
check 'map: /config writable' 'false' "$(mapping homeassistant_config)"
check 'map: add-on configurations read only' 'true' "$(mapping all_app_configs)"
check 'map: /share read only' 'true' "$(mapping share)"
check 'map: no /backup' '' "$(mapping backup)"
check 'map: nothing else' '3' "$(yq -r '.map | length' claude-code/config.yaml)"

check 'labels: Dockerfile description matches config.yaml' \
    "ADDON_DESCRIPTION=\"$(yq -r '.description' claude-code/config.yaml)\"" \
    "$(grep -oP '^ARG \KADDON_DESCRIPTION=.*' claude-code/Dockerfile)"

# backup_exclude in config.yaml: the Supervisor matches each pattern against
# the full path with PurePath.match. The builds and half-done downloads are
# left out, the launcher and everything else is kept.
mapfile -t excludes < <(yq -r '.backup_exclude[]' claude-code/config.yaml)
excluded() {
    python3 -c 'import sys, pathlib
p = pathlib.PurePath("/data/addons/data/abcd_claude-code/" + sys.argv[1])
sys.exit(0 if any(p.match(e) for e in sys.argv[2:]) else 1)' "${1}" "${excludes[@]}" && printf yes || printf no
}
check 'backup: build excluded' 'yes' "$(excluded home/.local/share/claude/versions/2.1.230)"
check 'backup: partial download excluded' 'yes' "$(excluded home/.local/share/claude/versions/.download-2.1.230)"
check 'backup: launcher kept' 'no' "$(excluded home/.local/bin/claude)"
check 'backup: credentials kept' 'no' "$(excluded claude/.credentials.json)"
check 'backup: memory kept' 'no' "$(excluded claude/memory/versions/x.md)"
check 'backup: home kept' 'no' "$(excluded home/.bash_history)"


# filter_remote_control_output: one block per change, not per redraw.
rc_output() {
    local up=$'\e[7A\e[J' dim=$'\e[2m' off=$'\e[22m'
    local link=$'\e]8;;https://claude.ai/code/session_x\e\\Attached\e]8;;\e\\'
    printf '%s\n' "·|· Connecting · config"
    printf '%s\n' $'\e[1A\e[J'"·✔︎· Connected · config" \
        "    ${dim}Capacity: 0/32 · New sessions${off}" '' 'Continue at https://claude.ai/code?environment=env_x' \
        "${dim}space to show QR code${off}"
    printf '%s\n' "${up}·✔︎· Connected · config" \
        "    ${dim}Capacity: 0/32 · New sessions${off}" '' 'Continue at https://claude.ai/code?environment=env_x' \
        "${dim}space to show QR code${off}"
    printf '%s\n' "${up}[12:00:00] Session started"
    printf '%s\n' "${up}·✔︎· Connected · config" \
        "    ${dim}Capacity: 1/32 · New sessions${off}" "    ${link}" '' \
        'Continue at https://claude.ai/code?environment=env_x' "${dim}space to show QR code${off}"
    printf '%s\n' "${up}·✔︎· Reconnecting · retrying in 3s"
    printf '%s\n' "${up}·/· Reconnecting · retrying in 2s"
}
expected_rc=$'·|· Connecting · config
·✔︎· Connected · config
    Capacity: 0/32 · New sessions
Continue at https://claude.ai/code?environment=env_x
[12:00:00] Session started
·✔︎· Connected · config
    Capacity: 1/32 · New sessions
    Attached https://claude.ai/code/session_x
Continue at https://claude.ai/code?environment=env_x
·✔︎· Reconnecting · retrying in 3s'
check 'remote control output: redraws collapse to changes' "${expected_rc}" \
    "$(rc_output | filter_remote_control_output)"

# Every service of the add-on starts after init-log-level, which lowers trace
# to debug before anything reads the options (s6 dependencies, transitively).
S6=claude-code/rootfs/etc/s6-overlay/s6-rc.d
after_log_level() {
    local service="${1}" dep
    [[ ${service} == init-log-level ]] && return 0
    for dep in "${S6}/${service}"/dependencies.d/*; do
        [[ -e ${dep} ]] || continue
        after_log_level "$(basename "${dep}")" && return 0
    done
    return 1
}
for service_dir in "${S6}"/*/; do
    service=$(basename "${service_dir}")
    [[ ${service} == init-log-level ]] && continue
    check "s6: ${service} starts after init-log-level" 'yes' \
        "$(after_log_level "${service}" && printf yes)"
done

(( failures == 0 )) || exit 1
echo "OK"
