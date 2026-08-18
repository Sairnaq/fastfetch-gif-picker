# Fastfetch GIF Picker

An interactive, Discord-style animated GIF and sticker picker plugin for **Omarchy**, **Fastfetch**, and standalone **Wayland / Niri** setups.

---

## 🌟 Key Features

* **⚡ Real-Time Live Search**: Instant asynchronous query search against the Tenor API with typing debouncing.
* **📜 Discord-Style Infinite Pagination**: Smooth multi-page scrolling with cursor preservation.
* **✨ Transparent GIF / Sticker Priority**: Prioritizes transparent background GIFs and stickers for clean, borderless terminal renders.
* **🏷️ Category Quick Filters**: Preset pills for trending, anime, retro, gaming, pixel art, and reactions.
* **⌨️ Keyboard-First Navigation**:
  * **Arrow keys / Mouse**: Seamless navigation through the grid.
  * **`Enter`**: Download and apply the chosen GIF to Fastfetch.
  * **`Delete` / `Backspace`**: Remove customized GIFs.
  * **`Escape`**: Dismiss the picker.

---

## 🖥️ Terminal Compatibility Matrix

Fastfetch uses modern terminal graphics protocols (Kitty Graphics, Sixel, and iTerm2) to render high-resolution images and GIFs:

| Terminal Emulator | Image Protocol | Transparent GIF Support | Experience |
| :--- | :---: | :---: | :--- |
| **Kitty** | Kitty Graphics Protocol | 🟢 Full Native | **Best** (Hardware accelerated, perfect transparency) |
| **Ghostty** | Kitty Graphics Protocol | 🟢 Full Native | **Best** (Fast, crisp borderless renders) |
| **WezTerm** | Kitty / Sixel / iTerm2 | 🟢 Full Native | **Excellent** |
| **Foot** | Sixel Graphics | 🟢 Full Native | **Excellent** (Fast Wayland terminal) |
| **Konsole** *(KDE 6+)* | Kitty Graphics Protocol | 🟢 Supported | **Great** |
| **Alacritty** *(vanilla)* | None (Text-only) | 🟡 Fallback via Chafa | Renders via Unicode half-blocks (requires `chafa`) |
| **GNOME Terminal / Ptyxis** | None | 🟡 Fallback via Chafa | Renders via Unicode half-blocks (requires `chafa`) |

> 💡 **Recommendation**: For the intended pixel-perfect, borderless aesthetic, use a modern terminal with native graphics support (**Kitty**, **Ghostty**, **Foot**, or **WezTerm**).

---

## 🚀 Installation & Usage

### 🅰️ For Omarchy Users (Default Shell Plugin)
1. Clone directly into your Omarchy plugins directory:
   ```bash
   git clone https://github.com/Sairnaq/fastfetch-gif-picker.git ~/.config/omarchy/plugins/fastfetch-gif-picker
   omarchy-shell shell restart
   ```
2. The picker is automatically integrated into Omarchy's overlay system.

---

### 🅱️ For CachyOS, Niri & Noctalia Users

CachyOS Niri ships with **Noctalia** as its desktop shell. You have two easy ways to use this tool:

#### 1. Graphical Overlay in Niri (via Quickshell runtime)
Wayland Layer Shell allows modal overlays to run alongside Noctalia without replacing it!
1. Install Quickshell:
   ```bash
   sudo pacman -S quickshell   # or yay -S quickshell
   ```
2. Clone the repository:
   ```bash
   git clone https://github.com/Sairnaq/fastfetch-gif-picker.git ~/fastfetch-gif-picker
   ```
3. Add a shortcut to your Niri configuration (`~/.config/niri/config.kdl`):
   ```kdl
   binds {
       Mod+Shift+G { spawn "quickshell" "-p" "/home/YOUR_USER/fastfetch-gif-picker/Picker.qml"; }
   }
   ```
   *Pressing `Mod + Shift + G` will pop up the translucent Discord-style GIF picker on top of your workspace, let you choose a GIF, and dismiss automatically.*

#### 2. Interactive Terminal UI (`ffgif-tui`) (Zero GUI Dependencies)
If you prefer not to install Quickshell:
```bash
cd ~/fastfetch-gif-picker
./ffgif-tui
```
*Enter any search term (e.g. `anime`, `cyberpunk`, `pixel art`), and choose a number to apply it instantly to Fastfetch.*

#### 3. Direct CLI Mode
```bash
# Search Tenor
./ffgif-manager search-tenor "pixel art"

# Select and apply GIF by URL
./ffgif-manager select-url "<URL>"

# Remove custom GIF
./ffgif-manager remove
```

---

## 📁 Repository Structure

```
fastfetch-gif-picker/
├── Picker.qml         # QML Layer Shell overlay & grid view
├── ffgif-manager      # Python CLI backend for Tenor API & Fastfetch management
├── ffgif-tui          # Interactive Terminal UI search & apply script
├── manifest.json      # Omarchy plugin manifest
├── install.sh         # Automated installer script
└── README.md          # Documentation
```
