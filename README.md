# gl-atx

**Command-line control for GL.iNet GL-ATXPC boards.**

`gl-atx` runs on Linux hosts connected to a GL-ATXPC board over serial. Use
it locally or over SSH to check the target PC's power state, identify the
board, and send power, reset, or bootloader commands.

## Features

- Read whether the target PC is off, on, or in sleep
- Read the GL-ATXPC board serial number
- Send short and long power-button presses
- Send a reset-button press
- Reboot the board into its firmware bootloader
- Configure the serial device through `--device` or `GLATX_DEVICE`
- Prevent accidental actions with interactive confirmation prompts
- Diagnose serial access and board communication
- Produce JSON or plain-text output for automation
- Wait for a target power state after an action
- Monitor the target power state with continuous polling
- Preview actions with `--dry-run`
- Generate Bash and Zsh shell completions

## Requirements

- Linux
- Bash
- `stty`
- Access to the serial device (normally `/dev/ttyACM0`)

## Installation

Clone the repository and place the executable somewhere in `PATH`:

```sh
git clone https://github.com/TheDL98/gl-atx.git
cd gl-atx
sudo install -m 0755 gl-atx /usr/local/bin/gl-atx
```

## Serial device permissions

The default device is `/dev/ttyACM0`. On systems with a `dialout` group, add your
user to that group and then re-login:

```sh
sudo usermod -aG dialout "$USER"
```

You can select another device with `--device` or the `GLATX_DEVICE`
environment variable:

```sh
gl-atx --device /dev/ttyUSB0 status
# or
GLATX_DEVICE=/dev/ttyUSB0 gl-atx status
```

## Commands and options

```text
gl-atx [OPTIONS] COMMAND [ARGS]
```

| Command | Description |
| --- | --- |
| `status` | Read whether the target PC is off, on, or in sleep |
| `status --watch` | Poll and print the target PC's power state every second |
| `serial` | Read the board serial number |
| `power` | Send a short power-button press |
| `power-force MS` | Hold the power button for 1 to 60000 milliseconds |
| `reset` | Send a reset-button press |
| `doctor` | Check serial access and board communication |
| `bootloader` | Reboot the board into its firmware bootloader (disruptive) |
| `completion bash\|zsh` | Print shell completion configuration |

Common options:

- `--device PATH`: Select the serial device. Defaults to `GLATX_DEVICE` or
  `/dev/ttyACM0`.
- `--yes`: Skip the confirmation prompt for actions.
- `--json`, `--plain`: Select machine-readable output.
- `--timeout SEC`: Set the serial response timeout (default: 2 seconds).
- `--wait-state STATE`: Wait for `off`, `on`, or `sleep` after `power`,
  `power-force`, or `reset`.
- `--wait-timeout SEC`: Set the maximum wait time (default: 30 seconds).
- `--watch`: Poll `status` continuously once per second; stop with Ctrl-C.
- `--dry-run`: Preview an action without contacting the board.
- `--quiet`, `--verbose`: Control informational and diagnostic output.
- `--version`, `--help`: Print the version or usage information.

Timeouts must be positive whole numbers of seconds. `--wait-timeout` requires
`--wait-state`, which is only valid with `power`, `power-force`, and `reset`.
These actions prompt for confirmation unless `--yes` is passed.

## Examples

```sh
# Read the target state
gl-atx status

# Monitor the target state
gl-atx status --watch

# Read the board serial number
gl-atx serial

# Confirm and send a short power-button press
gl-atx power

# Send a 10-second power-button press without prompting
gl-atx power-force 10000 --yes

# Reset the target
gl-atx reset --yes

# Check serial access and board communication
gl-atx doctor

# Print machine-readable status
gl-atx --json status

# Reset and wait for the target to turn off
gl-atx reset --yes --wait-state off --wait-timeout 30

# Preview an action without contacting the board
gl-atx --dry-run power-force 5000

# Reboot the board into its firmware bootloader
GLATX_I_KNOW=yes gl-atx bootloader
```

The `bootloader` command sends `UPDATE`, rebooting the board's microcontroller
into its firmware bootloader and ending the serial session. It does not send a
power or reset command to the target PC. Every real invocation requires
`GLATX_I_KNOW=yes`; the normal confirmation prompt also appears unless
`--yes` is passed.

## Shell completion

Add Bash completion to the current shell:

```sh
source <(gl-atx completion bash)
```

For Zsh:

```sh
source <(gl-atx completion zsh)
```

The device configuration, command protocol, and confirmation behavior are
implemented in [gl-atx](gl-atx).

## License

MIT. See [LICENSE](LICENSE).
