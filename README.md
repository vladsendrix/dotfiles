# Dotfiles (`cachyos-niri`)

Personal CachyOS Linux + Niri + Noctalia + Fish configuration and package lists.

> The legacy X11 (`bspwm` / `sxhkd`) setup is preserved on the `master` branch.

## Structure

```text
.
├── dots/               # Stow-compatible packages mirrored to $HOME
│   ├── alacritty/
│   ├── autostart/
│   ├── bash/
│   ├── btop/
│   ├── fish/
│   ├── fontconfig/
│   ├── gaming/         # MangoHud, vkBasalt, lsfg-vk, goverlay
│   ├── ghostty/
│   ├── git/
│   ├── gtk/
│   ├── helix/
│   ├── micro/
│   ├── mime/
│   ├── niri/
│   ├── noctalia/
│   ├── opencode/
│   ├── paru/
│   ├── systemd/
│   ├── zed/
│   └── zsh/
├── packages/           # Exported package lists (native, AUR, Flatpak)
├── scripts/            # Helper scripts for package sync and link checks
└── install.sh          # Zero-dependency file-level symlinker
```

## Day-to-Day Usage

- **Link all configs** (backs up any conflicting existing files to `~/.dotfiles-backup/<timestamp>/`):
  ```bash
  ./install.sh
  ```
- **Preview or link specific packages:**
  ```bash
  ./install.sh --dry-run
  ./install.sh niri fish
  ```
- **Verify all symlinks are intact** (useful after GUI apps like Noctalia or Zed rewrite config files):
  ```bash
  ./scripts/check-links.sh
  ```
- **Refresh package lists** after installing/removing packages:
  ```bash
  ./scripts/sync-packages.sh
  ```

### GNU Stow Compatibility

The `dots/` layout also works with GNU Stow if you prefer using it directly (use `--no-folding` so shared directories like `~/.config/fish` don't get folded into a directory symlink):

```bash
stow -d dots -t ~ --no-folding niri fish
```

## Fresh Machine Bootstrap

```bash
git clone -b cachyos-niri https://github.com/vladsendrix/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
./scripts/install-packages.sh
./install.sh
```

> **Note:** Custom Flatpak origins (e.g., local/third-party `.flatpakref` remotes) must be configured before `install-packages.sh` can restore those specific Flatpak apps.

## Privacy Note

Before pushing changes to a public remote, review `dots/noctalia/.config/noctalia/settings.json` (`location.name`) and `dots/git/.gitconfig` (`user.email`) to confirm you are comfortable having them in git history.
