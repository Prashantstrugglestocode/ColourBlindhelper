import SwiftUI

@main
struct ColourblindApp: App {
    @StateObject private var sampler = ColorSampler()
    
    var body: some Scene {
        MenuBarExtra {
            MainView(sampler: sampler)
        } label: {
            HStack(spacing: 4) {
                Text(sampler.colorEmoji)
                    .font(.system(size: 18))
                Text(sampler.colorName)
            }
        }
        .menuBarExtraStyle(.window)
    }
}

struct MainView: View {
    @ObservedObject var sampler: ColorSampler
    @State private var isHoveringCopy = false
    @State private var showCopiedFeedback = false
    @State private var showSharedFeedback = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header with Type Selection
            VStack(spacing: 8) {
                HStack {
                    Picker("Vision Type", selection: $sampler.selectedType) {
                        ForEach(ColorBlindType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    
                    Spacer()
                    
                    Button {
                        copyShareToClipboard()
                    } label: {
                        Image(systemName: showSharedFeedback ? "checkmark.circle.fill" : "square.and.arrow.up")
                            .foregroundColor(showSharedFeedback ? .green : .primary)
                    }
                    .buttonStyle(.plain)
                    .help("Share Color Card")
                }
                .padding(.horizontal)
                .padding(.top, 12)
                
                Divider()
            }
            .background(.ultraThinMaterial)
            
            ScrollView {
                VStack(spacing: 24) {
                    // Magnifier (Loupe) Section
                    VStack(spacing: 8) {
                        LoupeView(pixels: sampler.loupePixels)
                            .frame(width: 120, height: 120)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.primary.opacity(0.1), lineWidth: 1)
                            )
                            .shadow(color: Color.black.opacity(0.1), radius: 5)
                        
                        Text(sampler.colorEmoji)
                            .font(.system(size: 64))
                            .padding(.top, -30)
                            .background(Circle().fill(.ultraThinMaterial).frame(width: 80, height: 80))
                            .shadow(radius: 5)
                    }
                    .padding(.top, 10)
                    
                    // Main Info Section
                    VStack(spacing: 12) {
                        Text(sampler.colorName)
                            .font(.system(.title2, design: .rounded))
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        
                        ZStack {
                            RoundedRectangle(cornerRadius: 20)
                                .fill(sampler.currentColor)
                                .frame(height: 100)
                                .shadow(color: Color.black.opacity(0.15), radius: 10, x: 0, y: 5)
                            
                            Text(sampler.hexCode)
                                .font(.system(.headline, design: .monospaced))
                                .padding(8)
                                .background(.ultraThinMaterial)
                                .cornerRadius(10)
                        }
                        
                        Text(sampler.correlation)
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .padding(.horizontal)
                    
                    // Perceived Color (if not normal)
                    if sampler.selectedType != .normal {
                        VStack(spacing: 8) {
                            Text("Perceived as")
                                .font(.system(.caption, design: .rounded))
                                .fontWeight(.bold)
                                .foregroundColor(.secondary)
                            
                            RoundedRectangle(cornerRadius: 12)
                                .fill(sampler.perceivedColor)
                                .frame(height: 30)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.primary.opacity(0.05), lineWidth: 1)
                                )
                        }
                        .padding(.horizontal)
                    }
                    
                    // Contrast (Accessibility) Section
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Accessibility (Contrast)", systemImage: "hand.tap.fill")
                            .font(.system(.caption, design: .rounded))
                            .fontWeight(.bold)
                            .foregroundColor(.secondary)
                        
                        HStack(spacing: 12) {
                            ContrastCard(label: "on White", ratio: sampler.contrastWithWhite)
                            ContrastCard(label: "on Black", ratio: sampler.contrastWithBlack)
                        }
                    }
                    .padding(.horizontal)
                    
