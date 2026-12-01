#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

usage() {
    cat <<'EOF'
Usage: ./build-deb.sh [--install-build-deps] [--tcpreplay PATH]

Builds the Replay Hawk Debian package and bundles tcpreplay for offline use.

Options:
  --install-build-deps  Install missing build packages with apt-get (uses sudo
                        when the current user is not root).
  --tcpreplay PATH      Use this tcpreplay executable instead of PATH lookup.
  -h, --help            Show this help.
EOF
}

install_deps=false
tcpreplay_path=""
while (( $# > 0 )); do
    case "$1" in
        --install-build-deps)
            install_deps=true
            shift
            ;;
        --tcpreplay)
            (( $# >= 2 )) || { echo "ERROR: --tcpreplay requires a path" >&2; exit 2; }
            tcpreplay_path="$2"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "ERROR: unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

required_packages=(build-essential debhelper devscripts tcpreplay)
missing_packages=()
for package in "${required_packages[@]}"; do
    dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null | grep -qx installed || \
        missing_packages+=("$package")
done

if (( ${#missing_packages[@]} > 0 )); then
    if ! $install_deps; then
        echo "ERROR: missing build packages: ${missing_packages[*]}" >&2
        echo "Run: ./build-deb.sh --install-build-deps" >&2
        exit 1
    fi

    apt_command=(apt-get)
    if (( EUID != 0 )); then
        command -v sudo >/dev/null || { echo "ERROR: sudo is required to install dependencies" >&2; exit 1; }
        apt_command=(sudo apt-get)
    fi
    "${apt_command[@]}" update
    "${apt_command[@]}" install -y "${missing_packages[@]}"
fi

if [[ -z "$tcpreplay_path" ]]; then
    tcpreplay_path="$(command -v tcpreplay || true)"
fi
[[ -n "$tcpreplay_path" && -x "$tcpreplay_path" ]] || {
    echo "ERROR: tcpreplay executable not found" >&2
    exit 1
}

echo "Preparing bundled runtime from $tcpreplay_path"
./prepare-offline-runtime "$tcpreplay_path"

echo "Building Debian package"
dpkg-buildpackage --no-sign -b

package_name="$(dpkg-parsechangelog -S Source)"
package_version="$(dpkg-parsechangelog -S Version)"
package_arch="$(dpkg-architecture -qDEB_HOST_ARCH)"
package_path="$(dirname "$SCRIPT_DIR")/${package_name}_${package_version}_${package_arch}.deb"

[[ -f "$package_path" ]] || {
    echo "ERROR: build completed but package was not found at $package_path" >&2
    exit 1
}

echo
echo "Build completed successfully:"
echo "$package_path"
sha256sum "$package_path"
