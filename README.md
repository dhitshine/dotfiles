# Dotfiles

Personal Arch Linux dotfiles for Hyprland (0.55+ Lua config), Quickshell, Kitty, Neovim, Starship, Fastfetch, and GTK.

## Contents

| Path | Target | Description |
| --- | --- | --- |
| [hypr/](hypr/) | `~/.config/hypr` | Hyprland (Lua), `hypridle`, `hyprlock`, and `hyprpaper` |
| [quickshell/](quickshell/) | `~/.config/quickshell` | Material 3 bar, launcher, notifications, OSD, screenshot selector, and popups |
| [kitty/](kitty/) | `~/.config/kitty` | Kitty terminal with JetBrainsMono Nerd Font and Thayer Bright theme |
| [nvim/](nvim/) | `~/.config/nvim` | Neovim on NvChad `v2.5` with `lazy.nvim`, LSP, Telescope, and `conform.nvim` |
| [starship.toml](starship.toml) | `~/.config/starship.toml` | Starship shell prompt |
| [fastfetch/](fastfetch/) | `~/.config/fastfetch` | Fastfetch layout (`minimal.jsonc`) and logo assets |
| [gtk-3.0/](gtk-3.0/) | `~/.config/gtk-3.0` | GTK 3 dark theme (`adw-gtk3-dark`), icons, cursor, and bookmarks |
| [gtk-4.0/](gtk-4.0/) | `~/.config/gtk-4.0` | GTK 4 dark theme (`adw-gtk3-dark`) and stylesheet links |
| [wlogout/](wlogout/) | `~/.config/wlogout` | Legacy Catppuccin Mocha logout menu |

## Dependencies

- **Desktop:** `hyprland` (0.55+), `hyprpaper`, `hypridle`, `hyprlock`, `quickshell`, `polkit-gnome`, `udiskie`, `easyeffects`
- **Apps and CLI:** `kitty`, `nautilus`, `zsh`, `btop`, `neovim` (0.11+), `starship`, `fastfetch`, `ripgrep`, `stylua`
- **System and media:** `pipewire`, `wireplumber`, `pavucontrol`, `networkmanager`, `nm-connection-editor`, `bluez`, `blueman`, `upower`, `brightnessctl`, `playerctl`, `cava`, `pacman-contrib`
- **Screenshots and notifications:** `grim`, `imagemagick`, `wl-clipboard`, `libnotify`, `swappy`, `tesseract`
- **Fonts and themes:** JetBrainsMono Nerd Font, Gabarito, Inter, `adw-gtk3-dark`, `WhiteSur-dark`, `BreezeX-Black`

## Main keybindings

Defined in [hypr/hyprland.lua](hypr/hyprland.lua):

| Keys | Action |
| --- | --- |
| `SUPER + Q` | Open Kitty |
| `SUPER + E` | Open Nautilus |
| `SUPER + R` | Toggle app launcher |
| `SUPER + A` | Toggle Wi-Fi popup |
| `SUPER + W` | Toggle power menu |
| `SUPER + C` | Close active window |
| `SUPER + V` | Toggle floating |
| `SUPER + 1`..`0` / `Left` / `Right` | Switch workspaces |
| `Print` / `CTRL + Print` | Screenshot (save and copy / copy only) |
| `SUPER + F1` | Toggle game mode passthrough |

## Notes

- There is no install script. Copy or symlink each entry to its target under `~/.config/`.
- Update machine-specific values before reusing on another host: monitor `eDP-1` in `hypr/` and `quickshell/Services.qml`, `/home/shine` paths in `fastfetch/minimal.jsonc`, `hypr/hyprpaper.conf`, and `gtk-3.0/bookmarks`, and `Vivobook` in `starship.toml`.
- `hypr/hyprland.conf`, `hypr/waybar_hypr_patch.*`, and `wlogout/` are kept as legacy fallbacks.
