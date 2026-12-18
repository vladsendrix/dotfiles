#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOTS_DIR="$REPO_DIR/dots"

if [[ ! -d "$DOTS_DIR" ]]; then
    echo "Error: '$DOTS_DIR' does not exist." >&2
    exit 1
fi

ok=0
issues=0

while IFS= read -r -d '' pkg_dir; do
    pkg="$(basename "$pkg_dir")"
    while IFS= read -r -d '' src; do
        rel="${src#"$pkg_dir/"}"
        target="$HOME/$rel"
        src_real="$(readlink -f "$src")"

        if [[ ! -e "$target" && ! -L "$target" ]]; then
            echo "[MISSING] ($pkg) ~/$rel"
            ((issues += 1))
        elif [[ ! -L "$target" ]]; then
            echo "[NOT A SYMLINK] ($pkg) ~/$rel"
            ((issues += 1))
        else
            target_real="$(readlink -f "$target" 2>/dev/null || true)"
            if [[ "$target_real" == "$src_real" ]]; then
                echo "[OK] ($pkg) ~/$rel"
                ((ok += 1))
            else
                echo "[WRONG TARGET] ($pkg) ~/$rel -> $target_real (expected $src_real)"
                ((issues += 1))
            fi
        fi
    done < <(find "$pkg_dir" \( -type f -o -type l \) -print0 | LC_ALL=C sort -z)
done < <(find "$DOTS_DIR" -mindepth 1 -maxdepth 1 -type d -print0 | LC_ALL=C sort -z)

echo ""
echo "Verified: $ok OK, $issues issues"

if [[ $issues -gt 0 ]]; then
    exit 1
fi
