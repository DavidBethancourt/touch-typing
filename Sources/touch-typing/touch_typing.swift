import AppKit
import SwiftUI
import WebKit

private enum OverlayDefaults {
    static let baseAspectRatio = 655.0 / 230.0
    static let baseSize = CGSize(width: 900, height: 900 / baseAspectRatio)
    static let minScale = 0.5
    static let maxScale = 2.0
    static let scaleStep = 0.1
    static let minOpacity = 0.2
    static let maxOpacity = 1.0
    static let opacityStep = 0.05
}

private enum OverlayPersistence {
    static let opacityKey = "overlay.opacity"
    static let scaleKey = "overlay.scale"
    static let originXKey = "overlay.origin.x"
    static let originYKey = "overlay.origin.y"
}

@main
struct TouchTypingOverlayApp: App {
    var body: some Scene {
        WindowGroup {
            OverlayRootView()
        }
        .windowResizability(.contentSize)
        .defaultSize(OverlayDefaults.baseSize)
    }
}

private struct OverlayRootView: View {
    @AppStorage(OverlayPersistence.opacityKey) private var storedOpacity = 0.45
    @AppStorage(OverlayPersistence.scaleKey) private var storedScale = 1.0
    @State private var isHovering = false

    private var clampedOpacity: Double {
        storedOpacity.clamped(to: OverlayDefaults.minOpacity ... OverlayDefaults.maxOpacity)
    }

    private var clampedScale: Double {
        storedScale.clamped(to: OverlayDefaults.minScale ... OverlayDefaults.maxScale)
    }

    private var contentSize: CGSize {
        CGSize(
            width: OverlayDefaults.baseSize.width * clampedScale,
            height: OverlayDefaults.baseSize.height * clampedScale
        )
    }

    var body: some View {
        ZStack {
            DiagramPanel(opacity: clampedOpacity) { hovering in
                withAnimation(.easeInOut(duration: 0.16)) {
                    isHovering = hovering
                }
            }
                .frame(width: contentSize.width, height: contentSize.height)
                .overlay(alignment: .top) {
                    if isHovering {
                        ControlStrip(
                            canScaleDown: clampedScale > OverlayDefaults.minScale,
                            canScaleUp: clampedScale < OverlayDefaults.maxScale,
                            canFadeOut: clampedOpacity > OverlayDefaults.minOpacity,
                            canFadeIn: clampedOpacity < OverlayDefaults.maxOpacity,
                            decreaseOpacity: { adjustOpacity(by: -OverlayDefaults.opacityStep) },
                            increaseOpacity: { adjustOpacity(by: OverlayDefaults.opacityStep) },
                            decreaseScale: { adjustScale(by: -OverlayDefaults.scaleStep) },
                            increaseScale: { adjustScale(by: OverlayDefaults.scaleStep) },
                            dismiss: { NSApp.terminate(nil) }
                        )
                        .padding(.top, 14)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }

            WindowAccessor { window in
                configure(window: window, size: contentSize)
            }
            .allowsHitTesting(false)
        }
        .frame(width: contentSize.width, height: contentSize.height)
    }

    private func adjustOpacity(by amount: Double) {
        storedOpacity = (clampedOpacity + amount).clamped(to: OverlayDefaults.minOpacity ... OverlayDefaults.maxOpacity)
    }

    private func adjustScale(by amount: Double) {
        storedScale = (clampedScale + amount).clamped(to: OverlayDefaults.minScale ... OverlayDefaults.maxScale)
    }

    private func configure(window: NSWindow, size: CGSize) {
        WindowCoordinator.shared.bind(window: window)
        WindowCoordinator.shared.applyConfiguration(size: size)
    }
}

private struct DiagramPanel: View {
    let opacity: Double
    let hoverChanged: (Bool) -> Void

    var body: some View {
        Group {
            if let svgURL = DiagramAssetLoader.svgURL() {
                SVGDiagramView(svgURL: svgURL, opacity: opacity, hoverChanged: hoverChanged)
            } else {
                PlaceholderDiagramView()
                    .opacity(opacity)
                    .onHover(perform: hoverChanged)
            }
        }
    }
}

private struct PlaceholderDiagramView: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 52, style: .continuous)
                .fill(.white.opacity(0.12))
                .overlay {
                    RoundedRectangle(cornerRadius: 52, style: .continuous)
                        .stroke(.white.opacity(0.35), lineWidth: 2)
                }

            VStack(spacing: 14) {
                Image(systemName: "keyboard")
                    .font(.system(size: 72, weight: .light))
                Text("Add keyboard-diagram.svg to the app bundle to replace this placeholder.")
                    .font(.system(size: 16, weight: .medium))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 360)
            }
            .foregroundStyle(.white.opacity(0.9))
            .padding(32)
        }
    }
}

