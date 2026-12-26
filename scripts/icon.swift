import AppKit

let dir = URL(fileURLWithPath: "build/AppIcon.iconset")
try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let size = base * scale
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: size,
            pixelsHigh: size,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let c = NSGraphicsContext.current!.cgContext
        c.setAllowsAntialiasing(true)
        c.setShouldAntialias(true)
        c.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)

        // macOS Big Sur+ squircle tile with proper Dock margin (824x824 centered)
        let tileRect = NSRect(x: 100, y: 100, width: 824, height: 824)
        let tile = NSBezierPath(roundedRect: tileRect, xRadius: 185, yRadius: 185)

        // Soft outer shadow
        c.saveGState()
        c.setShadow(offset: CGSize(width: 0, height: -18), blur: 36,
                    color: NSColor(srgbRed: 0.01, green: 0.08, blue: 0.08, alpha: 0.45).cgColor)
        NSColor(srgbRed: 0.03, green: 0.14, blue: 0.18, alpha: 1).setFill()
        tile.fill()
        c.restoreGState()

        // Deep emerald-to-midnight-teal background gradient
        c.saveGState()
        tile.addClip()
        NSGradient(
            colors: [
                NSColor(srgbRed: 0.02, green: 0.10, blue: 0.14, alpha: 1),
                NSColor(srgbRed: 0.04, green: 0.25, blue: 0.28, alpha: 1),
                NSColor(srgbRed: 0.06, green: 0.42, blue: 0.38, alpha: 1),
            ],
            atLocations: [0.0, 0.55, 1.0],
            colorSpace: .sRGB
        )!.draw(in: tileRect, angle: 60)

        // Subtle radial ambient glow in center
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
        let glowColors = [
            NSColor(srgbRed: 0.28, green: 0.98, blue: 0.78, alpha: 0.26).cgColor,
            NSColor(srgbRed: 0.10, green: 0.55, blue: 0.50, alpha: 0.0).cgColor,
        ] as CFArray
        if let glow = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0]) {
            c.drawRadialGradient(
                glow,
                startCenter: CGPoint(x: 512, y: 540), startRadius: 0,
                endCenter: CGPoint(x: 512, y: 512), endRadius: 430,
                options: [.drawsBeforeStartLocation]
            )
        }

        // Top subtle glass rim highlight
        let innerRect = tileRect.insetBy(dx: 4, dy: 4)
        let innerBorder = NSBezierPath(roundedRect: innerRect, xRadius: 181, yRadius: 181)
        NSColor(white: 1, alpha: 0.18).setStroke()
        innerBorder.lineWidth = 6
        innerBorder.stroke()

        // Orbital electron rings with soft shadow
        c.translateBy(x: 512, y: 512)
        c.saveGState()
        c.setShadow(offset: CGSize(width: 0, height: -10), blur: 18,
                    color: NSColor(srgbRed: 0.0, green: 0.08, blue: 0.08, alpha: 0.42).cgColor)

        let orbitAlphas: [CGFloat] = [0.68, 0.80, 0.95]
        let orbitWidths: [CGFloat] = [28, 30, 34]
        for i in 0..<3 {
            c.saveGState()
            c.rotate(by: CGFloat(i) * .pi / 3.0)
            c.setLineWidth(orbitWidths[i])
            c.setStrokeColor(NSColor(srgbRed: 0.90, green: 1.0, blue: 0.98, alpha: orbitAlphas[i]).cgColor)
            c.strokeEllipse(in: CGRect(x: -292, y: -116, width: 584, height: 232))
            c.restoreGState()
        }
        c.restoreGState()

        // Orbiting electron nodes (clean, crisp dots)
        let nodePositions: [(CGFloat, CGFloat, CGFloat)] = [
            (292, 0, 38),         // horizontal orbit
            (-146, 253, 34),      // 60 deg orbit
            (-146, -253, 34),     // 120 deg orbit
        ]
        for (nx, ny, r) in nodePositions {
            c.saveGState()
            c.setShadow(offset: CGSize(width: 0, height: -6), blur: 12,
                        color: NSColor(srgbRed: 0.0, green: 0.12, blue: 0.10, alpha: 0.45).cgColor)
            let nodeRect = CGRect(x: nx - r, y: ny - r, width: r * 2, height: r * 2)
            let nodePath = NSBezierPath(ovalIn: nodeRect)
            NSGradient(
                starting: NSColor(srgbRed: 0.65, green: 1.0, blue: 0.92, alpha: 1),
                ending: NSColor(srgbRed: 0.12, green: 0.88, blue: 0.72, alpha: 1)
            )!.draw(in: nodePath, angle: -90)
            c.restoreGState()
        }

        // Central nucleus with glowing mint-to-white core
        c.saveGState()
        c.setShadow(offset: CGSize(width: 0, height: 0), blur: 28,
                    color: NSColor(srgbRed: 0.30, green: 1.0, blue: 0.84, alpha: 0.65).cgColor)
        let coreRect = CGRect(x: -74, y: -74, width: 148, height: 148)
        let corePath = NSBezierPath(ovalIn: coreRect)
        NSGradient(
            starting: NSColor(srgbRed: 0.94, green: 1.0, blue: 0.98, alpha: 1),
            ending: NSColor(srgbRed: 0.18, green: 0.92, blue: 0.76, alpha: 1)
        )!.draw(in: corePath, angle: -70)
        c.restoreGState()

        c.restoreGState()
        NSGraphicsContext.restoreGraphicsState()

        let name = "icon_\(base)x\(base)" + (scale == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent(name))
    }
}
