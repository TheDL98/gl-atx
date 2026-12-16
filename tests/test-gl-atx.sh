#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tool="$root/gl-atx"

fail() {
    printf 'not ok - %s\n' "$*" >&2
    exit 1
}

bash -n "$tool" || fail "script has invalid Bash syntax"

grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' < <("$tool" --version) ||
    fail "--version did not return a semantic version"

grep -q 'power-force MS' < <("$tool" --help) ||
    fail "--help omitted power-force"

grep -q 'complete -F _gl_atx_completion gl-atx' < <("$tool" completion bash) ||
    fail "Bash completion was not generated"

grep -q '#compdef gl-atx' < <("$tool" completion zsh) ||
    fail "Zsh completion was not generated"

grep -q '^_gl_atx() {' < <("$tool" completion zsh) ||
    fail "Zsh completion function was not generated"

grep -q '^compdef _gl_atx gl-atx$' < <("$tool" completion zsh) ||
    fail "Zsh completion was not registered"

"$tool" --dry-run power >/dev/null ||
    fail "power dry run should succeed without a device"

"$tool" --dry-run power-force 10000 >/dev/null ||
    fail "power-force dry run should succeed"

"$tool" --dry-run reset >/dev/null ||
    fail "reset dry run should succeed"

"$tool" --dry-run power-on >/dev/null ||
    fail "power-on dry run should succeed"

"$tool" --dry-run power-off >/dev/null ||
    fail "power-off dry run should succeed"

"$tool" --dry-run power-off-hard >/dev/null ||
    fail "power-off-hard dry run should succeed"

if "$tool" power-force 0 >/dev/null 2>&1; then
    fail "power-force accepted zero milliseconds"
fi

if "$tool" power-force 60001 >/dev/null 2>&1; then
    fail "power-force accepted more than 60000 milliseconds"
fi

if "$tool" status --wait-state invalid >/dev/null 2>&1; then
    fail "invalid --wait-state was accepted"
fi

if "$tool" status --wait-state off >/dev/null 2>&1; then
    fail "--wait-state was accepted for a command that does not wait"
fi

if "$tool" serial --wait-state off >/dev/null 2>&1; then
    fail "--wait-state was accepted for serial"
fi

if "$tool" doctor --wait-state off >/dev/null 2>&1; then
    fail "--wait-state was accepted for doctor"
fi

if "$tool" status --wait-timeout 10 >/dev/null 2>&1; then
    fail "--wait-timeout was accepted without --wait-state"
fi

if "$tool" bootloader --wait-state off >/dev/null 2>&1; then
    fail "--wait-state was accepted for bootloader"
fi

if "$tool" power --watch >/dev/null 2>&1; then
    fail "--watch was accepted for a command other than status"
fi

if "$tool" power-on --wait-state on >/dev/null 2>&1; then
    fail "--wait-state was accepted for power-on"
fi

if "$tool" --device /definitely/not/a/device status >/dev/null 2>&1; then
    fail "missing serial device was accepted"
fi

if "$tool" --timeout 0 status >/dev/null 2>&1; then
    fail "--timeout accepted zero seconds"
fi

if "$tool" --timeout 2.5 status >/dev/null 2>&1; then
    fail "--timeout accepted a fractional value"
fi

if "$tool" --wait-timeout 0 status >/dev/null 2>&1; then
    fail "--wait-timeout accepted zero seconds"
fi

if "$tool" status status >/dev/null 2>&1; then
    fail "multiple commands were accepted"
fi

