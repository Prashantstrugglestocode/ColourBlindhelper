import SwiftUI
import CoreGraphics
import AppKit
import ScreenCaptureKit

struct ColorEntry: Codable {
    let hex: String
    let name: String
    let emoji: String?
    let correlation: String?
}

enum ColorBlindType: String, CaseIterable, Identifiable {
    case normal = "Normal Vision"
    case protanopia = "Protanopia (Red-blind)"
    case deuteranopia = "Deuteranopia (Green-blind)"
    case tritanopia = "Tritanopia (Blue-blind)"
    
    var id: String { self.rawValue }
}

struct ColorHistoryEntry: Identifiable, Equatable {
    let id = UUID()
    let color: Color
    let nsColor: NSColor
    let hex: String
    let name: String
    let emoji: String?
    
    static func == (lhs: ColorHistoryEntry, rhs: ColorHistoryEntry) -> Bool {
        lhs.hex == rhs.hex
    }
}

class ColorSampler: ObservableObject {
    @Published var currentColor: Color = .clear
    @Published var hexCode: String = "#------"
    @Published var colorName: String = ""
    @Published var colorEmoji: String = "🎨"
    @Published var rgbText: String = "0, 0, 0"
    @Published var hslText: String = "0°, 0%, 0%"
    @Published var correlation: String = ""
    @Published var selectedType: ColorBlindType = .normal {
        didSet {
            updatePerceivedColor()
        }
    }
    @Published var perceivedColor: Color = .clear
    
    // Premium Features
    @Published var loupePixels: [[Color]] = Array(repeating: Array(repeating: .clear, count: 9), count: 9)
    @Published var colorHistory: [ColorHistoryEntry] = []
    @Published var contrastWithWhite: Double = 0
    @Published var contrastWithBlack: Double = 0
    
    private var colorData: [ColorEntry] = []
    private var lastRawColor: NSColor?
    private var monitor: Any?
    private var isCapturing = false
    
    private let loupeSize = 9
    
    init() {
        loadColorData()
        startMonitoring()
    }
    
    private func loadColorData() {
        let localPath = FileManager.default.currentDirectoryPath + "/ColorData.json"
        let localUrl = URL(fileURLWithPath: localPath)
        let bundleUrl = Bundle.main.url(forResource: "ColorData", withExtension: "json")
        let targetUrl = FileManager.default.fileExists(atPath: localPath) ? localUrl : bundleUrl
        
        if let url = targetUrl,
           let data = try? Data(contentsOf: url),
           let entries = try? JSONDecoder().decode([ColorEntry].self, from: data) {
            self.colorData = entries
            return
        }
        
        self.colorData = [
            ColorEntry(hex: "#FF0000", name: "Angry Tomato", emoji: "🍅", correlation: "Strawberry, fire"),
            ColorEntry(hex: "#00FF00", name: "Sleepy Spinach", emoji: "🥬", correlation: "Grass, leaves"),
            ColorEntry(hex: "#0000FF", name: "Chill Ocean", emoji: "🌊", correlation: "Sky, ocean"),
            ColorEntry(hex: "#000000", name: "Ninja Stealth", emoji: "🥷", correlation: "Coal, night"),
            ColorEntry(hex: "#FFFFFF", name: "Cloud Fluff", emoji: "☁️", correlation: "Snow, clouds")
        ]
    }

