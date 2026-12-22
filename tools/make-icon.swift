// Draws the app icon. Run from the project folder: swift tools/make-icon.swift
import AppKit

let set = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("Daybreak.iconset")
try? FileManager.default.removeItem(at: set)
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)

func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}

func draw(_ pixels: Int) throws -> Data {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
                                  samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let transform = NSAffineTransform()
    transform.scale(by: CGFloat(pixels) / 1024)
    transform.concat()
    NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185).addClip()
    NSGradient(colors: [color(0xFFC36B), color(0xF2788F), color(0x4B4C9D)], atLocations: [0, 0.4, 1], colorSpace: .sRGB)!
        .draw(in: NSRect(x: 100, y: 380, width: 824, height: 544), angle: 90)
    color(0xFFF3D1).setFill()
    NSBezierPath(ovalIn: NSRect(x: 332, y: 220, width: 360, height: 360)).fill()
    NSGradient(starting: color(0x1D2456), ending: color(0x343D86))!
        .draw(in: NSRect(x: 100, y: 100, width: 824, height: 300), angle: 90)
    color(0xFFD9A0).setFill()
    for (y, width) in [(330, 300), (265, 210), (200, 120)] as [(CGFloat, CGFloat)] {
        NSBezierPath(roundedRect: NSRect(x: 512 - width / 2, y: y, width: width, height: 24), xRadius: 12, yRadius: 12).fill()
    }
    NSGraphicsContext.current?.flushGraphics()
    return bitmap.representation(using: .png, properties: [:])!
}

for size in [16, 32, 128, 256, 512] {
    try draw(size).write(to: set.appendingPathComponent("icon_\(size)x\(size).png"))
    try draw(size * 2).write(to: set.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
let iconutil = try Process.run(URL(fileURLWithPath: "/usr/bin/iconutil"),
                               arguments: ["-c", "icns", set.path, "-o", "Resources/Daybreak.icns"])
iconutil.waitUntilExit()
exit(iconutil.terminationStatus)
