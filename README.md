# Replay Hawk Debian package

For offline end-user installation and operation, see [INSTALL.md](INSTALL.md).

Replay Hawk's original source code is available under the [MIT License](LICENSE).
Bundled third-party components retain their respective upstream licenses.

Replay Hawk continuously replays `.pcap` and `.pcapng` files through multiple
network interfaces. Installation uses Debian's `debconf` prompts to select the
interfaces, replay mode, and packet rate. The package carries a private
`tcpreplay` runtime, so the target machine does not download it or its non-core
shared libraries.

## Build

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
sudo dpkg -i ../replay-hawk_1.0.0-1_$(dpkg --print-architecture).deb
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

## Install from the APT repository

After the first GitHub release workflow finishes, Debian and Ubuntu users can
install the signing key and repository definition with:

```sh
curl -fsSL https://jenilv-07.github.io/replay-hawk/apt/apt-signing-key.asc \
  | sudo gpg --dearmor -o /usr/share/keyrings/replay-hawk-archive-keyring.gpg
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/replay-hawk-archive-keyring.gpg] https://jenilv-07.github.io/replay-hawk/apt stable main" \
  | sudo tee /etc/apt/sources.list.d/replay-hawk.list >/dev/null
sudo apt-get update
sudo apt-get install replay-hawk
```

The repository metadata is signed by the dedicated Replay Hawk archive key.
The APT repository currently publishes `amd64` packages.
