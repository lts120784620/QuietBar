import SwiftUI
import ImageIO

// Render the same setup view with deterministic sample states. No screen capture.
@MainActor
func previews(at folder: URL, version: String) throws {
    for lang in ["en", "zh-Hans"] {
        let url = folder.appendingPathComponent("demo-\(lang).gif")
        let states: [Status] = [.ready, .playing, .muted(65), .playing]
        guard let gif = CGImageDestinationCreateWithURL(url as CFURL, "com.compuserve.gif" as CFString,
                                                        states.count, nil) else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for status in states {
            let mock = PanelState()
            mock.language = AppLanguage(rawValue: lang)!
            mock.status = status
            mock.canTest = status == .playing
            let view = Setup(model: mock, version: version).environment(\.colorScheme, .light)
            let host = NSHostingView(rootView: view)
            let size = host.fittingSize
            let panel = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                                 styleMask: .borderless, backing: .buffered, defer: false)
            panel.appearance = NSAppearance(named: .aqua)
            panel.contentView = host
            panel.displayIfNeeded()
            host.layoutSubtreeIfNeeded()
            guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else {
                throw CocoaError(.fileWriteUnknown)
            }
            host.cacheDisplay(in: host.bounds, to: bitmap)
            guard let image = bitmap.cgImage else { throw CocoaError(.fileWriteUnknown) }
            CGImageDestinationAddImage(gif, image, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 2.1]] as CFDictionary)
        }
        guard CGImageDestinationFinalize(gif) else { throw CocoaError(.fileWriteUnknown) }
    }
}
