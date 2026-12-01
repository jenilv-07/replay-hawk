# Replay Hawk installation guide

This guide explains how to install and operate Replay Hawk using its signed APT
repository or a standalone package on a machine without internet access.

## Requirements

- A supported Debian or Ubuntu system using `amd64` architecture.
- `systemd`, Bash, glibc, and debconf from the standard Debian installation.
- Root or `sudo` access.
- One or more network interfaces dedicated to authorized packet replay.
- At least one `.pcap` or `.pcapng` capture file.

The package includes `tcpreplay` and its non-core shared libraries. The target
does not need to install a separate `tcpreplay` package.

## Option A: install from the signed APT repository

This method is recommended for connected systems because normal `apt` commands
can install and upgrade Replay Hawk.

### 1. Install repository prerequisites

```sh
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg
```

### 2. Download and verify the signing key

```sh
curl -fsSL https://jenilv-07.github.io/replay-hawk/apt/apt-signing-key.asc \
  -o /tmp/replay-hawk-signing-key.asc
gpg --show-keys --with-fingerprint /tmp/replay-hawk-signing-key.asc
```

The output must contain this fingerprint:

```text
F114 42CC FEE7 6A15 5145  DB8A 18F9 3390 33B9 1D2C
```

Do not continue if the fingerprint differs. Install the verified key:

```sh
sudo gpg --dearmor --yes \
  -o /usr/share/keyrings/replay-hawk-archive-keyring.gpg \
  /tmp/replay-hawk-signing-key.asc
rm -f /tmp/replay-hawk-signing-key.asc
```

### 3. Add the repository and install

```sh
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/replay-hawk-archive-keyring.gpg] https://jenilv-07.github.io/replay-hawk/apt stable main" \
  | sudo tee /etc/apt/sources.list.d/replay-hawk.list >/dev/null
sudo apt-get update
sudo apt-get install replay-hawk
```

APT verifies the signed repository metadata and package checksum before
installation. Continue with [Installation prompts](#installation-prompts).

### Upgrade through APT

```sh
sudo apt-get update
sudo apt-get install --only-upgrade replay-hawk
```

## Option B: install the standalone package offline

### 1. Check the target architecture

Run this command on the offline target:

```sh
dpkg --print-architecture
```

The result must match the package filename. For example, an `amd64` target
requires a file ending in `_amd64.deb`.

### 2. Copy and install the package

Copy the `.deb` to the target using approved removable media or an internal
file-transfer method. Then verify and install it:

```sh
sha256sum replay-hawk_1.0.1-1_amd64.deb
sudo dpkg -i replay-hawk_1.0.1-1_amd64.deb
```

Compare the SHA-256 value with the checksum provided by the package builder.
`dpkg` installs only the local file and does not access the internet.

## Installation prompts

During either installation method, answer these prompts:

1. **Network interfaces** — enter interface names separated by spaces, such as
   `ens36 ens37`. List available names with `ip -brief link` or `ls /sys/class/net`.
2. **Distribution mode** — select `all` to replay every capture on every
   interface, or `random` to assign every capture to one random interface when
   the service starts.
3. **Packets per second** — enter a positive integer, such as `1`.

The installer creates `/etc/default/replay-hawk`. The service may remain in a
failed state until capture files have been added; this is expected.

## Add capture files

Copy captures into the managed directory and restrict their permissions:

```sh
sudo cp example.pcap /var/lib/replay-hawk/pcaps/
sudo chown root:root /var/lib/replay-hawk/pcaps/example.pcap
sudo chmod 0644 /var/lib/replay-hawk/pcaps/example.pcap
```

Both `.pcap` and `.pcapng` extensions are supported. Only regular files in the
top level of this directory are loaded. Restart the service after adding or
removing files.

## Start and verify Replay Hawk

```sh
sudo systemctl enable --now replay-hawk
sudo systemctl status replay-hawk --no-pager
sudo journalctl -u replay-hawk -f
```

Press `Ctrl+C` to stop following the logs. The service loops over the assigned
captures until it is stopped.

## Reconfigure

Run the installer prompts again, then restart the service:

```sh
sudo dpkg-reconfigure replay-hawk
sudo systemctl restart replay-hawk
```

Advanced users may edit `/etc/default/replay-hawk`. Supported settings are:

```sh
INTERFACES="ens36 ens37"
MODE="all"
PPS="1"
REPLAY_DELAY="2"
PCAP_DIR="/var/lib/replay-hawk/pcaps"
```

After any manual change, run `sudo systemctl restart replay-hawk`.

## Stop or uninstall

```sh
sudo systemctl disable --now replay-hawk
sudo apt-get remove replay-hawk
```

Removal leaves configuration and PCAP data in place. To remove package
configuration too, use `sudo apt-get purge replay-hawk`. Back up and remove
`/var/lib/replay-hawk/pcaps` separately if the captures are no longer needed.

To remove the APT repository as well:

```sh
sudo rm -f /etc/apt/sources.list.d/replay-hawk.list
sudo rm -f /usr/share/keyrings/replay-hawk-archive-keyring.gpg
sudo apt-get update
```

## Troubleshooting

View the most recent service messages:

```sh
sudo journalctl -u replay-hawk -n 100 --no-pager
```

- **Interface not found:** check `ls /sys/class/net`, reconfigure the package,
  and use the exact interface spelling.
- **No PCAP files found:** add a `.pcap` or `.pcapng` file to the configured
  PCAP directory and restart the service.
- **Bundled tcpreplay is missing:** the package was built incorrectly. Ask the
  builder for a package produced after running `prepare-offline-runtime`.
- **Library or GLIBC error:** use a package built on the same or an older Debian
  version and for the correct architecture.
- **Replay fails:** confirm the interface is up and that the capture is valid;
  then inspect the journal output from `tcpreplay`.

Only replay captures on networks where you have explicit permission. Replayed
traffic can disrupt devices and can reproduce sensitive or malicious packets.
