# Replay Hawk Debian package

For complete APT, offline installation, configuration, and troubleshooting
instructions, see [INSTALL.md](INSTALL.md).

Replay Hawk's original source code is available under the [MIT License](LICENSE).
Bundled third-party components retain their respective upstream licenses.

Replay Hawk continuously replays `.pcap` and `.pcapng` files through multiple
network interfaces. Installation uses Debian's `debconf` prompts to select the
interfaces, replay mode, and packet rate. The package carries a private
`tcpreplay` runtime, so the target machine does not download it or its non-core
shared libraries.

## Install with APT

The signed APT repository currently provides `amd64` packages for Debian and
Ubuntu. Install the repository prerequisites, signing key, and source:

```sh
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg

curl -fsSL https://jenilv-07.github.io/replay-hawk/apt/apt-signing-key.asc \
  -o /tmp/replay-hawk-signing-key.asc
gpg --show-keys --with-fingerprint /tmp/replay-hawk-signing-key.asc
sudo gpg --dearmor --yes \
  -o /usr/share/keyrings/replay-hawk-archive-keyring.gpg \
  /tmp/replay-hawk-signing-key.asc

echo "deb [arch=amd64 signed-by=/usr/share/keyrings/replay-hawk-archive-keyring.gpg] https://jenilv-07.github.io/replay-hawk/apt stable main" \
  | sudo tee /etc/apt/sources.list.d/replay-hawk.list >/dev/null

sudo apt-get update
sudo apt-get install replay-hawk
```

Confirm that the displayed signing-key fingerprint is:

```text
F114 42CC FEE7 6A15 5145  DB8A 18F9 3390 33B9 1D2C
```

The installer asks for the network interfaces, replay mode, and packet rate.
Add captures and start the service:

```sh
sudo cp example.pcap /var/lib/replay-hawk/pcaps/
sudo systemctl enable --now replay-hawk
sudo journalctl -u replay-hawk -f
```

## Build an offline package

On a build machine matching the oldest target Debian version, run the complete
build script. It installs missing build dependencies, prepares the private
runtime, and creates the package:

```sh
./build-deb.sh --install-build-deps
```

If the dependencies are already installed, use `./build-deb.sh`. To use a
specific binary, run `./build-deb.sh --tcpreplay /path/to/tcpreplay`.

The `.deb` is created in the parent directory. Copy that one file to the offline
target and install it:

```sh
sudo dpkg -i ../replay-hawk_1.0.1-1_$(dpkg --print-architecture).deb
```

Copy captures into `/var/lib/replay-hawk/pcaps/`, then start the service:

```sh
sudo systemctl enable --now replay-hawk
sudo journalctl -u replay-hawk -f
```

Reconfigure at any time with `sudo dpkg-reconfigure replay-hawk`. After editing
`/etc/default/replay-hawk` manually, run `sudo systemctl restart replay-hawk`.

The service requires root privileges because raw packet transmission requires
network capabilities. Only replay trusted capture files on networks where you
are authorized to generate traffic.

The target still needs the normal Debian base system (`libc`, `systemd`, Bash,
and debconf), which are already present on a standard Debian installation. A
package built on amd64 will not run on arm64, and a package built against a
newer glibc might not run on an older Debian release.
