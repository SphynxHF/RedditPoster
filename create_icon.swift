#!/usr/bin/swift

import Cocoa
import CoreImage

// Reddit Poster Icon Generator
// Creates a professional app icon using SF Symbols and Core Graphics

func createAppIcon() {
    let iconSizes = [16, 32, 64, 128, 256, 512, 1024]
    let iconsetPath = ".build/AppIcon.iconset"
    
    // Create iconset directory
    let fileManager = FileManager.default
    try? fileManager.removeItem(atPath: iconsetPath)
    try! fileManager.createDirectory(atPath: iconsetPath, withIntermediateDirectories: true)
    
    print("🎨 Creating Reddit Poster app icon...")
    
    for size in iconSizes {
        // Create base image
        let image = createIconImage(size: size)
        
        // Save standard resolution
        let standardPath = "\(iconsetPath)/icon_\(size)x\(size).png"
        saveImage(image, to: standardPath)
        
        // Save @2x resolution (if not 1024px)
        if size != 1024 {
            let retinaImage = createIconImage(size: size * 2)
            let retinaPath = "\(iconsetPath)/icon_\(size)x\(size)@2x.png"
            saveImage(retinaImage, to: retinaPath)
        }
        
        print("✅ Created \(size)x\(size) icon")
    }
    
    print("🔨 Converting to .icns format...")
    
    // Convert iconset to icns
    let task = Process()
    task.launchPath = "/usr/bin/iconutil"
    task.arguments = ["-c", "icns", iconsetPath, "-o", ".build/AppIcon.icns"]
    task.launch()
    task.waitUntilExit()
    
    if task.terminationStatus == 0 {
        print("🎉 App icon created successfully!")
        print("📁 Icon file: .build/AppIcon.icns")
        
        // Clean up iconset directory
        try? fileManager.removeItem(atPath: iconsetPath)
    } else {
        print("❌ Failed to create icns file")
    }
}

func createIconImage(size: Int) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size))
    
    image.lockFocus()
    
    // Background gradient (Reddit orange to darker orange)
    let gradient = NSGradient(colors: [
        NSColor(red: 1.0, green: 0.27, blue: 0.0, alpha: 1.0), // Reddit orange
        NSColor(red: 0.8, green: 0.2, blue: 0.0, alpha: 1.0)   // Darker orange
    ])
    
    // Create rounded rectangle background
    let rect = NSRect(x: 0, y: 0, width: size, height: size)
    let cornerRadius = CGFloat(size) * 0.15
    let roundedRect = NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius)
    
    gradient?.draw(in: roundedRect, angle: -45)
    
    // Add subtle border
    NSColor.white.withAlphaComponent(0.2).setStroke()
    roundedRect.lineWidth = CGFloat(size) * 0.01
    roundedRect.stroke()
    
    // Create Reddit alien head silhouette
    drawRedditAlien(in: rect, size: size)
    
    // Add posting arrows/indicators
    drawPostingIndicators(in: rect, size: size)
    
    image.unlockFocus()
    
    return image
}

