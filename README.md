# Fastfetch GIF Picker for Omarchy

An interactive, Discord-style animated GIF and sticker picker plugin for **Omarchy** and **Fastfetch**.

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

## 🚀 Installation

### Automated Install
```bash
git clone https://github.com/Sairnaq/fastfetch-gif-picker.git ~/.config/omarchy/plugins/fastfetch-gif-picker
omarchy-shell shell restart
```

---

## 📁 Structure

```
fastfetch-gif-picker/
├── Picker.qml         # QML Layer Shell overlay & grid view
├── ffgif-manager      # Python CLI backend for Tenor API & Fastfetch management
├── manifest.json      # Omarchy plugin manifest
└── README.md          # Documentation
```
