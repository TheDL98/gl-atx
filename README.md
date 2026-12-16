# gl-atx

**Command-line control for GL.iNet GL-ATXPC boards.**

The GL-ATXPC board is designed for use with GL.iNet KVM devices. `gl-atx`
makes that board usable from any Linux device or computer that can access
its serial interface.

Check the target computer's power state, identify the board, press or hold
the power button, and reset the machine from a single scriptable command.
Whether the serial connection is local or reached over SSH, `gl-atx` provides
interactive confirmation prompts and automation-friendly `--yes` support.

## Features

- Read whether the target PC is off, on, or in sleep
- Read the GL-ATXPC board serial number
- Send short and long power-button presses
- Send a reset-button press
- Configure the serial device through `--device` or `GLATX_DEVICE`
- Prevent accidental actions with interactive confirmation prompts
- Diagnose serial access and board communication
- Produce JSON or plain-text output for automation
- Wait for a target power state after an action
- Preview actions with `--dry-run`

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

## Usage

```text
gl-atx [--device PATH] [--yes] status|serial|power|power-force MS|reset
```

| Command | Description |
| --- | --- |
| `status` | Read whether the target PC is off, on, or in sleep |
| `serial` | Read the board serial number |
| `power` | Send a short power-button press |
| `power-force MS` | Hold the power button for 1 to 60000 milliseconds |
| `reset` | Send a reset-button press |
| `doctor` | Check serial access and board communication |
| `completion bash\|zsh` | Print shell completion configuration |

Additional options include `--json`, `--plain`, `--timeout`, `--wait-state`,
`--wait-timeout`, `--dry-run`, `--quiet`, `--verbose`, and `--version`.
Both `--timeout` and `--wait-timeout` take a positive whole number of seconds.

Power, long-power, and reset actions require confirmation unless `--yes` is
passed.

## Examples

```sh
# Read the target state
gl-atx status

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
```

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
