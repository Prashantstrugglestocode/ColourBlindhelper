# 🎨 Colourblind
**The Professional macOS Accessibility Utility for Designers & Developers.**

Colourblind is a premium Menu Bar application that transforms how you perceive and identify colors on your screen. Built with a focus on real-world accessibility, it provides intuitive, memorable, and precision-grade color analysis for everyone.

---

## ✨ Key Features

### 💎 Emoji-Centric Identity
Stop guessing the difference between "Dark Slate" and "Charcoal". Colourblind maps over **150+ colors** to recognizable concepts and emojis:
- 🍅 **Angry Tomato** (Red)
- 🥷 **Ninja Stealth** (Black)
- 🌊 **Chill Ocean** (Blue)
- 🤫 **Midnight Secret** (Indigo)

### 🔍 Precision Loupe (Magnifier)
Identify colors with pixel-perfect accuracy. A **9x9 magnifier grid** follows your cursor, allowing you to sample precise pixels on even the most complex UIs.

### ♿ Accessibility First: WCAG 2.1 Analysis
Real-time **contrast ratio calculations** vs. white and black backgrounds. Includes instant **AA/AAA Pass/Fail** indicators to ensure your designs meet global accessibility standards.

### 👁️ Vision Simulation
See what your users see. Simulate **Protanopia**, **Deuteranopia**, and **Tritanopia** in real-time. The "Perceived As" preview helps you understand color collisions instantly.

### 📜 Smart Color History
Built-in **Recently Picked** carousel stores your last 12 samples. Tap any entry to instantly restore its full technical details and correlations.

### 📤 Professional Share Cards
Generate beautifully formatted Markdown summaries of any color—including name, hex, RGB, HSL, and contrast data—perfect for developer handoffs or design specs.

---

## 🚀 Getting Started

### Installation & Build

1. Clone the repository: `git clone git@github.com:Prashantstrugglestocode/ColourBlindhelper.git`
2. Compile the native companion using Swift (requires macOS 14.0+):
   ```bash
   swiftc -o Colourblind ColourblindApp.swift ColorSampler.swift \
   -framework SwiftUI -framework AppKit -framework ScreenCaptureKit \
   -target arm64-apple-macos14.0
   ```
3. Launch the app:
   ```bash
   ./Colourblind
   ```

### Permissions
To function globally, Colourblind requires:
- **Screen Recording**: To sample pixel data from across your desktop.
- **Accessibility**: To enable the global **Opt + Cmd + C** shortcut.

---

## 🛠️ Usage
- **Sample**: Move your mouse. The Menu Bar icon and emoji update in real-time.
- **Copy**: Press `Opt + Cmd + C` to copy the full identity card to your clipboard.
- **Analyze**: Open the Menu Bar popover to access the Loupe, History, and Contrast analysis.
