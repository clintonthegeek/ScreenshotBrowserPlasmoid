# Screenshot Browser — KDE Plasma 6 Widget

A panel widget for KDE Plasma 6 that shows recent screenshots as a thumbnail grid. Click the panel icon to browse your latest screenshots, then drag and drop them directly into other applications.

## Features

- Thumbnail grid of recent screenshots from watched folders
- Drag-and-drop original images into any application
- JPEG export at two configurable quality levels (drag the Hi/Lo buttons)
- Multiple folder tabs with custom labels
- Right-click context menu: Open, Open Containing Folder, Copy File Path
- Pin-open button to keep the popup visible
- Configurable grid size and JPEG quality settings
- Defaults to `~/Pictures/Screenshots` with no configuration needed

## Dependencies

- KDE Plasma 6
- ImageMagick (`magick` command) — used for JPEG conversion

On Arch/Manjaro:

```sh
sudo pacman -S imagemagick
```

## Install from .plasmoid File

Download `screenshot-browser.plasmoid` from the [Releases](https://github.com/clintonthegeek/ScreenshotBrowserPlasmoid/releases) page or build it yourself (see below), then:

```sh
kpackagetool6 -t Plasma/Applet -i screenshot-browser.plasmoid
```

Or right-click your desktop/panel, choose **Add Widgets...**, click **Get New Widgets... > Install Widget From Local File**, and select the `.plasmoid` file.

## Install from KDE Store

In Plasma, right-click your desktop or panel, choose **Add Widgets... > Get New Widgets... > Download New Widgets**, and search for **Screenshot Browser**.

## Build / Package

```sh
./package.sh
```

This produces `screenshot-browser.plasmoid` in the project root. It is a zip of `plasmoids/screenshot-browser/package/` — the format expected by `kpackagetool6` and the KDE Store.

## Development Install

To symlink the package directory for live development:

```sh
kpackagetool6 -t Plasma/Applet -i plasmoids/screenshot-browser/package
```

Then restart plasmashell or log out/in to pick up changes.

## License

GPL-3.0-or-later
