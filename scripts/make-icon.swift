// Run from the repository root with swift scripts/make-icon.swift.
import AppKit

guard let logo = NSImage(contentsOfFile: "assets/logo.svg"), logo.isValid else {
    throw CocoaError(.fileReadCorruptFile)
}
logo.cacheMode = .never

// Keep the macOS safe area around the original square README artwork.
// Draw in pixels once per size so Retina representations never scale twice.
func render(pixels: Int, type: String) throws -> Data {
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bitmapFormat: [],
        bytesPerRow: pixels * 4, bitsPerPixel: 32
    ), let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
        throw CocoaError(.fileWriteUnknown)
    }
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    let side = CGFloat(pixels)
    let inset = (side * 100 / 1024).rounded()
    let canvas = CGRect(x: 0, y: 0, width: side, height: side)
    context.cgContext.clear(canvas)
    logo.draw(in: canvas.insetBy(dx: inset, dy: inset), from: .zero, operation: .copy, fraction: 1)
    // The two small standard-resolution ICNS slots use planar ARGB,
    // encoded as literal runs of 128 samples per channel.
    if type == "ic04" || type == "ic05" {
        guard let rgba = bitmap.bitmapData else { throw CocoaError(.fileReadCorruptFile) }
        var data = Data("ARGB".utf8)
        for channel in [3, 0, 1, 2] {
            for start in stride(from: 0, to: pixels * pixels, by: 128) {
                data.append(127)
                for i in start..<(start + 128) {
                    data.append(rgba[4 * i + channel])
                }
            }
        }
        return data
    }
    guard let png = bitmap.representation(using: .png, properties: [:]) else {
        throw CocoaError(.fileWriteUnknown)
    }
    return png
}

// ICNS uses four-byte type codes and big-endian lengths including the header.
func chunk(_ type: String, _ data: Data) -> Data {
    let length = UInt32(8 + data.count).bigEndian
    return Data(type.utf8) + withUnsafeBytes(of: length) { Data($0) } + data
}

let sizes = [
    (16, "ic04", "ic11"), (32, "ic05", "ic12"), (128, "ic07", "ic13"),
    (256, "ic08", "ic14"), (512, "ic09", "ic10")
]
var contents = Data()
for (points, standard, retina) in sizes {
    contents.append(chunk(standard, try render(pixels: points, type: standard)))
    contents.append(chunk(retina, try render(pixels: points * 2, type: retina)))
}
try chunk("icns", contents).write(to: URL(fileURLWithPath: "assets/AppIcon.icns"), options: .atomic)
