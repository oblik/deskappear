<p align="center"><img src=".github/icon.png" width="160" alt="Deskappear icon: a blue folder peeking over a hill"></p>

# Deskappear

Triple-click the empty desktop to hide your icons. Triple-click again to bring them back.

A tiny native Mac app (macOS 14 or later) by [Oblik](https://oblik.studio). It has no menu bar icon, and a
Dock icon only while its window is open. No tracking, no data collected: the app has no networking code.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/window-dark.png">
    <img src=".github/window-light.png" width="336" alt="The Deskappear window, with a Hide icons button, an Open at login switch and a Quit button">
  </picture>
</p>

- **Closing the window** leaves the app running. Open the app again to bring the window back.
- **Quit** stops it, and triple-clicking does nothing until you open the app again.

Website: [deskappear.com](https://deskappear.com)

## Install

There is no ready-made download yet. Until there is, you can build it yourself with Xcode 26 or later:

    git clone https://github.com/oblik/deskappear.git
    cd deskappear
    ./build.sh
    cp -R dist/Deskappear.app /Applications/
    open /Applications/Deskappear.app

## Raycast and other launchers

Opening `deskappear://toggle` hides or shows the icons, starting the app if needed. In Raycast, save it
as a Quicklink and give it a hotkey.

## Good to know

- Triple-clicking directly on a file opens it, as a double-click does, and also toggles the icons.
- While icons are hidden, a copy of your wallpaper covers them, so right-clicking the desktop or dropping
  files on it does nothing.
- With a video wallpaper, or one that changes through the day, icons still appear during Show Desktop.

## Licence

The code is available under the [MIT licence](LICENSE). The Oblik logo (`App/oblik.svg`), the Deskappear icon
and its artwork (`AppIcon.icns`, `looks-compact/` and `.github/`) are not covered by it and remain
© Oblik Studio Ltd., all rights reserved.
