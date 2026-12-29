#!/usr/bin/env bash
# Saturn self-host installer for Linux (x86_64) and macOS 14+ (Apple Silicon).
#   curl -fsSL https://raw.githubusercontent.com/Zer0dot/saturn-selfhost/main/install.sh | bash
#
# Downloads the latest release, verifies its checksum, and installs the
# `saturn` command for the current user (no sudo). `saturn up` runs natively
# and fetches its matching native bundle on first start; `saturn --vm up`
# boots the microVM.
#
# Env knobs:
#   SATURN_VERSION        install version X.Y.Z (default: latest)
#   SATURN_INSTALL_DIR    where the `saturn` command goes (default: ~/.local/bin)
#   SATURN_FORCE_TARBALL  =1 to skip the AppImage and use the tarball layout
#                         (Linux; macOS always uses its tarball)
set -euo pipefail
{ # Parsed to the closing brace first, so a truncated download runs nothing.
trap 'echo "ERROR: install.sh failed (exit $?): ${BASH_COMMAND}" >&2' ERR
# An APPDIR inherited from another AppImage would redirect AppRun.
unset APPDIR

REPO="Zer0dot/saturn-selfhost"
INSTALL_DIR="${SATURN_INSTALL_DIR:-$HOME/.local/bin}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/saturn-selfhost"

OS="$(uname -s)"
ARCH="$(uname -m)"
sha256=(sha256sum)
if [ "${OS}" = "Darwin" ]; then
    # Root's tar would keep the archive's owner, another account's uid.
    if [ "$(id -u)" = "0" ]; then
        echo "ERROR: run this without sudo: Saturn installs for your own user only." >&2
        exit 1
    fi
    # A Rosetta shell reports x86_64 on Apple Silicon.
    if [ "${ARCH}" != "arm64" ] && [ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" != "1" ]; then
        echo "ERROR: Saturn needs an Apple Silicon Mac; Intel Macs are not supported." >&2
        exit 1
    fi
    macos="$(sw_vers -productVersion)"
    if [ "${macos%%.*}" -lt 14 ]; then
        echo "ERROR: Saturn needs macOS 14 or later (this is ${macos})." >&2
        exit 1
    fi
    for tool in curl tar shasum; do
        command -v "${tool}" >/dev/null || { echo "ERROR: ${tool} is not on your PATH." >&2; exit 1; }
    done
    sha256=(shasum -a 256)
    # Saturn.app starts the launcher from this fixed path.
    DATA_HOME="$HOME/.local/share/saturn-selfhost"
elif [ "${OS}" != "Linux" ]; then
    echo "ERROR: Saturn installs on Linux and macOS only (this is ${OS})." >&2
    exit 1
elif [ "${ARCH}" != "x86_64" ]; then
    echo "ERROR: ${ARCH} is not supported yet — x86_64 only today (arm64 is planned)." >&2
    exit 1
fi

# The AppImage needs the fusermount helper; fall back to the tarball without it.
use_tarball=0
if [ "${OS}" = "Darwin" ] || [ "${SATURN_FORCE_TARBALL:-0}" = "1" ]; then
    use_tarball=1
elif [ ! -e /dev/fuse ]; then
    use_tarball=1
elif ! command -v fusermount3 >/dev/null 2>&1 && ! command -v fusermount >/dev/null 2>&1; then
    use_tarball=1
fi

if [ "${OS}" = "Darwin" ]; then
    asset="saturn-aarch64-apple.tar.gz"
elif [ "${use_tarball}" = "1" ]; then
    asset="saturn-${ARCH}.tar.gz"
else
    asset="saturn-${ARCH}.AppImage"
fi

if [ -n "${SATURN_VERSION:-}" ]; then
    # The version is part of the URL, where `..` would reach another repo.
    if ! [[ "${SATURN_VERSION}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        echo "ERROR: SATURN_VERSION must look like 1.2.3 (got ${SATURN_VERSION})." >&2
        exit 1
    fi
    base="https://github.com/${REPO}/releases/download/selfhost-v${SATURN_VERSION}"
else
    base="https://github.com/${REPO}/releases/latest/download"
fi

tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

echo "→ downloading ${asset}"
curl --proto '=https' -fL --retry 3 -o "${tmp}/${asset}" "${base}/${asset}"
curl --proto '=https' -fL --retry 3 -o "${tmp}/SHA256SUMS" "${base}/SHA256SUMS"
# Not `-c`: macOS shasum would also accept a SHA-1 line there.
digest="$("${sha256[@]}" <"${tmp}/${asset}")"
if ! grep -qxF "${digest%% *}  ${asset}" "${tmp}/SHA256SUMS"; then
    echo "ERROR: ${asset} does not match its published checksum; nothing was installed." >&2
    exit 1
fi
echo "${asset}: OK"

mkdir -p "${INSTALL_DIR}"
if [ "${OS}" = "Darwin" ]; then
    # Printed for the user to paste, so it must not be relative.
    INSTALL_DIR="$(CDPATH='' cd -- "${INSTALL_DIR}" && pwd)"
fi
if [ "${use_tarball}" = "1" ]; then
    echo "→ installing tarball layout to ${DATA_HOME}"
    app="${DATA_HOME}/app"
    # A swap cut short leaves the previous install under .old.
    restore_app() {
        if [ ! -e "${app}" ] && [ -d "${app}.old" ]; then mv "${app}.old" "${app}"; fi
    }
    # A leftover that cannot be deleted is moved aside: it must not block.
    sweep() { rm -rf "$1" 2>/dev/null || mv "$1" "$1.$$"; }
    restore_app
    trap 'restore_app; rm -rf "${tmp}" "${app}.new"' EXIT
    rm -rf "${app}".new.[0-9]* "${app}".old.[0-9]* 2>/dev/null || true
    sweep "${app}.new"
    sweep "${app}.old"
    mkdir -p "${app}.new"
    tar -xzf "${tmp}/${asset}" -C "${app}.new" --strip-components=1
    # Everything is checked while the previous install is still in place.
    if [ ! -x "${app}.new/AppRun" ]; then
        if [ -n "${SATURN_VERSION:-}" ]; then
            echo "ERROR: Saturn ${SATURN_VERSION} was released before this installer and cannot be installed by it." >&2
            echo "  Nothing was installed. Set SATURN_VERSION to a newer release, or leave it unset for the newest." >&2
        else
            echo "ERROR: the newest Saturn release came out before this installer and cannot be installed by it." >&2
            echo "  Nothing was installed. Run the same command again after the next release." >&2
        fi
        exit 1
    fi
    if [ "${OS}" = "Darwin" ]; then
        links="$(find "${app}.new" -type l -exec readlink {} \;)"
        if grep -qE '^/|(^|/)\.\.(/|$)' <<<"${links}"; then
            echo "ERROR: ${asset} links outside its own directory." >&2
            exit 1
        fi
    fi
    if ! "${app}.new/AppRun" --version >/dev/null; then
        echo "ERROR: the downloaded launcher does not run on this machine." >&2
        exit 1
    fi
    [ -d "${app}" ] && mv "${app}" "${app}.old"
    mv "${app}.new" "${app}"
    ln -sfn "${app}/AppRun" "${INSTALL_DIR}/saturn"
    rm -rf "${app}.old" || echo "NOTE: could not remove ${app}.old" >&2
else
    echo "→ installing AppImage to ${INSTALL_DIR}/saturn"
    # Same-directory rename: replaces a running `saturn` without ETXTBSY.
    staged="${INSTALL_DIR}/.saturn.tmp.$$"
    cp "${tmp}/${asset}" "${staged}"
    chmod 755 "${staged}"
    mv -f "${staged}" "${INSTALL_DIR}/saturn"
fi

echo "→ verifying"
"${INSTALL_DIR}/saturn" --version

# drun may have a different PATH than the installing shell.
register_desktop() {
    local exe root data entry line
    exe="$(cd "$INSTALL_DIR" && pwd)/saturn" || return 1
    [[ "$exe" != *[$'\r\n\t"\\$`']* ]] || return 1
    if [ "$use_tarball" = 1 ]; then
        root="$DATA_HOME/app"
    else
        root="$tmp/squashfs-root"
        (cd "$tmp" && "$exe" --appimage-extract saturn.svg >/dev/null &&
            "$exe" --appimage-extract saturn.desktop >/dev/null) || return 1
    fi
    data="${XDG_DATA_HOME:-$HOME/.local/share}"
    install -Dm644 "$root/saturn.svg" "$data/icons/hicolor/scalable/apps/saturn.svg" || return 1
    entry="$tmp/saturn.desktop"
    while IFS= read -r line; do
        case "$line" in
            Exec=*) printf 'Exec="%s"\n' "${exe//%/%%}" ;;
            *) printf '%s\n' "$line" ;;
        esac
    done < "$root/saturn.desktop" > "$entry" || return 1
    install -Dm644 "$entry" "$data/applications/saturn.desktop"
}

# A copy, because Spotlight does not index a link; it only starts the launcher.
register_app() {
    local dest="$HOME/Applications/Saturn.app" stage="$HOME/Applications/.saturn-install" rc
    if [ -e "${dest}" ] && [ ! -L "${dest}" ] && ! grep -qsF com.zer0dot.saturn "${dest}/Contents/Info.plist"; then
        echo "NOTE: ${dest} is a different app and was left alone." >&2
        return 0
    fi
    # Renamed into place: a copy cut short would pass for another app.
    rm -rf "${stage}" && mkdir -p "${stage}/old" &&
        cp -R "${app}/libexec/Saturn.app" "${stage}/Saturn.app" &&
        { [ ! -e "${dest}" ] && [ ! -L "${dest}" ] || mv "${dest}" "${stage}/old/"; } &&
        mv "${stage}/Saturn.app" "${dest}" && echo "→ added ${dest}"
    rc=$?
    rm -rf "${stage}"
    return "${rc}"
}

if [ "${OS}" = "Darwin" ]; then
    register_app || echo "NOTE: could not add ~/Applications/Saturn.app; use the saturn command." >&2
else
    register_desktop || echo "NOTE: desktop shortcut unavailable; use the saturn command." >&2
fi

start="saturn"
case ":${PATH}:" in
*":${INSTALL_DIR}:"*) ;;
*)
    echo ""
    rc=""
    if [ "${OS}" = "Darwin" ]; then
        case "${SHELL:-}" in
        */zsh) rc=".zshrc" ;;
        */bash) rc=".bash_profile" ;;
        *) rc="other" ;;
        esac
    fi
    if [ "${rc}" = "other" ]; then
        echo "NOTE: ${INSTALL_DIR} is not on your PATH. Add it in your shell's settings."
    else
        echo "NOTE: ${INSTALL_DIR} is not on your PATH. Add it:"
        if [ -n "${rc}" ]; then
            echo "  echo 'export PATH=\"${INSTALL_DIR}:\$PATH\"' >> ~/${rc} && source ~/${rc}"
        else
            echo "  export PATH=\"${INSTALL_DIR}:\$PATH\""
        fi
    fi
    ;;
esac

if [ "${OS}" = "Darwin" ]; then
    found="$(command -v saturn || true)"
    # The bare name must start this copy, not another one or none.
    if ! [ "${found}" -ef "${INSTALL_DIR}/saturn" ]; then
        start="$(printf '%q' "${INSTALL_DIR}/saturn")"
        if [ -n "${found}" ]; then
            echo ""
            echo "NOTE: another saturn is on your PATH: ${found}"
        fi
        case "${found}" in
        */homebrew/*) echo "  Homebrew no longer updates Saturn. Remove that copy: brew uninstall saturn" ;;
        esac
    fi
fi

echo ""
echo "✓ installed. Start Saturn with:  ${start} up"
echo "  (runs natively and downloads its runtime bundle on first start;"
echo "   '${start} --vm up' boots the isolated microVM instead)"
}
