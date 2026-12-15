#!/usr/bin/env bash
set -euo pipefail

device="${GLATX_DEVICE:-/dev/ttyACM0}"
command_name=""
assume_yes=0
force_duration=""

usage() {
    cat <<'EOF'
Usage: gl-atx [--device PATH] [--yes] status|serial|power|power-force MS|reset

  status  Read the target PC's power state
  serial  Read the board serial number
  power   Send a short power-button press
  power-force MS
          Send a long power-button press for MS milliseconds (1-60000)
  reset   Send a reset-button press

Power, power-force, and reset actions ask for confirmation unless --yes is supplied.
Set GLATX_DEVICE to use a different serial device.
EOF
}

fail() {
    printf 'gl-atx: %s\n' "$*" >&2
    exit 1
}

while (($#)); do
    case "$1" in
        --device)
            (($# >= 2)) || fail "--device requires a path"
            device="$2"
            shift 2
            ;;
        --yes)
            assume_yes=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        status|serial|power|reset)
            [[ -z "$command_name" ]] || fail "choose one command"
            command_name="$1"
            shift
            ;;
        power-force)
            [[ -z "$command_name" ]] || fail "choose one command"
            (($# >= 2)) || fail "power-force requires a duration in milliseconds"
            command_name="$1"
            force_duration="$2"
            shift 2
            ;;
        *)
            fail "unknown argument: $1"
            ;;
    esac
done

[[ -n "$command_name" ]] || { usage >&2; exit 2; }

if [[ "$command_name" == "power-force" ]]; then
    [[ "$force_duration" =~ ^[0-9]{1,5}$ ]] || fail "power-force duration must be an integer from 1 to 60000 milliseconds"
    ((10#$force_duration >= 1 && 10#$force_duration <= 60000)) || fail "power-force duration must be an integer from 1 to 60000 milliseconds"
fi

if [[ ! -e "$device" ]]; then
    fail "serial device not found: $device"
fi

if ! stty -F "$device" 115200 raw -echo -ixon -ixoff -hupcl 2>/dev/null; then
    fail "could not configure $device; check that it is a serial device and you have permission"
fi

if ! { exec 3<> "$device"; } 2>/dev/null; then
    fail "cannot open $device; check permissions (the device is owned by root:dialout)"
fi

send_command() {
    local request="$1"
    local wants_payload="${2:-0}"
    local expected="RCV: ${request%% *}"
    local line=""
    local got_ack=0

    printf '%s\n' "$request" >&3 || fail "write to $device failed"
    while IFS= read -r -t 2 -u 3 line; do
        line="${line%$'\r'}"
        if [[ "$line" == "$expected" ]]; then
            got_ack=1
            break
        fi
    done
    ((got_ack)) || fail "no response to $request from $device"

    if ((wants_payload)); then
        line=""
        IFS= read -r -t 2 -u 3 line || fail "timed out waiting for $request result"
        REPLY="${line%$'\r'}"
    fi
}

confirm_action() {
    local description="$1"
    local answer

    ((assume_yes)) && return
    [[ -t 0 ]] || fail "$description requires confirmation; rerun with --yes"
    read -r -p "$description? [y/N] " answer
    case "$answer" in
        y|Y|yes|YES) ;;
        *) printf 'Cancelled.\n'; exit 1 ;;
    esac
}

case "$command_name" in
    status)
        send_command "GET_POWER_STATE" 1
        case "$REPLY" in
            0) printf 'Power state: off\n' ;;
            1) printf 'Power state: on\n' ;;
            2) printf 'Power state: sleep\n' ;;
            *) fail "unexpected power-state response: $REPLY" ;;
        esac
        ;;
    serial)
        send_command "GET_SN" 1
        printf 'Board serial: %s\n' "$REPLY"
        ;;
    power)
        confirm_action "Send a short power-button press"
        send_command "POWER_SW"
        printf 'Power-button press sent.\n'
        ;;
    power-force)
        confirm_action "Send a ${force_duration} ms power-button press"
        send_command "POWER_SW_FORCE $((10#$force_duration))"
        printf 'Long power-button press sent (%s ms).\n' "$((10#$force_duration))"
        ;;
    reset)
        confirm_action "Send a reset-button press"
        send_command "POWER_RESET"
        printf 'Reset-button press sent.\n'
        ;;
esac