                    // History Section
                    if !sampler.colorHistory.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Recently Picked")
                                .font(.system(.caption, design: .rounded))
                                .fontWeight(.bold)
                                .foregroundColor(.secondary)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(sampler.colorHistory) { entry in
                                        ZStack {
                                            Circle()
                                                .fill(entry.color)
                                                .frame(width: 44, height: 44)
                                                .overlay(Circle().stroke(Color.primary.opacity(0.1), lineWidth: 1))
                                            
                                            if let emoji = entry.emoji {
                                                Text(emoji)
                                                    .font(.system(size: 20))
                                            }
                                        }
                                        .onTapGesture {
                                            sampler.selectFromHistory(entry)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    // Details Table
                    VStack(spacing: 8) {
                        InfoRow(label: "RGB", value: sampler.rgbText)
                        InfoRow(label: "HSL", value: sampler.hslText)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 20)
                }
            }
            .frame(maxHeight: 500)
            
            // Bottom Actions
            VStack(spacing: 0) {
                Divider()
                HStack(spacing: 12) {
                    Button {
                        copyToClipboard(sampler.hexCode)
                    } label: {
                        HStack {
                            Image(systemName: showCopiedFeedback ? "checkmark.circle.fill" : "doc.on.doc.fill")
                            Text(showCopiedFeedback ? "Copied!" : "Copy Hex")
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(showCopiedFeedback ? Color.green.opacity(0.1) : Color.primary.opacity(0.05))
                        .cornerRadius(12)
                    }
                    .buttonStyle(.plain)
                    
                    Button {
                        NSApplication.shared.terminate(nil)
                    } label: {
                        Image(systemName: "power")
                            .padding(10)
                            .background(Color.red.opacity(0.1))
                            .foregroundColor(.red)
                            .cornerRadius(12)
                    }
                    .buttonStyle(.plain)
                }
                .padding(16)
                .background(.ultraThinMaterial)
            }
        }
        .frame(width: 300)
        .background(Color(NSColor.windowBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: sampler.selectedType)
    }
    
    private func copyToClipboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        withAnimation { showCopiedFeedback = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation { showCopiedFeedback = false }
        }
    }
    
    private func copyShareToClipboard() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(sampler.getShareText(), forType: .string)
        withAnimation { showSharedFeedback = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation { showSharedFeedback = false }
        }
    }
}

struct LoupeView: View {
    let pixels: [[Color]]
    
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<pixels.count, id: \.self) { y in
                HStack(spacing: 0) {
                    ForEach(0..<pixels[y].count, id: \.self) { x in
                        Rectangle()
                            .fill(pixels[y][x])
                            .overlay(
                                // Highlight central pixel
                                Rectangle()
                                    .stroke(Color.white.opacity(x == 4 && y == 4 ? 0.8 : 0), lineWidth: 1)
                            )
                    }
                }
            }
        }
    }
}

struct ContrastCard: View {
    let label: String
    let ratio: Double
    
    var isPass: Bool { ratio >= 4.5 }
    var level: String {
        if ratio >= 7.0 { return "AAA" }
        if ratio >= 4.5 { return "AA" }
        if ratio >= 3.0 { return "U.I" }
        return "Fail"
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(.caption2, design: .rounded))
                .foregroundColor(.secondary)
            
            HStack {
                Text(String(format: "%.1f:1", ratio))
                    .font(.system(.subheadline, design: .monospaced))
                    .fontWeight(.bold)
                
                Spacer()
                
                Text(level)
                    .font(.system(size: 8, weight: .black))
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .background(isPass ? Color.green.opacity(0.1) : Color.red.opacity(0.1))
                    .foregroundColor(isPass ? .green : .red)
                    .cornerRadius(4)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(Color.primary.opacity(0.03))
        .cornerRadius(12)
    }
}


struct InfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.system(.caption, design: .rounded))
                .fontWeight(.bold)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(.primary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.primary.opacity(0.03))
        .cornerRadius(8)
    }
}

