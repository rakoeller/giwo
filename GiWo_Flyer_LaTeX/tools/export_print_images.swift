import CoreGraphics
import Foundation
import ImageIO
import PDFKit
import UniformTypeIdentifiers

let projectDirectory = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).deletingLastPathComponent()
let outputDirectory = projectDirectory.appendingPathComponent("druckbilder", isDirectory: true)
let dpi = 300.0
let pixelsPerMillimeter = dpi / 25.4
let bleed = Int((3 * pixelsPerMillimeter).rounded(.up))
let markGap = Int((3 * pixelsPerMillimeter).rounded(.up))
let markLength = Int((5 * pixelsPerMillimeter).rounded(.up))
let outerMargin = Int((2 * pixelsPerMillimeter).rounded(.up))
let markWidth = max(1, Int((0.25 * pixelsPerMillimeter).rounded()))

struct PrintPage {
    let pdfName: String
    let pageIndex: Int
    let imageName: String
    let trimImageName: String
}

let printPages = [
    PrintPage(
        pdfName: "flyer.pdf",
        pageIndex: 0,
        imageName: "flyer-aussenseite.png",
        trimImageName: "flyer-aussenseite-ohne-rand.png"
    ),
    PrintPage(
        pdfName: "flyer.pdf",
        pageIndex: 1,
        imageName: "flyer-innenseite.png",
        trimImageName: "flyer-innenseite-ohne-rand.png"
    ),
    PrintPage(
        pdfName: "plakat.pdf",
        pageIndex: 0,
        imageName: "plakat.png",
        trimImageName: "plakat-ohne-rand.png"
    )
]

func makeBitmapContext(width: Int, height: Int) -> CGContext {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    return CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
}

func writePNG(_ image: CGImage, to url: URL) throws {
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "PrintImageExport", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not create PNG destination: \(url.path)"])
    }

    let properties = [
        kCGImagePropertyDPIWidth: dpi,
        kCGImagePropertyDPIHeight: dpi
    ] as CFDictionary
    CGImageDestinationAddImage(destination, image, properties)

    guard CGImageDestinationFinalize(destination) else {
        throw NSError(domain: "PrintImageExport", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not write PNG: \(url.path)"])
    }
}

func drawCropMarks(in context: CGContext, around trimRect: CGRect) {
    let outside = CGFloat(bleed + markGap)
    let length = CGFloat(markLength)
    let left = trimRect.minX
    let right = trimRect.maxX
    let bottom = trimRect.minY
    let top = trimRect.maxY

    context.setStrokeColor(CGColor(gray: 0, alpha: 1))
    context.setLineWidth(CGFloat(markWidth))
    context.setLineCap(.butt)
    context.beginPath()

    for y in [bottom, top] {
        context.move(to: CGPoint(x: left - outside - length, y: y))
        context.addLine(to: CGPoint(x: left - outside, y: y))
        context.move(to: CGPoint(x: right + outside, y: y))
        context.addLine(to: CGPoint(x: right + outside + length, y: y))
    }

    for x in [left, right] {
        context.move(to: CGPoint(x: x, y: bottom - outside - length))
        context.addLine(to: CGPoint(x: x, y: bottom - outside))
        context.move(to: CGPoint(x: x, y: top + outside))
        context.addLine(to: CGPoint(x: x, y: top + outside + length))
    }

    context.strokePath()
}

func export(_ printPage: PrintPage) throws {
    let pdfURL = projectDirectory.appendingPathComponent("pdf", isDirectory: true).appendingPathComponent(printPage.pdfName)
    guard let document = PDFDocument(url: pdfURL), let page = document.page(at: printPage.pageIndex) else {
        throw NSError(domain: "PrintImageExport", code: 3, userInfo: [NSLocalizedDescriptionKey: "Could not open page \(printPage.pageIndex + 1) of \(pdfURL.lastPathComponent)"])
    }

    let pageBounds = page.bounds(for: .mediaBox)
    let trimWidth = Int((pageBounds.width * dpi / 72).rounded())
    let trimHeight = Int((pageBounds.height * dpi / 72).rounded())
    let trimContext = makeBitmapContext(width: trimWidth, height: trimHeight)
    trimContext.setFillColor(CGColor(gray: 1, alpha: 1))
    trimContext.fill(CGRect(x: 0, y: 0, width: trimWidth, height: trimHeight))
    trimContext.saveGState()
    trimContext.scaleBy(x: dpi / 72, y: dpi / 72)
    page.draw(with: .mediaBox, to: trimContext)
    trimContext.restoreGState()

    guard let trimImage = trimContext.makeImage() else {
        throw NSError(domain: "PrintImageExport", code: 4, userInfo: [NSLocalizedDescriptionKey: "Could not render \(pdfURL.lastPathComponent)"])
    }

    try writePNG(trimImage, to: outputDirectory.appendingPathComponent(printPage.trimImageName))
    print("Wrote \(printPage.trimImageName): \(trimWidth)x\(trimHeight) px at 300 dpi")

    let expandedWidth = trimWidth + 2 * bleed
    let expandedHeight = trimHeight + 2 * bleed
    let expandedRect = CGRect(x: -bleed, y: -bleed, width: expandedWidth, height: expandedHeight)
    let clampedImage = CIImage(cgImage: trimImage).clampedToExtent()
    guard let bleedImage = CIContext().createCGImage(clampedImage, from: expandedRect) else {
        throw NSError(domain: "PrintImageExport", code: 5, userInfo: [NSLocalizedDescriptionKey: "Could not extend bleed for \(pdfURL.lastPathComponent)"])
    }

    let outer = bleed + markGap + markLength + outerMargin
    let outputWidth = trimWidth + 2 * outer
    let outputHeight = trimHeight + 2 * outer
    let outputContext = makeBitmapContext(width: outputWidth, height: outputHeight)
    outputContext.setFillColor(CGColor(gray: 1, alpha: 1))
    outputContext.fill(CGRect(x: 0, y: 0, width: outputWidth, height: outputHeight))

    let bleedOrigin = CGFloat(outerMargin + markLength + markGap)
    outputContext.draw(bleedImage, in: CGRect(x: bleedOrigin, y: bleedOrigin, width: CGFloat(expandedWidth), height: CGFloat(expandedHeight)))
    let trimRect = CGRect(x: bleedOrigin + CGFloat(bleed), y: bleedOrigin + CGFloat(bleed), width: CGFloat(trimWidth), height: CGFloat(trimHeight))
    drawCropMarks(in: outputContext, around: trimRect)

    guard let outputImage = outputContext.makeImage() else {
        throw NSError(domain: "PrintImageExport", code: 6, userInfo: [NSLocalizedDescriptionKey: "Could not assemble \(printPage.imageName)"])
    }

    try writePNG(outputImage, to: outputDirectory.appendingPathComponent(printPage.imageName))
    print("Wrote \(printPage.imageName): \(outputWidth)x\(outputHeight) px at 300 dpi")
}

try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
for printPage in printPages {
    try export(printPage)
}