if ((EUID != 0)); then
    temp_dir="$(mktemp -d)"
    mkdir "$temp_dir/bin"
    printf '#!/bin/sh\nexit 0\n' > "$temp_dir/bin/stty"
    chmod +x "$temp_dir/bin/stty"
    test_device="$temp_dir/device"
    ln -s /dev/null "$test_device"
    lock_key="${test_device//[^a-zA-Z0-9]/_}"
    lock_file="/tmp/gl-atx-${EUID}/${lock_key}.lock"
    if output="$(
        PATH="$temp_dir/bin:$PATH" XDG_RUNTIME_DIR=/ \
            "$tool" --device "$test_device" --timeout 1 status 2>&1
    )"; then
        :
    fi
    rm -f -- "$lock_file" "$temp_dir/bin/stty"
    [[ "$output" == *"no response to GET_POWER_STATE"* ]] ||
        fail "lock setup failed when XDG_RUNTIME_DIR belongs to another user"

    mkdir "$temp_dir/no-flock-bin"
    for utility in bash mkdir chmod rmdir; do
        ln -s "$(command -v "$utility")" "$temp_dir/no-flock-bin/$utility"
    done
    printf '#!/bin/sh\nexit 0\n' > "$temp_dir/no-flock-bin/stty"
    chmod +x "$temp_dir/no-flock-bin/stty"
    if output="$(
        PATH="$temp_dir/no-flock-bin" XDG_RUNTIME_DIR=/ \
            "$tool" --device "$test_device" --timeout 1 status 2>&1
    )"; then
        :
    fi
    rm -f -- "$test_device" "$temp_dir/bin/stty" "$temp_dir/no-flock-bin/stty"
    for utility in bash mkdir chmod rmdir; do
        rm -f -- "$temp_dir/no-flock-bin/$utility"
    done
    rmdir "$temp_dir/bin" "$temp_dir/no-flock-bin" "$temp_dir"
    [[ "$output" == *"no response to GET_POWER_STATE"* ]] ||
        fail "fallback lock setup failed when XDG_RUNTIME_DIR belongs to another user"
fi

watch_dir="$(mktemp -d)"
mkdir "$watch_dir/bin"
printf '#!/bin/sh\nexit 0\n' > "$watch_dir/bin/stty"
chmod +x "$watch_dir/bin/stty"
watch_device="$watch_dir/device"
printf '%016dRCV: GET_POWER_STATE\n1\n' 0 > "$watch_device"
if output="$(
    PATH="$watch_dir/bin:$PATH" XDG_RUNTIME_DIR="$watch_dir" \
        "$tool" --device "$watch_device" --plain status
)"; then
    expected_plain="$(printf 'power_state=on\ndevice=%s' "$watch_device")"
    [[ "$output" == "$expected_plain" ]] ||
        fail "plain status output did not match the expected format"
else
    fail "plain status failed with a mock serial response"
fi

printf '%016dRCV: GET_POWER_STATE\n1\n' 0 > "$watch_device"
if output="$(
    PATH="$watch_dir/bin:$PATH" XDG_RUNTIME_DIR="$watch_dir" \
        "$tool" --device "$watch_device" --json status
)"; then
    expected_json="{\"power_state\":\"on\",\"device\":\"$watch_device\"}"
    [[ "$output" == "$expected_json" ]] ||
        fail "JSON status output did not match the expected format"
else
    fail "JSON status failed with a mock serial response"
fi

printf '%016dRCV: GET_POWER_STATE\n1\n%016dRCV: GET_POWER_STATE\n0\n' \
    0 0 > "$watch_device"
watch_lock_key="${watch_device//[^a-zA-Z0-9]/_}"
watch_lock_file="$watch_dir/gl-atx/$watch_lock_key.lock"
if output="$(
    PATH="$watch_dir/bin:$PATH" XDG_RUNTIME_DIR="$watch_dir" \
        "$tool" --device "$watch_device" --json --watch --timeout 1 status 2>&1
)"; then
    fail "status --watch exited successfully after its mock responses ended"
fi
rm -f -- "$watch_lock_file" "$watch_device" "$watch_dir/bin/stty"
rmdir "$watch_dir/bin" "$watch_dir/gl-atx" "$watch_dir"
[[ "$output" == *'"power_state":"on"'* && "$output" == *'"power_state":"off"'* ]] ||
    fail "status --watch did not print each polled state"
[[ "$output" == *"no response to GET_POWER_STATE"* ]] ||
    fail "status --watch did not report a serial response failure"

smart_dir="$(mktemp -d)"
mkdir "$smart_dir/bin"
printf '#!/bin/sh\nexit 0\n' > "$smart_dir/bin/stty"
chmod +x "$smart_dir/bin/stty"
mkfifo "$smart_dir/serial"
smart_device="$smart_dir/serial"
(
    sleep 0.2
    printf 'RCV: GET_POWER_STATE\r\n0\r\nRCV: POWER_SW\r\nRCV: GET_POWER_STATE\r\n1\r\n' > "$smart_device"
) &
smart_responder=$!
if smart_output="$(
    PATH="$smart_dir/bin:$PATH" timeout 5 \
        "$tool" --yes --verbose --timeout 2 --wait-timeout 2 \
        --device "$smart_device" power-on 2>&1
)"; then
    :
