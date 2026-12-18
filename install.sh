#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTS_DIR="$REPO_DIR/dots"
BACKUP_ROOT="$HOME/.dotfiles-backup"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR=""

DRY_RUN=false
UNLINK=false
PACKAGES=()

usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS] [PACKAGE...]

Symlink dotfiles from dots/<package>/ into \$HOME at the file level.
Preserves untracked runtime files inside shared directories (e.g. ~/.config/fish).

Options:
  --dry-run    Show planned actions without modifying \$HOME
  --unlink     Remove symlinks in \$HOME pointing into this repo's dots/
  -h, --help   Show this help message

Arguments:
  PACKAGE      Optional package names under dots/ (defaults to all packages)
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --unlink)
            UNLINK=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        -*)
            echo "Error: Unknown option '$1'" >&2
            usage >&2
            exit 1
            ;;
        *)
            PACKAGES+=("$1")
            shift
            ;;
    esac
done

if [[ ! -d "$DOTS_DIR" ]]; then
    echo "Error: '$DOTS_DIR' does not exist." >&2
    exit 1
fi

if [[ ${#PACKAGES[@]} -eq 0 ]]; then
    while IFS= read -r -d '' dir; do
        PACKAGES+=("$(basename "$dir")")
    done < <(find "$DOTS_DIR" -mindepth 1 -maxdepth 1 -type d -print0 | LC_ALL=C sort -z)
fi

if [[ ${#PACKAGES[@]} -eq 0 ]]; then
    echo "No packages found under $DOTS_DIR."
    exit 0
fi

linked=0
skipped=0
backed_up=0
unlinked=0
errors=0

ensure_backup_dir() {
    if [[ -z "$BACKUP_DIR" ]]; then
        BACKUP_DIR="$BACKUP_ROOT/$TIMESTAMP"
        if [[ "$DRY_RUN" == false ]]; then
            mkdir -p "$BACKUP_DIR"
        fi
    fi
}

process_unlink() {
    local src="$1"
    local target="$2"
    local rel="$3"
    local src_real
    src_real="$(readlink -f "$src")"

    if [[ -L "$target" ]]; then
        local target_real
        target_real="$(readlink -f "$target" 2>/dev/null || true)"
        if [[ "$target_real" == "$src_real" ]]; then
            if [[ "$DRY_RUN" == true ]]; then
                echo "[DRY-RUN] UNLINK ~/$rel"
            else
                rm "$target"
                echo "[UNLINKED] ~/$rel"
            fi
            ((unlinked += 1))
        else
            echo "[SKIP] ~/$rel points elsewhere ($target_real)"
            ((skipped += 1))
        fi
    elif [[ -e "$target" ]]; then
        echo "[SKIP] ~/$rel is not a symlink"
        ((skipped += 1))
    else
        ((skipped += 1))
    fi
}

process_link() {
    local src="$1"
    local target="$2"
    local rel="$3"
    local src_real
    src_real="$(readlink -f "$src")"

    if [[ -L "$target" ]]; then
        local target_real
        target_real="$(readlink -f "$target" 2>/dev/null || true)"
        if [[ "$target_real" == "$src_real" ]]; then
            echo "[OK] ~/$rel"
            ((skipped += 1))
            return
        fi
    fi

    if [[ -e "$target" || -L "$target" ]]; then
        if [[ -d "$target" && ! -L "$target" ]]; then
            echo "[ERROR] ~/$rel exists as a directory; cannot replace with file symlink" >&2
            ((errors += 1))
            return
        fi
        ensure_backup_dir
        local backup_path="$BACKUP_DIR/$rel"
        if [[ "$DRY_RUN" == true ]]; then
            echo "[DRY-RUN] BACKUP ~/$rel -> $backup_path"
        else
            mkdir -p "$(dirname "$backup_path")"
            mv "$target" "$backup_path"
            echo "[BACKUP] ~/$rel -> $backup_path"
        fi
        ((backed_up += 1))
    fi

    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY-RUN] LINK ~/$rel -> $src"
    else
        mkdir -p "$(dirname "$target")"
        ln -s "$src" "$target"
        echo "[LINKED] ~/$rel -> $src"
    fi
    ((linked += 1))
}

for pkg in "${PACKAGES[@]}"; do
    pkg_dir="$DOTS_DIR/$pkg"
    if [[ ! -d "$pkg_dir" ]]; then
        echo "Error: Package '$pkg' not found in $DOTS_DIR" >&2
        ((errors += 1))
        continue
    fi

    echo "==> Package: $pkg"
    while IFS= read -r -d '' src; do
        rel="${src#"$pkg_dir/"}"
        target="$HOME/$rel"
        if [[ "$UNLINK" == true ]]; then
            process_unlink "$src" "$target" "$rel"
        else
            process_link "$src" "$target" "$rel"
        fi
    done < <(find "$pkg_dir" \( -type f -o -type l \) -print0 | LC_ALL=C sort -z)
done

echo ""
echo "Summary:"
if [[ "$UNLINK" == true ]]; then
    echo "  Unlinked: $unlinked"
    echo "  Skipped:  $skipped"
else
    echo "  Linked:    $linked"
    echo "  Already OK:$skipped"
    echo "  Backed up: $backed_up"
    if [[ -n "$BACKUP_DIR" ]]; then
        echo "  Backup dir: $BACKUP_DIR"
    fi
fi
echo "  Errors:    $errors"

if [[ $errors -gt 0 ]]; then
    exit 1
fi
