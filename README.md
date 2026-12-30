<p align="center"><img src=".github/icon.png" width="160" alt="Deskappear icon: a blue folder peeking over a hill"></p>

# Deskappear

Triple-click the empty desktop to hide your icons. Triple-click again to bring them back.

A tiny native Mac app (macOS 14 or later) by [Oblik](https://oblik.studio). It has no menu bar icon, and a
Dock icon only while its window is open. No tracking, no data collected. The only thing
it goes online for is its own updates, and you can switch that off.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/window-dark.png">
    <img src=".github/window-light.png" width="336" alt="The Deskappear window, with a Hide icons button, switches for Open at login and Update automatically, and a hotkey setting">
  </picture>
</p>

- **Hotkey** hides and shows the icons from any app. Pick your own; there is none until you do.
- **Closing the window** asks whether to keep the app running in the background or quit. Open it again to bring the window back.

Website: [deskappear.com](https://deskappear.com)

## Install

1. [Download Deskappear](https://github.com/oblik/deskappear/releases/latest/download/Deskappear.dmg), open it and
   drag the app to Applications.
2. Open Deskappear. macOS says "Deskappear" Not Opened, because Apple hasn't checked this version. Click **Done**.
3. Go to **System Settings > Privacy & Security**, scroll down to Security and click **Open Anyway**. The button
   stays there for about an hour after you tried to open the app.

You only do this once. Updates install themselves without asking again.

Or build it yourself, with Xcode 26 or later:

    git clone https://github.com/oblik/deskappear.git
    cd deskappear
    ./build.sh
    cp -R dist/Deskappear.app /Applications/
    open /Applications/Deskappear.app

## Updates

When it starts, and then about once a day, the app downloads one small file from this repository's latest
release. It sends no name, no identifier and not even its own version. As with any download, GitHub sees your
IP address. If the file names a newer version, the app downloads it, checks that it is signed with our key,
and restarts quietly while its window is closed. Switch off **Update automatically** and it never goes online.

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
