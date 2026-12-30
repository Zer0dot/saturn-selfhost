#!/usr/bin/env bash
# Saturn has moved to https://github.com/Zer0dot/saturn. Install it with:
#   curl -fsSL https://raw.githubusercontent.com/Zer0dot/saturn/main/selfhost/package/install.sh | bash
#
# This script runs that installer, with your arguments and SATURN_* variables.
# SATURN_VERSION=0.3.8 or older installs from the releases kept here instead.
set -euo pipefail
{ # Parsed to the closing brace first, so a truncated download runs nothing.
echo "NOTE: Saturn has moved to https://github.com/Zer0dot/saturn" >&2

url="https://raw.githubusercontent.com/Zer0dot/saturn/main/selfhost/package/install.sh"
case "${SATURN_VERSION:-}" in
0.[0-2].* | 0.3.[0-8])
    # The last installer that downloads from this repository.
    url="https://raw.githubusercontent.com/Zer0dot/saturn-selfhost/b05cb8c43701168aa6aabf1f962ae34d9217c526/install.sh"
    echo "NOTE: Saturn ${SATURN_VERSION} is an old release and gets no updates." >&2
    ;;
*)
    echo "  Next time, install it with:  curl -fsSL ${url} | bash" >&2
    ;;
esac

tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT
# Saved to a file first: a failed or partial download must run nothing.
if ! curl --proto '=https' -fsSL --retry 3 -o "${tmp}/install.sh" "${url}"; then
    echo "ERROR: could not download ${url}; nothing was installed." >&2
    exit 1
fi
bash "${tmp}/install.sh" "$@"
exit
}
