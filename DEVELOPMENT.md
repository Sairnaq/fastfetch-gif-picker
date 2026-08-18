# Fastfetch GIF Picker — Build Log

## Purpose

Create an Omarchy/Quickshell overlay that feels like a small Discord-style GIF
picker. It should display animated GIF thumbnails from a local library, let the
user search them, and use a star as the single action for "include this GIF in
Fastfetch's random rotation".

## User-facing behavior

- Open from **Omarchy menu → Style → Fastfetch GIFs**.
- Browse and search locally stored animated GIFs.
- Click a star, or press `Space`, to add/remove that GIF from Fastfetch's active
  rotation.
- `Enter` previews the selected GIF in Fastfetch; `Escape` closes the picker.
- A starred GIF is present in `~/.config/fastfetch/gifs/`.
- An unstarred GIF remains in the library, so it can be restored later.

## Storage model

```
~/.local/share/fastfetch-gif-picker/library/   # Full local GIF library
~/.config/fastfetch/gifs/                      # Starred GIFs only; Fastfetch reads *.gif here
~/.config/omarchy/plugins/fastfetch-gif-picker/ # This plugin's UI and manager
```

The manager will create symbolic links in the active Fastfetch directory. This
avoids duplicating GIF files while still letting the existing Fastfetch glob
(`~/.config/fastfetch/gifs/*.gif`) work unchanged.

## Confirmed platform facts

- Omarchy 4.0.0-1 uses Quickshell 0.3.0.
- User shell plugins live in `~/.config/omarchy/plugins/<id>/` and hot-reload.
- An overlay plugin needs `manifest.json`, `kinds: ["overlay"]`, and an
  `entryPoints.overlay` QML file.
- The existing `omarchy.emojis` overlay is the implementation reference for
  full-screen overlays, keyboard handling, filtering, and theme tokens.
- `AnimatedImage` in QML will be used for animated local GIF previews.
- The existing Fastfetch configuration already selects random files from
  `~/.config/fastfetch/gifs/*.gif` using `kitty-icat`.

## Current status

**Phase: True Transparent (Alpha) GIFs & Sticker Support Implemented.**

Implemented files:

- `manifest.json` — registers the `fastfetch-gif-picker` overlay plugin.
- `ffgif-manager` — standard-library Python manager handling:
  - `bootstrap`: migrates existing active GIFs into the library and creates symlinks in `~/.config/fastfetch/gifs/`.
  - `list`: outputs JSON records `{name, path, starred}`.
  - `toggle <name>`: creates or removes the active-directory symlink to star/unstar.
  - `delete <name>`: moves a GIF to recoverable private trash (`~/.local/share/fastfetch-gif-picker/trash/`) and removes any active symlink.
  - `preview <name>`: launches a temporary terminal running Fastfetch with the selected GIF.
  - `search-tenor <query> [--page <N>]`: scrapes Tenor's structured JSON endpoint, prioritizing transparent GIF formats:
    - **Thumbnails**: uses `tinygif_transparent` (`AAAAj`) so preview tiles have true alpha transparency.
    - **Downloads**: fetches `gif_transparent` (`AAAAi`) so Fastfetch displays clean transparent animations without black/white letterbox boxes.
  - `import-url <url> [--star]`: automatically resolves direct URLs and Tenor view pages to full-resolution transparent `AAAAi` versions where available.
  - `import-clipboard`: imports a URL from Wayland clipboard via `wl-paste`.
- `Picker.qml` — Discord-style Quickshell overlay UI:
  - **Tabs**: `[★ My GIFs (N)]` and `[🌐 Tenor Search]`, switchable by clicking or pressing `Tab`.
  - **✨ Stickers Category Pill**: Quick 1-click discovery tag for transparent stickers and cutout GIFs.
  - **True Alpha Rendering**: Transparent GIFs seamlessly blend into the dark theme surface without artificial white/black bounding backgrounds.
  - **Multi-Page Tenor Pagination**: `[  Load More GIFs ]` footer button + `PageDown` keyboard shortcut.
  - **Live Debounced Search**: 320ms debounce timer automatically queries Tenor as you type in the search bar.
  - **Clickable Trash Button**: Each local GIF tile has a direct trash button (``) that highlights red on hover.
  - **Immediate Delete Handling**: Pressing `Delete` key instantly removes tiles.

The Omarchy menu has **Style → Fastfetch GIFs** (`style.fastfetch-gifs`).

Verification completed:

```bash
python3 -m py_compile ~/.config/omarchy/plugins/fastfetch-gif-picker/ffgif-manager
python3 ~/.config/omarchy/plugins/fastfetch-gif-picker/ffgif-manager search-tenor "cat transparent"
python3 ~/.config/omarchy/plugins/fastfetch-gif-picker/ffgif-manager search-tenor "dance stickers"
omarchy-shell shell rescanPlugins
omarchy restart shell
```

All commands exited cleanly with code 0.

## Implementation steps

1. **Done:** Add `manifest.json` for plugin ID `fastfetch-gif-picker`.
2. **Done:** Add `ffgif-manager` (Python, standard library) with `bootstrap`, `list`, `toggle`, `preview`, `delete`, `search-tenor`, and `import-url`.
3. **Done:** Prioritize transparent alpha formats (`tinygif_transparent` / `gif_transparent` / `AAAAi` / `AAAAj`) in `ffgif-manager`.
4. **Done:** Add multi-page `--page` query resolution in `ffgif-manager`.
5. **Done:** Redesign `Picker.qml` with Discord-style live debounced search, tab switcher, category pills (`✨ Stickers`), and responsive grid.
6. **Done:** Add `[  Load More GIFs ]` footer and `PageDown` keyboard shortcut in `Picker.qml`.
7. **Done:** Fix `Delete` key event interception and add visible `` trash buttons on local GIF cards.
8. **Done:** Add user menu entry to `~/.config/omarchy/extensions/omarchy-menu.jsonc`.
9. **Done:** Verify hot-reload & live summon through Omarchy shell IPC.

## Current controls

- **Typing in Search Bar**:
  - In **Tenor Tab**: automatically live-searches Tenor after typing stops (320ms debounce).
  - In **My GIFs Tab**: live-filters local library by name.
- **Tab**: switch between **My GIFs** and **Tenor Search**.
- **PageDown** or **Click "Load More GIFs"**: loads the next page of 30 GIFs in Tenor search mode.
- **Click `✨ Stickers` or category pills**: instant search for transparent stickers or topics.
- **Click or Space on a Tenor tile**: downloads, saves to library, and stars for Fastfetch rotation.
- **Click or Space on a Local tile**: toggles star on/off for Fastfetch rotation.
- **Delete key / Click  icon**: deletes selected local GIF into recoverable trash with instant UI removal.
- **Enter**:
  - In Tenor: downloads & stars selected GIF.
  - In My GIFs: opens temporary Fastfetch terminal preview.
- **Ctrl+V**: imports copied GIF URL from clipboard.
- **Escape**: clears search bar, or closes overlay if already empty.

## Manual launch while validating

```bash
omarchy shell shell rescanPlugins
omarchy shell shell summon fastfetch-gif-picker
```

Or open from **Omarchy menu → Style → Fastfetch GIFs**.

## Resume instructions

Read this file first, then inspect the plugin folder and run:

```bash
find ~/.config/omarchy/plugins/fastfetch-gif-picker -maxdepth 2 -type f -print
python3 ~/.config/omarchy/plugins/fastfetch-gif-picker/ffgif-manager list
```

Do not modify `/usr/share/omarchy/`; all implementation belongs in this user
plugin folder.
