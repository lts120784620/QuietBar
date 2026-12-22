import AppKit
for size in [16,32,128,256,512] {
    for scale in 1...2 {
        let n = size*scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        let ctx = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.current = ctx
        ctx.cgContext.scaleBy(x:CGFloat(n)/1024, y:CGFloat(n)/1024)
        let background = NSBezierPath(roundedRect: NSRect(x:100,y:100,width:824,height:824),xRadius:188,yRadius:188)
        NSGraphicsContext.saveGraphicsState()
        let s = NSShadow()
        s.shadowColor = NSColor.black.withAlphaComponent(0.36)
        s.shadowOffset = NSSize(width:0,height:-18)
        s.shadowBlurRadius = 26
        s.set()
        NSColor.black.setFill()
        background.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGradient(starting:NSColor(srgbRed:0.12,green:0.23,blue:0.31,alpha:1),ending:NSColor(srgbRed:0.03,green:0.06,blue:0.14,alpha:1))!.draw(in:background,angle:-65)
        NSColor.white.withAlphaComponent(0.17).setStroke()
        background.lineWidth = 5
        background.stroke()
        let bars: [CGFloat] = [170,340,500,250,74,74,74]
        for (i,h) in bars.enumerated() {
            let bar = NSBezierPath(roundedRect: NSRect(x:CGFloat(218+i*87),y:512-h/2,width:66,height:h),xRadius:33,yRadius:33)
            NSColor(srgbRed:0.35+0.07*CGFloat(i),green:0.97,blue:0.77+0.035*CGFloat(i),alpha:1).setFill()
            bar.fill()
        }
        NSGraphicsContext.restoreGraphicsState()
        let suffix = scale == 2 ? "@2x" : ""
        try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:".build/QuietBar.iconset/icon_\(size)x\(size)\(suffix).png"))
    }
}
