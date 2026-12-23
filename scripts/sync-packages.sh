#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG_DIR="$REPO_DIR/packages"

mkdir -p "$PKG_DIR"

if ! command -v pacman >/dev/null 2>&1; then
    echo "Error: pacman not found." >&2
    exit 1
fi

pacman -Qqen | LC_ALL=C sort > "$PKG_DIR/native.txt"
pacman -Qqem | LC_ALL=C sort > "$PKG_DIR/aur.txt"

native_count="$(wc -l < "$PKG_DIR/native.txt")"
aur_count="$(wc -l < "$PKG_DIR/aur.txt")"

echo "Exported $native_count native packages -> packages/native.txt"
echo "Exported $aur_count AUR/foreign packages -> packages/aur.txt"

if command -v flatpak >/dev/null 2>&1; then
    flatpak list --app --columns=application | sed '/^$/d' | LC_ALL=C sort -u > "$PKG_DIR/flatpak.txt"
    flatpak_count="$(wc -l < "$PKG_DIR/flatpak.txt")"
    echo "Exported $flatpak_count Flatpak apps -> packages/flatpak.txt"
else
    : > "$PKG_DIR/flatpak.txt"
    echo "flatpak not installed; cleared packages/flatpak.txt"
fi
