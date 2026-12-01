# Replay Hawk installation guide

This guide explains how to install and operate Replay Hawk on a Debian machine
that has **no internet connection**.

## Requirements

- A supported Debian system using the same CPU architecture as the package
  (`amd64`, `arm64`, and so on).
- `systemd`, Bash, glibc, and debconf from the standard Debian installation.
- Root or `sudo` access.
- One or more network interfaces dedicated to authorized packet replay.
- At least one `.pcap` or `.pcapng` capture file.

The package includes `tcpreplay` and its non-core shared libraries. The target
machine does not need to download them. Build the package on the oldest Debian
release that you plan to support; binaries built on a newer Debian release may
require a newer glibc.

## 1. Check the target architecture

Run this command on the offline target:

```sh
dpkg --print-architecture
```

The result must match the package filename. For example, an `amd64` target
requires a file ending in `_amd64.deb`.

## 2. Copy and install the package

Copy the `.deb` to the target using approved removable media or an internal
file-transfer method. Then verify and install it:

```sh
sha256sum replay-hawk_1.0.0-1_amd64.deb
sudo dpkg -i replay-hawk_1.0.0-1_amd64.deb
```

Compare the SHA-256 value with the checksum provided by the package builder.
`dpkg` installs only the local file and does not access the internet.

During installation, answer these prompts:

1. **Network interfaces** — enter interface names separated by spaces, such as
   `ens36 ens37`. List available names with `ip -brief link` or `ls /sys/class/net`.
2. **Distribution mode** — select `all` to replay every capture on every
   interface, or `random` to assign every capture to one random interface when
   the service starts.
3. **Packets per second** — enter a positive integer, such as `1`.

The installer creates `/etc/default/replay-hawk`. The service may remain in a
failed state until capture files have been added; this is expected.

## 3. Add capture files

Copy captures into the managed directory and restrict their permissions:

```sh
sudo cp example.pcap /var/lib/replay-hawk/pcaps/
sudo chown root:root /var/lib/replay-hawk/pcaps/example.pcap
sudo chmod 0644 /var/lib/replay-hawk/pcaps/example.pcap
```

Both `.pcap` and `.pcapng` extensions are supported. Only regular files in the
top level of this directory are loaded. Restart the service after adding or
removing files.

## 4. Start and verify Replay Hawk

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
sudo dpkg -r replay-hawk
```

Removal leaves configuration and PCAP data in place. To remove package
configuration too, use `sudo dpkg --purge replay-hawk`. Back up and remove
`/var/lib/replay-hawk/pcaps` separately if the captures are no longer needed.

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
