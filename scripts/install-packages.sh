#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG_DIR="$REPO_DIR/packages"

DRY_RUN=false
DO_NATIVE=true
DO_AUR=true
DO_FLATPAK=true
FILTER_SET=false

usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Install packages saved in packages/{native,aur,flatpak}.txt.

Options:
  --dry-run       Show commands without installing packages
  --native-only   Only install native pacman packages
  --aur-only      Only install AUR packages
  --flatpak-only  Only install Flatpak apps
  -h, --help      Show this help message
EOF
}

enable_only() {
    if [[ "$FILTER_SET" == false ]]; then
        DO_NATIVE=false
        DO_AUR=false
        DO_FLATPAK=false
        FILTER_SET=true
    fi
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --native-only)
            enable_only
            DO_NATIVE=true
            shift
            ;;
        --aur-only)
            enable_only
            DO_AUR=true
            shift
            ;;
        --flatpak-only)
            enable_only
            DO_FLATPAK=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Error: Unknown option '$1'" >&2
            usage >&2
            exit 1
            ;;
    esac
done

read_pkg_list() {
    local file="$1"
    grep -vE '^\s*(#|$)' "$file" || true
}

if [[ "$DO_NATIVE" == true && -f "$PKG_DIR/native.txt" ]]; then
    mapfile -t native_pkgs < <(read_pkg_list "$PKG_DIR/native.txt")
    if [[ ${#native_pkgs[@]} -gt 0 ]]; then
        echo "==> Native packages (${#native_pkgs[@]})"
        if [[ "$DRY_RUN" == true ]]; then
            echo "[DRY-RUN] sudo pacman -S --needed <${#native_pkgs[@]} packages from packages/native.txt>"
        else
            sudo pacman -S --needed "${native_pkgs[@]}"
        fi
    fi
fi

if [[ "$DO_AUR" == true && -f "$PKG_DIR/aur.txt" ]]; then
    mapfile -t aur_pkgs < <(read_pkg_list "$PKG_DIR/aur.txt")
    if [[ ${#aur_pkgs[@]} -gt 0 ]]; then
        aur_helper=""
        if command -v paru >/dev/null 2>&1; then
            aur_helper="paru"
        elif command -v yay >/dev/null 2>&1; then
            aur_helper="yay"
        fi

        echo "==> AUR/foreign packages (${#aur_pkgs[@]})"
        if [[ -z "$aur_helper" ]]; then
            echo "Warning: Neither paru nor yay is installed; skipping AUR packages." >&2
        elif [[ "$DRY_RUN" == true ]]; then
            echo "[DRY-RUN] $aur_helper -S --needed ${aur_pkgs[*]}"
        else
            "$aur_helper" -S --needed "${aur_pkgs[@]}"
        fi
    fi
fi

if [[ "$DO_FLATPAK" == true && -f "$PKG_DIR/flatpak.txt" ]]; then
    mapfile -t flatpak_apps < <(read_pkg_list "$PKG_DIR/flatpak.txt")
    if [[ ${#flatpak_apps[@]} -gt 0 ]]; then
        echo "==> Flatpak apps (${#flatpak_apps[@]})"
        if ! command -v flatpak >/dev/null 2>&1; then
            echo "Warning: flatpak is not installed; skipping Flatpak apps." >&2
        else
            for app_id in "${flatpak_apps[@]}"; do
                if [[ "$DRY_RUN" == true ]]; then
                    echo "[DRY-RUN] flatpak install -y --noninteractive $app_id"
                else
                    if ! flatpak install -y --noninteractive "$app_id"; then
                        echo "Warning: Failed to install '$app_id' (custom Flatpak remote/origin may need to be added first)." >&2
                    fi
                fi
            done
        fi
    fi
fi
