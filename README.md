# gl-atx

**Command-line control for GL.iNet GL-ATXPC boards.**

Connect the board to a Linux host over USB. It appears as a serial device that
`gl-atx` can use locally or over SSH to check the target PC's power state,
identify the board, and send power, reset, or bootloader commands.

## Features

- Read the target PC's power state and the board's serial number
- Send power-button, reset, and bootloader commands
- Select the serial device with `--device` or `GLATX_DEVICE`
- Use confirmation prompts, `--yes`, and `--dry-run` to control actions
- Produce JSON or key-value output and wait for or monitor power states
- Diagnose serial access and generate Bash or Zsh completions

## Requirements

- Linux
- Bash
- `stty`
- Permission to access the serial device (normally `/dev/ttyACM0`)

## Installation

Clone the repository and place the executable somewhere in `PATH`:

```sh
git clone https://github.com/TheDL98/gl-atx.git
cd gl-atx
sudo install -m 0755 gl-atx /usr/local/bin/gl-atx
```

## Device configuration

The default device is `/dev/ttyACM0`. Select another device with `--device` or
the `GLATX_DEVICE` environment variable:

```sh
gl-atx --device /dev/ttyUSB0 status
GLATX_DEVICE=/dev/ttyUSB0 gl-atx status
```

On systems that use the `dialout` group for serial access, add your user to the
group and log in again:

```sh
sudo usermod -aG dialout "$USER"
```

## Commands and options

```text
gl-atx [OPTIONS] COMMAND [ARGS]
```

| Command | Description |
| --- | --- |
| `status` | Read whether the target PC is off, on, or in sleep |
| `status --watch` | Poll and print the power state every second |
| `serial` | Read the board serial number |
| `power` | Send a short power-button press |
| `power-force MS` | Hold the power button for 1 to 60000 milliseconds |
| `power-on` | Turn on the target if off or asleep; wait for `on` |
| `power-off` | Turn off the target if on; wait for `off` |
| `power-off-hard` | Force off an on or asleep target with a 5-second hold |
| `reset` | Send a reset-button press |
| `doctor` | Check serial access and board communication |
| `bootloader` | Reboot the board into its firmware bootloader |
| `completion bash\|zsh` | Print shell completion configuration |

### Options

- `-d, --device PATH`: Serial device (default: `GLATX_DEVICE` or
  `/dev/ttyACM0`).
- `-y, --yes`: Skip confirmation prompts for actions.
- `--json`, `--plain`: Format output from `status`, `serial`, and `doctor` as
  JSON or key-value pairs.
- `--timeout SEC`: Serial response timeout (default: 2 seconds).
- `--wait-state STATE`: After `power`, `power-force`, or `reset`, wait for
  `off`, `on`, or `sleep`.
- `--wait-timeout SEC`: Maximum wait time (default: 30 seconds). Smart power
  commands use it directly; standard actions require `--wait-state`.
- `--watch`: With `status`, poll and print the state every second. Stop with
  Ctrl-C; `--quiet` suppresses human-readable output.
- `--dry-run`: Preview an action without sending it.
- `-q, --quiet`: Suppress human-readable informational and success messages.
- `-v, --verbose`: Print diagnostic details.
- `--version`, `-h, --help`: Print the version or usage information.

Timeout values must be positive whole numbers of seconds. `--wait-state` is
only valid with `power`, `power-force`, and `reset`. These actions require
confirmation unless `--yes` is passed.

Smart power commands check the state first: `power-on` presses for off or sleep
and waits for `on`, `power-off` presses only for on and waits for `off`, and
`power-off-hard` uses a 5-second press for on or sleep and waits for `off`.

## Examples

```sh
# Read the target PC's power state
gl-atx status

# Monitor the target state
gl-atx status --watch

# Read the board serial number
gl-atx serial

# Confirm and send a short power-button press
gl-atx power

# Send a 10-second power-button press without prompting
gl-atx power-force 10000 --yes

# Ensure the target is on
gl-atx power-on --yes

# Ensure the target is off
gl-atx power-off --yes

# Force the target off
gl-atx power-off-hard --yes

# Reset the target
gl-atx reset --yes

# Check serial access and board communication
gl-atx doctor

# Print status as JSON
gl-atx --json status

# Reset and wait for the target to turn off
gl-atx reset --yes --wait-state off --wait-timeout 30

# Preview an action without contacting the board
gl-atx --dry-run power-force 5000

# Reboot the board into its bootloader (requires explicit acknowledgement)
GLATX_I_KNOW=yes gl-atx bootloader
```

`bootloader` sends the board's `UPDATE` command, rebooting its microcontroller
into the firmware bootloader and ending the serial session. It does not send a
power or reset command to the target PC. Every real invocation requires
`GLATX_I_KNOW=yes` and prompts for confirmation unless `--yes` is passed.

## Shell completion

Add Bash completion to the current shell:

```sh
source <(gl-atx completion bash)
```

For Zsh, after initializing completion with `compinit`:

```sh
source <(gl-atx completion zsh)
```

## License

MIT; see [LICENSE](LICENSE).
