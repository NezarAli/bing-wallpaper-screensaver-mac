import ScreenSaver

/// Shows Daybreak's current picture full screen with a slow zoom and its caption.
@objc(DaybreakView)
final class DaybreakView: ScreenSaverView {
    private struct Current: Decodable {
        let title: String
        let credit: String
        let fileName: String
    }

    private let picture = CALayer()
    private let shade = CAGradientLayer()
    private let caption = NSTextField(wrappingLabelWithString: "")

    override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        wantsLayer = true
        layer?.backgroundColor = .black
        layer?.masksToBounds = true
        picture.contentsGravity = .resizeAspectFill
        shade.colors = [NSColor.black.withAlphaComponent(0.55).cgColor, NSColor.clear.cgColor]
        shade.endPoint = CGPoint(x: 0.5, y: 1)
        layer?.addSublayer(picture)
        layer?.addSublayer(shade)
        caption.textColor = .white
        addSubview(caption)
        load()
        // macOS can leave a screen saver running unseen after it closes, holding an old picture.
        if frame.width > 400 {
            DistributedNotificationCenter.default().addObserver(
                forName: Notification.Name("com.apple.screensaver.willstop"), object: nil, queue: .main
            ) { _ in exit(0) }
        }
    }

    required init?(coder: NSCoder) { super.init(coder: coder) }

    override func startAnimation() {
        super.startAnimation()
        load()
        let zoom = CABasicAnimation(keyPath: "transform.scale")
        zoom.fromValue = 1
        zoom.toValue = 1.08
        zoom.duration = 60
        zoom.autoreverses = true
        zoom.repeatCount = .infinity
        zoom.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        picture.add(zoom, forKey: "zoom")
    }

    override func stopAnimation() {
        picture.removeAllAnimations()
        super.stopAnimation()
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        picture.frame = bounds
        shade.frame = CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height * 0.25)
        CATransaction.commit()
        let margin = bounds.width * 0.03
        let size = caption.sizeThatFits(NSSize(width: bounds.width * 0.6, height: bounds.height * 0.2))
        caption.frame = NSRect(x: margin, y: margin, width: size.width, height: size.height)
    }

    /// The screen saver runs in a sandbox whose "home" is a container, so ask for the real one.
    private var folder: URL {
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(fileURLWithPath: home).appendingPathComponent("Library/Application Support/Daybreak")
    }

    private func load() {
        let size = max(bounds.width * 0.012, 7)
        guard let data = try? Data(contentsOf: folder.appendingPathComponent("current.json")),
              let current = try? JSONDecoder().decode(Current.self, from: data),
              let image = NSImage(contentsOf: folder.appendingPathComponent(current.fileName))
        else {
            caption.stringValue = "Open Daybreak to get today's picture."
            caption.font = .systemFont(ofSize: size)
            return
        }
        picture.contents = image
        let text = NSMutableAttributedString(
            string: current.title + "\n",
            attributes: [.font: NSFont.systemFont(ofSize: size * 1.5, weight: .semibold), .foregroundColor: NSColor.white])
        text.append(NSAttributedString(
            string: current.credit,
            attributes: [.font: NSFont.systemFont(ofSize: size), .foregroundColor: NSColor.white.withAlphaComponent(0.8)]))
        caption.attributedStringValue = text
        needsLayout = true
    }
}
