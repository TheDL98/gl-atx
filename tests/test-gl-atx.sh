#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tool="$root/gl-atx"

fail() {
    printf 'not ok - %s\n' "$*" >&2
    exit 1
}

bash -n "$tool" || fail "script has invalid Bash syntax"

"$tool" --version | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' ||
    fail "--version did not return a semantic version"

"$tool" --help | grep -q 'power-force MS' ||
    fail "--help omitted power-force"

"$tool" completion bash | grep -q 'complete -F _gl_atx_completion gl-atx' ||
    fail "Bash completion was not generated"

"$tool" completion zsh | grep -q '#compdef gl-atx' ||
    fail "Zsh completion was not generated"

"$tool" --dry-run power >/dev/null ||
    fail "power dry run should succeed without a device"

"$tool" --dry-run power-force 10000 >/dev/null ||
    fail "power-force dry run should succeed"

"$tool" --dry-run reset >/dev/null ||
    fail "reset dry run should succeed"

if "$tool" power-force 0 >/dev/null 2>&1; then
    fail "power-force accepted zero milliseconds"
fi

if "$tool" power-force 60001 >/dev/null 2>&1; then
    fail "power-force accepted more than 60000 milliseconds"
fi

if "$tool" status --wait-state invalid >/dev/null 2>&1; then
    fail "invalid --wait-state was accepted"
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

if "$tool" completion >/dev/null 2>&1; then
    fail "completion without a shell name was accepted"
fi

if "$tool" completion fish >/dev/null 2>&1; then
    fail "completion accepted an unsupported shell"
fi

printf 'ok - gl-atx tests passed\n'