else
    smart_status=$?
fi
wait "$smart_responder"
smart_lock_key="${smart_device//[^a-zA-Z0-9]/_}"
smart_lock_file="/tmp/gl-atx-${EUID}/${smart_lock_key}.lock"
rm -f -- "$smart_lock_file" "$smart_device" "$smart_dir/bin/stty"
rmdir "$smart_dir/bin" "$smart_dir"
[[ "${smart_status:-0}" == 0 ]] ||
    fail "power-on mock protocol failed"
[[ "$smart_output" == *"sending: POWER_SW"* ]] ||
    fail "power-on did not send a short power press"

hard_dir="$(mktemp -d)"
mkdir "$hard_dir/bin"
printf '#!/bin/sh\nexit 0\n' > "$hard_dir/bin/stty"
chmod +x "$hard_dir/bin/stty"
mkfifo "$hard_dir/serial"
hard_device="$hard_dir/serial"
(
    sleep 0.2
    printf 'RCV: GET_POWER_STATE\r\n1\r\nRCV: POWER_SW_FORCE 5000\r\nRCV: GET_POWER_STATE\r\n0\r\n' > "$hard_device"
) &
hard_responder=$!
if hard_output="$(
    PATH="$hard_dir/bin:$PATH" timeout 5 \
        "$tool" --yes --verbose --timeout 2 --wait-timeout 2 \
        --device "$hard_device" power-off-hard 2>&1
)"; then
    :
else
    hard_status=$?
fi
wait "$hard_responder"
hard_lock_key="${hard_device//[^a-zA-Z0-9]/_}"
hard_lock_file="/tmp/gl-atx-${EUID}/${hard_lock_key}.lock"
rm -f -- "$hard_lock_file" "$hard_device" "$hard_dir/bin/stty"
rmdir "$hard_dir/bin" "$hard_dir"
[[ "${hard_status:-0}" == 0 ]] ||
    fail "power-off-hard mock protocol failed from on state"
[[ "$hard_output" == *"sending: POWER_SW_FORCE 5000"* ]] ||
    fail "power-off-hard did not send a 5000 ms press from on state"

if "$tool" completion >/dev/null 2>&1; then
    fail "completion without a shell name was accepted"
fi

if "$tool" completion fish >/dev/null 2>&1; then
    fail "completion accepted an unsupported shell"
fi

if "$tool" completion bash zsh >/dev/null 2>&1; then
    fail "completion accepted multiple shells"
fi

if "$tool" bootloader >/dev/null 2>&1; then
    fail "bootloader was accepted without GLATX_I_KNOW"
fi

if GLATX_I_KNOW=yes "$tool" bootloader --device /definitely/not/a/device >/dev/null 2>&1; then
    fail "bootloader accepted a real run without a serial device"
fi

if GLATX_I_KNOW=yes "$tool" bootloader some-argument >/dev/null 2>&1; then
    fail "bootloader accepted an unexpected argument"
fi

"$tool" --dry-run bootloader --device /definitely/not/a/device >/dev/null ||
    fail "bootloader dry run should succeed without a device"

grep -q 'bootloader' < <("$tool" --help) ||
    fail "--help omitted bootloader"

grep -q 'bootloader' < <("$tool" completion bash) ||
    fail "Bash completion omitted bootloader"

grep -q 'bootloader' < <("$tool" completion zsh) ||
    fail "Zsh completion omitted bootloader"

grep -q -- '--watch' < <("$tool" --help) ||
    fail "--help omitted --watch"

grep -q -- '--watch' < <("$tool" completion bash) ||
    fail "Bash completion omitted --watch"

grep -q -- '--watch' < <("$tool" completion zsh) ||
    fail "Zsh completion omitted --watch"

grep -q 'power-on' < <("$tool" --help) ||
    fail "--help omitted power-on"

grep -q 'power-off-hard' < <("$tool" completion bash) ||
    fail "Bash completion omitted smart power commands"

grep -q 'power-off-hard' < <("$tool" completion zsh) ||
    fail "Zsh completion omitted smart power commands"

printf 'ok - gl-atx tests passed\n'
