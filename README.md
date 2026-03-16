# Colourblind App

A premium macOS Menu Bar application that identifies the color under the mouse cursor in real-time.

## Features
- **Real-time Identification**: Displays the name and hex code of the color under your mouse globally.
- **Menu Bar Access**: Quick view of the current color with a preview swatch.
- **Copy Shortcut**: Press `Opt + Cmd + C` to copy the color name and hex code to your clipboard instantly.
- **Global Support**: Works across all apps and the desktop.

## How to Run

1. Open your terminal in the `Colourblind` directory.
2. Run the following command to compile the app (requires Xcode command line tools):
   ```bash
   swiftc -o Colourblind ColourblindApp.swift ColorSampler.swift -framework SwiftUI -framework AppKit
   ```
3. Run the app:
   ```bash
   ./Colourblind
   ```

## Permissions Required
The first time you run the app, macOS will prompt for:
1. **Screen Recording**: Required to sample pixels from the screen globally.
2. **Accessibility**: Required for the global keyboard shortcut (`Opt + Cmd + C`).

Please grant these permissions in **System Settings > Privacy & Security** to ensure full functionality.