private struct SVGDiagramView: NSViewRepresentable {
    let svgURL: URL
    let opacity: Double
    let hoverChanged: (Bool) -> Void

    func makeNSView(context: Context) -> SVGContainerView {
        let view = SVGContainerView()
        view.hoverChanged = hoverChanged
        view.setOpacity(opacity)
        view.loadSVG(from: svgURL)
        return view
    }

    func updateNSView(_ nsView: SVGContainerView, context: Context) {
        nsView.hoverChanged = hoverChanged
        nsView.setOpacity(opacity)
        nsView.loadSVG(from: svgURL)
    }
}

private final class SVGContainerView: NSView {
    var hoverChanged: ((Bool) -> Void)?

    private let webView: WKWebView = {
        let configuration = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.setValue(false, forKey: "drawsBackground")
        webView.setValue(NSColor.clear, forKey: "underPageBackgroundColor")
        return webView
    }()

    private var loadedURL: URL?
    private var trackingAreaRef: NSTrackingArea?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor

        addSubview(webView)
        NSLayoutConstraint.activate([
            webView.leadingAnchor.constraint(equalTo: leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: trailingAnchor),
            webView.topAnchor.constraint(equalTo: topAnchor),
            webView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func updateTrackingAreas() {
        if let trackingAreaRef {
            removeTrackingArea(trackingAreaRef)
        }

        trackingAreaRef = NSTrackingArea(
            rect: .zero,
            options: [.activeAlways, .inVisibleRect, .mouseEnteredAndExited],
            owner: self,
            userInfo: nil
        )

        if let trackingAreaRef {
            addTrackingArea(trackingAreaRef)
        }

        super.updateTrackingAreas()
    }

    override func mouseEntered(with event: NSEvent) {
        hoverChanged?(true)
    }

    override func mouseExited(with event: NSEvent) {
        hoverChanged?(false)
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        bounds.contains(point) ? self : nil
    }

    override func mouseDown(with event: NSEvent) {
        window?.performDrag(with: event)
    }

    func setOpacity(_ opacity: Double) {
        alphaValue = opacity
    }

    func loadSVG(from url: URL) {
        guard loadedURL != url else {
            return
        }

        guard let svgMarkup = try? String(contentsOf: url, encoding: .utf8) else {
            loadedURL = nil
            return
        }

        let html = """
        <!doctype html>
        <html>
        <head>
        <meta charset=\"utf-8\">
        <style>
        html, body {
            margin: 0;
            width: 100%;
            height: 100%;
            overflow: hidden;
            background: transparent;
        }
        body {
            display: flex;
            align-items: center;
            justify-content: center;
        }
        svg {
            width: 100%;
            height: 100%;
            display: block;
            background: transparent;
        }
        </style>
        </head>
        <body>
        \(svgMarkup)
        </body>
        </html>
        """

        webView.loadHTMLString(html, baseURL: url.deletingLastPathComponent())
        loadedURL = url
    }
}

private struct ControlStrip: View {
    let canScaleDown: Bool
    let canScaleUp: Bool
    let canFadeOut: Bool
    let canFadeIn: Bool
    let decreaseOpacity: () -> Void
    let increaseOpacity: () -> Void
    let decreaseScale: () -> Void
    let increaseScale: () -> Void
    let dismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            ControlButton(systemImage: "drop", isEnabled: canFadeOut, action: decreaseOpacity)
            ControlButton(systemImage: "drop.fill", isEnabled: canFadeIn, action: increaseOpacity)
            Divider()
                .frame(height: 20)
                .overlay(.white.opacity(0.25))
            ControlButton(systemImage: "minus.magnifyingglass", isEnabled: canScaleDown, action: decreaseScale)
            ControlButton(systemImage: "plus.magnifyingglass", isEnabled: canScaleUp, action: increaseScale)
            Divider()
                .frame(height: 20)
                .overlay(.white.opacity(0.25))
            ControlButton(systemImage: "xmark", isEnabled: true, action: dismiss)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.black.opacity(0.58), in: Capsule(style: .continuous))
        .overlay {
            Capsule(style: .continuous)
                .stroke(.white.opacity(0.18), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.24), radius: 12, y: 6)
    }
}

private struct ControlButton: View {
    let systemImage: String
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 14, weight: .semibold))
                .frame(width: 28, height: 28)
        }
        .buttonStyle(.plain)
        .foregroundStyle(isEnabled ? .white : .white.opacity(0.35))
        .disabled(!isEnabled)
        .contentShape(Circle())
    }
}

private struct WindowAccessor: NSViewRepresentable {
    let callback: (NSWindow) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            if let window = view.window {
                callback(window)
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            if let window = nsView.window {
                callback(window)
            }
        }
    }
}

