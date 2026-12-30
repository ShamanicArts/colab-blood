#!/usr/bin/env sh
# Install colab-blood from the latest GitHub release (SHA-256 verified).
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/ShamanicArts/colab-blood/main/install.sh | sh
# Options (env vars):
#   VERSION=v0.1.0             Pin a specific release tag (default: latest release)
#   INSTALL_DIR=~/.local/bin   Target binary directory (default: $XDG_BIN_HOME or $HOME/.local/bin)

set -eu

REPO="ShamanicArts/colab-blood"
INSTALL_DIR="${INSTALL_DIR:-${XDG_BIN_HOME:-$HOME/.local/bin}}"
FALLBACK_VERSION="v0.1.0"

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    printf 'error: required command not found: %s\n' "$1" >&2
    exit 1
  fi
}

need_cmd curl
need_cmd tar
need_cmd sha256sum
need_cmd mktemp

OS="$(uname -s)"
ARCH="$(uname -m)"

if [ "$OS" != "Linux" ] || [ "$ARCH" != "x86_64" ]; then
  printf 'error: prebuilt release binaries are currently Linux x86_64 only (detected %s %s).\n' "$OS" "$ARCH" >&2
  printf 'Build from source instead:\n  git clone https://github.com/%s.git && cd colab-blood && blood build colab_blood.main -o colab-blood\n' "$REPO" >&2
  exit 1
fi

if [ ! -e /usr/lib/libssl.so.4 ] && [ ! -e /usr/lib64/libssl.so.4 ]; then
  if ! (command -v ldconfig >/dev/null 2>&1 && ldconfig -p 2>/dev/null | grep -q 'libssl\.so\.4'); then
    printf 'error: prebuilt binary requires OpenSSL 4 (libssl.so.4 / Arch Linux).\n' >&2
    printf 'Build from source for this distro:\n  git clone https://github.com/%s.git && cd colab-blood && blood build colab_blood.main -o colab-blood\n' "$REPO" >&2
    exit 1
  fi
fi

if [ -n "${VERSION:-}" ]; then
  TAG="$VERSION"
else
  TAG="$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest" 2>/dev/null \
    | sed -n 's/^[[:space:]]*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' \
    | head -n 1 || true)"
  if [ -z "$TAG" ]; then
    TAG="$FALLBACK_VERSION"
  fi
fi

ASSET="colab-blood-${TAG}-linux-x86_64-arch.tar.gz"
BASE_URL="https://github.com/${REPO}/releases/download/${TAG}"

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/colab-blood-install.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT INT TERM

printf 'Downloading colab-blood %s (%s)...\n' "$TAG" "$ASSET"
curl -fsSL "${BASE_URL}/${ASSET}" -o "${TMP_DIR}/${ASSET}"
curl -fsSL "${BASE_URL}/SHA256SUMS.txt" -o "${TMP_DIR}/SHA256SUMS.txt"

(
  cd "$TMP_DIR"
  sha256sum -c SHA256SUMS.txt
)

tar -C "$TMP_DIR" -xzf "${TMP_DIR}/${ASSET}"

BIN_SRC="${TMP_DIR}/colab-blood-${TAG}-linux-x86_64-arch/colab-blood"
if [ ! -f "$BIN_SRC" ]; then
  printf 'error: expected binary missing from archive: %s\n' "$BIN_SRC" >&2
  exit 1
fi

mkdir -p "$INSTALL_DIR"
TMP_BIN="${INSTALL_DIR}/.colab-blood.tmp.$$"
cp "$BIN_SRC" "$TMP_BIN"
chmod 755 "$TMP_BIN"
mv -f "$TMP_BIN" "${INSTALL_DIR}/colab-blood"

printf 'Installed: %s/colab-blood\n' "$INSTALL_DIR"
"${INSTALL_DIR}/colab-blood" --version

case ":${PATH}:" in
  *":${INSTALL_DIR}:"*) ;;
  *)
    printf '\nNote: %s is not on your PATH. Add it with:\n  export PATH="%s:$PATH"\n' "$INSTALL_DIR" "$INSTALL_DIR"
    ;;
esac
