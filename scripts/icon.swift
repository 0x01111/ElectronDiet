import AppKit

let dir = URL(fileURLWithPath:"build/AppIcon.iconset")
try FileManager.default.createDirectory(at:dir, withIntermediateDirectories:true)
for base in [16,32,128,256,512] {
    for scale in [1,2] {
        let size = base*scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:size,pixelsHigh:size,
            bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,
            bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)
        let c = NSGraphicsContext.current!.cgContext
        c.scaleBy(x:CGFloat(size)/1024,y:CGFloat(size)/1024)
        let tile = NSBezierPath(roundedRect:NSRect(x:64,y:64,width:896,height:896),xRadius:210,yRadius:210)
        NSGradient(starting:NSColor(srgbRed:0.04,green:0.11,blue:0.27,alpha:1),
                   ending:NSColor(srgbRed:0.19,green:0.25,blue:0.67,alpha:1))!.draw(in:tile,angle:65)
        c.translateBy(x:512,y:512)
        c.setLineWidth(38)
        for i in 0..<3 {
            c.rotate(by: .pi / 3)
            c.setStrokeColor(NSColor(white:1,alpha:0.86).cgColor)
            c.strokeEllipse(in:CGRect(x:-354,y:-141,width:708,height:282))
            c.setFillColor(NSColor(srgbRed:0.23,green:1,blue:0.83,alpha:1).cgColor)
            c.fillEllipse(in:CGRect(x:302,y:-52,width:104,height:104))
            if i == 2 { c.fillEllipse(in:CGRect(x:-70,y:-70,width:140,height:140)) }
        }
        NSGraphicsContext.restoreGraphicsState()
        let name = "icon_\(base)x\(base)" + (scale == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using:.png,properties:[:])!.write(to:dir.appendingPathComponent(name))
    }
}