@MainActor
private final class WindowCoordinator: NSObject, NSWindowDelegate {
    static let shared = WindowCoordinator()

    @AppStorage(OverlayPersistence.originXKey) private var storedOriginX = Double.nan
    @AppStorage(OverlayPersistence.originYKey) private var storedOriginY = Double.nan

    private weak var window: NSWindow?
    private var hasAppliedInitialFrame = false

    func bind(window: NSWindow) {
        guard self.window !== window else {
            return
        }

        self.window = window
        window.delegate = self
    }

    func applyConfiguration(size: CGSize) {
        guard let window else {
            return
        }

        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = .floating
        window.collectionBehavior = [.moveToActiveSpace]
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.styleMask = [.borderless, .fullSizeContentView]
        window.isMovableByWindowBackground = true

        if !hasAppliedInitialFrame {
            hasAppliedInitialFrame = true
            applyInitialFrame(for: window, size: size)
            return
        }

        resize(window: window, to: size)
    }

    func windowDidMove(_ notification: Notification) {
        persistOriginIfNeeded()
    }

    func windowDidEndLiveResize(_ notification: Notification) {
        persistOriginIfNeeded()
    }

    private func applyInitialFrame(for window: NSWindow, size: CGSize) {
        let origin = restoredOrigin(for: size) ?? centeredOrigin(for: size)
        let frame = NSRect(origin: origin, size: size)
        window.setFrame(frame, display: true)
    }

    private func resize(window: NSWindow, to size: CGSize) {
        var frame = window.frame
        let center = CGPoint(x: frame.midX, y: frame.midY)
        frame.size = size
        frame.origin = CGPoint(x: center.x - (size.width / 2), y: center.y - (size.height / 2))

        if let screenFrame = bestVisibleScreenFrame(for: frame) {
            frame.origin.x = frame.origin.x.clamped(to: screenFrame.minX ... max(screenFrame.minX, screenFrame.maxX - size.width))
            frame.origin.y = frame.origin.y.clamped(to: screenFrame.minY ... max(screenFrame.minY, screenFrame.maxY - size.height))
        }

        window.setFrame(frame, display: true, animate: false)
        persistOriginIfNeeded()
    }

    private func restoredOrigin(for size: CGSize) -> CGPoint? {
        guard storedOriginX.isFinite, storedOriginY.isFinite else {
            return nil
        }

        let savedFrame = NSRect(x: storedOriginX, y: storedOriginY, width: size.width, height: size.height)
        guard let screenFrame = bestVisibleScreenFrame(for: savedFrame) else {
            return nil
        }

        let visibleIntersection = savedFrame.intersection(screenFrame)
        let mostlyVisible = visibleIntersection.width >= savedFrame.width * 0.6 && visibleIntersection.height >= savedFrame.height * 0.6
        guard mostlyVisible else {
            return nil
        }

        return CGPoint(
            x: savedFrame.origin.x.clamped(to: screenFrame.minX ... max(screenFrame.minX, screenFrame.maxX - size.width)),
            y: savedFrame.origin.y.clamped(to: screenFrame.minY ... max(screenFrame.minY, screenFrame.maxY - size.height))
        )
    }

    private func centeredOrigin(for size: CGSize) -> CGPoint {
        guard let screenFrame = NSScreen.main?.visibleFrame ?? NSScreen.screens.first?.visibleFrame else {
            return CGPoint(x: 80, y: 80)
        }

        return CGPoint(
            x: screenFrame.midX - (size.width / 2),
            y: screenFrame.midY - (size.height / 2)
        )
    }

    private func bestVisibleScreenFrame(for frame: NSRect) -> NSRect? {
        let screens = NSScreen.screens.map(\.visibleFrame)
        return screens.max { lhs, rhs in
            lhs.intersection(frame).area < rhs.intersection(frame).area
        } ?? screens.first
    }

    private func persistOriginIfNeeded() {
        guard let window else {
            return
        }

        storedOriginX = window.frame.origin.x
        storedOriginY = window.frame.origin.y
    }
}

private enum DiagramAssetLoader {
    static func svgURL() -> URL? {
        if let bundled = Bundle.module.url(forResource: "keyboard-diagram", withExtension: "svg") {
            return bundled
        }

        let currentDirectory = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let candidate = currentDirectory.appending(path: "keyboard-diagram.svg")
        return FileManager.default.fileExists(atPath: candidate.path()) ? candidate : nil
    }
}

private extension Comparable {
    func clamped(to limits: ClosedRange<Self>) -> Self {
        min(max(self, limits.lowerBound), limits.upperBound)
    }
}

private extension NSRect {
    var area: CGFloat {
        guard !isNull else {
            return 0
        }
        return width * height
    }
}