    func startMonitoring() {
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] _ in
            self?.updateColorAtMouse()
        }
        
        NSEvent.addGlobalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            let modifiers = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            if modifiers == [.command, .option] && event.charactersIgnoringModifiers == "c" {
                self?.copyCurrentColorToClipboard()
            }
        }
    }
    
    private func copyCurrentColorToClipboard() {
        NSPasteboard.general.clearContents()
        let text = "\(colorEmoji) \(colorName) (\(hexCode)) - \(correlation)"
        NSPasteboard.general.setString(text, forType: .string)
    }
    
    func getShareText() -> String {
        return """
        \(colorEmoji) Color Identified with Colourblind App
        
        • Identity: \(colorEmoji) \(colorName)
        • Hex: \(hexCode)
        • RGB: \(rgbText)
        • HSL: \(hslText)
        • Feels like: \(correlation)
        
        Contrast Ratios:
        • vs White: \(String(format: "%.2f", contrastWithWhite)):1
        • vs Black: \(String(format: "%.2f", contrastWithBlack)):1
        
        Check accessibility at: https://webaim.org/resources/contrastchecker/
        """
    }
    
    func stopMonitoring() {
        if let monitor = monitor {
            NSEvent.removeMonitor(monitor)
        }
    }
    
    private func updateColorAtMouse() {
        guard !isCapturing else { return }
        
        let mouseLocation = NSEvent.mouseLocation
        let screenFrame = NSScreen.main?.frame ?? NSRect.zero
        let point = CGPoint(x: mouseLocation.x, y: screenFrame.size.height - mouseLocation.y)
        
        isCapturing = true
        
        Task {
            do {
                let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
                guard let display = content.displays.first else { 
                    isCapturing = false
                    return 
                }
                
                // Capture 9x9 grid around the mouse
                let captureRect = CGRect(x: point.x - 4, y: point.y - 4, width: CGFloat(loupeSize), height: CGFloat(loupeSize))
                let config = SCStreamConfiguration()
                config.sourceRect = captureRect
                config.width = loupeSize
                config.height = loupeSize
                
                let image = try await SCScreenshotManager.captureImage(contentFilter: SCContentFilter(display: display, excludingWindows: []), configuration: config)
                
                await MainActor.run {
                    self.processCapturedImage(image)
                    self.isCapturing = false
                }
            } catch {
                print("Capture failed: \(error)")
                await MainActor.run {
                    self.isCapturing = false
                }
            }
        }
    }
    
    private func processCapturedImage(_ image: CGImage) {
        let bitmapRep = NSBitmapImageRep(cgImage: image)
        
        // Process 9x9 grid for loupe
        var newLoupePixels: [[Color]] = []
        for y in 0..<loupeSize {
            var row: [Color] = []
            for x in 0..<loupeSize {
                if let pixelColor = bitmapRep.colorAt(x: x, y: y) {
                    row.append(Color(nsColor: pixelColor.usingColorSpace(.sRGB) ?? pixelColor))
                } else {
                    row.append(.clear)
                }
            }
            newLoupePixels.append(row)
        }
        self.loupePixels = newLoupePixels
        
        // Target central pixel (4,4)
        guard let nsColor = bitmapRep.colorAt(x: 4, y: 4) else { return }
        let color = nsColor.usingColorSpace(.sRGB) ?? nsColor
        self.lastRawColor = color
        self.currentColor = Color(nsColor: color)
        
        updatePerceivedColor()
        
        let hex = self.hexString(from: color)
        self.hexCode = hex
        
        let result = self.findClosestColorMatch(for: color)
        self.colorName = result.name
        self.colorEmoji = result.emoji ?? "🎨"
        self.correlation = result.correlation ?? "Vibrant hue"
        
        let r = Int(color.redComponent * 255)
        let g = Int(color.greenComponent * 255)
        let b = Int(color.blueComponent * 255)
        self.rgbText = "\(r), \(g), \(b)"
        
        let hsl = rgbToHSL(r: color.redComponent, g: color.greenComponent, b: color.blueComponent)
        self.hslText = String(format: "%.0f°, %.0f%%, %.0f%%", hsl.h * 360, hsl.s * 100, hsl.l * 100)
        
        updateContrastRatios(for: color)
        addToHistory(color: self.currentColor, nsColor: color, hex: hex, name: self.colorName, emoji: self.colorEmoji)
    }
    
    private func updateContrastRatios(for color: NSColor) {
        let L1 = calculateRelativeLuminance(r: color.redComponent, g: color.greenComponent, b: color.blueComponent)
        
        // Contrast with White (L = 1.0)
        let LWhite: Double = 1.0
        contrastWithWhite = (max(L1, LWhite) + 0.05) / (min(L1, LWhite) + 0.05)
        
        // Contrast with Black (L = 0.0)
        let LBlack: Double = 0.0
        contrastWithBlack = (max(L1, LBlack) + 0.05) / (min(L1, LBlack) + 0.05)
    }
    
    private func calculateRelativeLuminance(r: Double, g: Double, b: Double) -> Double {
        func resaturate(_ c: Double) -> Double {
            return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * resaturate(r) + 0.7152 * resaturate(g) + 0.0722 * resaturate(b)
    }
    
    private func addToHistory(color: Color, nsColor: NSColor, hex: String, name: String, emoji: String?) {
        let entry = ColorHistoryEntry(color: color, nsColor: nsColor, hex: hex, name: name, emoji: emoji)
        if colorHistory.first?.hex == hex { return }
        
        colorHistory.insert(entry, at: 0)
        if colorHistory.count > 12 {
            colorHistory.removeLast()
        }
    }
    
    func selectFromHistory(_ entry: ColorHistoryEntry) {
        self.lastRawColor = entry.nsColor
        self.currentColor = entry.color
        self.hexCode = entry.hex
        self.colorName = entry.name
        self.colorEmoji = entry.emoji ?? "🎨"
        
        updatePerceivedColor()
        updateContrastRatios(for: entry.nsColor)
        
        let r = Int(entry.nsColor.redComponent * 255)
        let g = Int(entry.nsColor.greenComponent * 255)
        let b = Int(entry.nsColor.blueComponent * 255)
        self.rgbText = "\(r), \(g), \(b)"
        
        let hsl = rgbToHSL(r: entry.nsColor.redComponent, g: entry.nsColor.greenComponent, b: entry.nsColor.blueComponent)
        self.hslText = String(format: "%.0f°, %.0f%%, %.0f%%", hsl.h * 360, hsl.s * 100, hsl.l * 100)
        
        let result = findClosestColorMatch(for: entry.nsColor)
        self.correlation = result.correlation ?? "Vibrant hue"
    }
    
    private func updatePerceivedColor() {
        guard let color = lastRawColor else { return }
        if selectedType == .normal {
            perceivedColor = currentColor
            return
        }
        
        let simulated = simulateColor(r: color.redComponent, g: color.greenComponent, b: color.blueComponent, type: selectedType)
        perceivedColor = Color(red: simulated.r, green: simulated.g, blue: simulated.b)
    }
    
    private func hexString(from color: NSColor) -> String {
        let r = Int(color.redComponent * 255)
        let g = Int(color.greenComponent * 255)
        let b = Int(color.blueComponent * 255)
        return String(format: "#%02X%02X%02X", r, g, b)
    }
    
    private func findClosestColorMatch(for color: NSColor) -> (name: String, emoji: String?, correlation: String?) {
        let targetLab = rgbToOKLab(r: color.redComponent, g: color.greenComponent, b: color.blueComponent)
        
        var closestEntry: ColorEntry?
        var minDistance = Double.infinity
        
        for entry in colorData {
            let entryRGB = hexToRGBValues(entry.hex)
            let entryLab = rgbToOKLab(r: entryRGB.0, g: entryRGB.1, b: entryRGB.2)
            
            let distance = sqrt(
                pow(targetLab.l - entryLab.l, 2) +
                pow(targetLab.a - entryLab.a, 2) +
                pow(targetLab.b - entryLab.b, 2)
            )
            
            if distance < minDistance {
                minDistance = distance
                closestEntry = entry
            }
        }
        
        return (closestEntry?.name ?? "Unknown", closestEntry?.emoji, closestEntry?.correlation)
    }
    
    private func hexToRGBValues(_ hex: String) -> (Double, Double, Double) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if hexSanitized.hasPrefix("#") {
            hexSanitized.remove(at: hexSanitized.startIndex)
        }
        
        var rgbValue: UInt64 = 0
        Scanner(string: hexSanitized).scanHexInt64(&rgbValue)
        
        let r = Double((rgbValue & 0xFF0000) >> 16) / 255.0
        let g = Double((rgbValue & 0x00FF00) >> 8) / 255.0
        let b = Double(rgbValue & 0x0000FF) / 255.0
        
        return (r, g, b)
    }
    
    // MARK: - Color Conversions
    
    private func simulateColor(r: Double, g: Double, b: Double, type: ColorBlindType) -> (r: Double, g: Double, b: Double) {
        // RGB to LMS
        let l = 0.3139902 * r + 0.6395129 * g + 0.0464973 * b
        let m = 0.1553725 * r + 0.7578945 * g + 0.0867331 * b
        let s = 0.0177524 * r + 0.1094421 * g + 0.8725692 * b
        
        var l_ = l, m_ = m, s_ = s
        
        switch type {
        case .protanopia:
            l_ = 1.05118294 * m - 0.05116099 * s
        case .deuteranopia:
            m_ = 0.9513092 * l + 0.04866992 * s
        case .tritanopia:
            s_ = -0.86744736 * l + 1.86727089 * m
        case .normal:
            break
        }
        
        // LMS to RGB
        let sr = 5.472212 * l_ - 4.641960 * m_ + 0.169637 * s_
        let sg = -1.125242 * l_ + 2.293171 * m_ - 0.167895 * s_
        let sb = 0.029801 * l_ - 0.193166 * m_ + 1.163615 * s_
        
        // Clamp
        return (max(0, min(1, sr)), max(0, min(1, sg)), max(0, min(1, sb)))
    }
    
    private func rgbToOKLab(r: Double, g: Double, b: Double) -> (l: Double, a: Double, b: Double) {
        func linearize(_ c: Double) -> Double {
            return c > 0.04045 ? pow((c + 0.055) / 1.055, 2.4) : c / 12.92
        }
        
        let lr = linearize(r)
        let lg = linearize(g)
        let lb = linearize(b)
        
        let l = 0.4122214708 * lr + 0.5363325363 * lg + 0.0514459929 * lb
        let m = 0.2119034982 * lr + 0.6806995451 * lg + 0.1073969566 * lb
        let s = 0.0883024619 * lr + 0.2817188376 * lg + 0.6299787005 * lb
        
        let l_ = pow(l, 1/3)
        let m_ = pow(m, 1/3)
        let s_ = pow(s, 1/3)
        
        let LabL = 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_
        let LabA = 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_
        let LabB = 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_
        
        return (LabL, LabA, LabB)
    }
    
    private func rgbToHSL(r: Double, g: Double, b: Double) -> (h: Double, s: Double, l: Double) {
        let max = Swift.max(r, Swift.max(g, b))
        let min = Swift.min(r, Swift.min(g, b))
        var h, s, l: Double
        
        l = (max + min) / 2
        
        if max == min {
            h = 0
            s = 0
        } else {
            let d = max - min
            s = l > 0.5 ? d / (2 - max - min) : d / (max + min)
            
            switch max {
            case r: h = (g - b) / d + (g < b ? 6 : 0)
            case g: h = (b - r) / d + 2
            case b: h = (r - g) / d + 4
            default: h = 0
            }
            h /= 6
        }
        
        return (h, s, l)
    }
}