func drawRedditAlien(in rect: NSRect, size: Int) {
    let centerX = rect.width / 2
    let centerY = rect.height / 2 + CGFloat(size) * 0.05
    let scale = CGFloat(size) / 512.0
    
    // Alien head (simplified circle)
    let headRadius = 60 * scale
    let headRect = NSRect(
        x: centerX - headRadius,
        y: centerY - headRadius * 0.3,
        width: headRadius * 2,
        height: headRadius * 1.6
    )
    
    let headPath = NSBezierPath(ovalIn: headRect)
    NSColor.white.withAlphaComponent(0.9).setFill()
    headPath.fill()
    
    // Antenna (two small circles)
    let antennaRadius = 12 * scale
    let antennaY = centerY + headRadius * 0.8
    
    // Left antenna
    let leftAntennaRect = NSRect(
        x: centerX - 30 * scale - antennaRadius,
        y: antennaY - antennaRadius,
        width: antennaRadius * 2,
        height: antennaRadius * 2
    )
    let leftAntennaPath = NSBezierPath(ovalIn: leftAntennaRect)
    NSColor.white.withAlphaComponent(0.8).setFill()
    leftAntennaPath.fill()
    
    // Right antenna
    let rightAntennaRect = NSRect(
        x: centerX + 30 * scale - antennaRadius,
        y: antennaY - antennaRadius,
        width: antennaRadius * 2,
        height: antennaRadius * 2
    )
    let rightAntennaPath = NSBezierPath(ovalIn: rightAntennaRect)
    rightAntennaPath.fill()
    
    // Eyes (two small black dots)
    let eyeRadius = 8 * scale
    let eyeY = centerY + 10 * scale
    
    // Left eye
    let leftEyeRect = NSRect(
        x: centerX - 20 * scale - eyeRadius,
        y: eyeY - eyeRadius,
        width: eyeRadius * 2,
        height: eyeRadius * 2
    )
    let leftEyePath = NSBezierPath(ovalIn: leftEyeRect)
    NSColor.black.withAlphaComponent(0.7).setFill()
    leftEyePath.fill()
    
    // Right eye
    let rightEyeRect = NSRect(
        x: centerX + 20 * scale - eyeRadius,
        y: eyeY - eyeRadius,
        width: eyeRadius * 2,
        height: eyeRadius * 2
    )
    let rightEyePath = NSBezierPath(ovalIn: rightEyeRect)
    rightEyePath.fill()
    
    // Smile
    let smilePath = NSBezierPath()
    smilePath.move(to: NSPoint(x: centerX - 15 * scale, y: centerY - 10 * scale))
    smilePath.curve(
        to: NSPoint(x: centerX + 15 * scale, y: centerY - 10 * scale),
        controlPoint1: NSPoint(x: centerX - 5 * scale, y: centerY - 25 * scale),
        controlPoint2: NSPoint(x: centerX + 5 * scale, y: centerY - 25 * scale)
    )
    smilePath.lineWidth = 3 * scale
    NSColor.black.withAlphaComponent(0.6).setStroke()
    smilePath.stroke()
}

func drawPostingIndicators(in rect: NSRect, size: Int) {
    let scale = CGFloat(size) / 512.0
    let centerX = rect.width / 2
    let centerY = rect.height / 2
    
    // Multiple small arrows indicating multi-posting
    let arrowSize = 20 * scale
    let arrowPositions = [
        NSPoint(x: centerX - 80 * scale, y: centerY - 60 * scale),
        NSPoint(x: centerX + 80 * scale, y: centerY - 60 * scale),
        NSPoint(x: centerX, y: centerY - 90 * scale)
    ]
    
    for position in arrowPositions {
        drawUpArrow(at: position, size: arrowSize)
    }
}

func drawUpArrow(at position: NSPoint, size: CGFloat) {
    let arrowPath = NSBezierPath()
    
    // Arrow head
    arrowPath.move(to: NSPoint(x: position.x, y: position.y + size))
    arrowPath.line(to: NSPoint(x: position.x - size * 0.5, y: position.y))
    arrowPath.line(to: NSPoint(x: position.x - size * 0.2, y: position.y))
    arrowPath.line(to: NSPoint(x: position.x - size * 0.2, y: position.y - size * 0.6))
    arrowPath.line(to: NSPoint(x: position.x + size * 0.2, y: position.y - size * 0.6))
    arrowPath.line(to: NSPoint(x: position.x + size * 0.2, y: position.y))
    arrowPath.line(to: NSPoint(x: position.x + size * 0.5, y: position.y))
    arrowPath.close()
    
    NSColor.white.withAlphaComponent(0.7).setFill()
    arrowPath.fill()
    
    // Subtle glow
    NSColor.white.withAlphaComponent(0.3).setStroke()
    arrowPath.lineWidth = 1
    arrowPath.stroke()
}

func saveImage(_ image: NSImage, to path: String) {
    guard let tiffData = image.tiffRepresentation,
          let bitmapImage = NSBitmapImageRep(data: tiffData),
          let pngData = bitmapImage.representation(using: .png, properties: [:]) else {
        print("❌ Failed to create PNG data")
        return
    }
    
    do {
        try pngData.write(to: URL(fileURLWithPath: path))
    } catch {
        print("❌ Failed to save image: \(error)")
    }
}

// Run the icon creation
createAppIcon()