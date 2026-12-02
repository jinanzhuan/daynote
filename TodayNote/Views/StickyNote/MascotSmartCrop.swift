import AppKit
import Vision

/// 素材智能裁剪：让任意大图在 72px 图标里呈现正确构图。
///
/// - 透明底立绘：裁掉四周透明区域，让角色撑满画面。
/// - 带背景壁纸：用 Vision 检测人体 / 人脸，裁出头像特写构图。
enum MascotSmartCrop {
    /// 透明底：裁剪到非透明像素的包围盒。
    /// 用降采样快速扫描包围盒，再映射回原尺寸裁剪。
    static func trimTransparent(_ image: NSImage) -> NSImage {
        guard let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff) else { return image }
        let width = rep.pixelsWide
        let height = rep.pixelsHigh
        guard width > 8, height > 8 else { return image }

        // 降采样扫描包围盒（大图逐像素扫描太慢）。
        let sampleW = min(width, 128)
        let sampleH = min(height, 128)
        let scaled = NSImage(size: NSSize(width: sampleW, height: sampleH))
        scaled.lockFocus()
        image.draw(in: NSRect(x: 0, y: 0, width: sampleW, height: sampleH))
        scaled.unlockFocus()
        guard let scaledRep = NSBitmapImageRep(data: scaled.tiffRepresentation!) else { return image }

        var minX = sampleW
        var minY = sampleH
        var maxX = -1
        var maxY = -1
        for y in 0..<sampleH {
            for x in 0..<sampleW {
                if let color = scaledRep.colorAt(x: x, y: y), color.alphaComponent > 0.05 {
                    minX = min(minX, x)
                    maxX = max(maxX, x)
                    minY = min(minY, y)
                    maxY = max(maxY, y)
                }
            }
        }
        guard maxX >= minX, maxY >= minY else { return image }

        // 映射回原始尺寸，四周留 2px 余量。
        let scaleX = CGFloat(width) / CGFloat(sampleW)
        let scaleY = CGFloat(height) / CGFloat(sampleH)
        let boxWidthInt = maxX - minX + 1
        let boxHeightInt = maxY - minY + 1
        let boxWidth = CGFloat(boxWidthInt)
        let boxHeight = CGFloat(boxHeightInt)
        let cropX = max(CGFloat(0), CGFloat(minX) * scaleX - 2)
        let cropY = max(CGFloat(0), CGFloat(minY) * scaleY - 2)
        let cropW = min(CGFloat(width), boxWidth * scaleX + 4)
        let cropH = min(CGFloat(height), boxHeight * scaleY + 4)
        let cropRect = CGRect(x: cropX, y: cropY, width: cropW, height: cropH)
        guard cropRect.width > 8, cropRect.height > 8,
              let cropped = rep.cgImage?.cropping(to: cropRect) else { return image }
        // 裁剪矩形是像素单位；Retina 下需换算回点尺寸，否则图像会按 2 倍显示。
        let backingScale = CGFloat(rep.pixelsWide) / max(1, image.size.width)
        return NSImage(
            cgImage: cropped,
            size: NSSize(width: cropRect.width / backingScale, height: cropRect.height / backingScale)
        )
    }

    /// 带背景壁纸：检测最大人体，裁出「头 + 肩」的头像特写竖框。
    /// 未检测到人体时尝试人脸；都没有则返回 nil（调用方使用整图）。
    static func cropToFace(_ image: NSImage) -> NSImage? {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

        var focusRect: CGRect?
        let bodyRequest = VNDetectHumanRectanglesRequest()
        bodyRequest.upperBodyOnly = false
        try? handler.perform([bodyRequest])
        if let observations = bodyRequest.results, !observations.isEmpty {
            // 取面积最大的人体。
            let best = observations.max { $0.boundingBox.width * $0.boundingBox.height < $1.boundingBox.width * $1.boundingBox.height }
            if let box = best?.boundingBox { focusRect = box }
        }
        if focusRect == nil {
            let faceRequest = VNDetectFaceRectanglesRequest()
            try? handler.perform([faceRequest])
            if let observations = faceRequest.results, !observations.isEmpty {
                let best = observations.max { $0.boundingBox.width * $0.boundingBox.height < $1.boundingBox.width * $1.boundingBox.height }
                if let box = best?.boundingBox { focusRect = box }
            }
        }
        guard let observed = focusRect else { return nil }

        // Vision 坐标系原点在左下，转回图像坐标（原点左上）。
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        let flippedY = height - (observed.origin.y + observed.height) * height

        let boxWidth = observed.width * width
        let boxTop = flippedY
        let boxHeight = observed.height * height

        // 头像特写框：宽为检测框的 2.2 倍（居中），高为检测框的 3.4 倍（向下含肩部）。
        let cropWidth = min(width, boxWidth * 2.2)
        let cropHeight = min(height, boxHeight * 3.4)
        var cropX = boxWidth / 2 + (observed.origin.x * width) - cropWidth / 2
        var cropY = boxTop - (cropHeight - boxHeight) * 0.3
        cropX = max(0, min(width - cropWidth, cropX))
        cropY = max(0, min(height - cropHeight, cropY))
        let cropRect = CGRect(x: cropX, y: cropY, width: cropWidth, height: cropHeight)
        guard cropRect.width > 16, cropRect.height > 16,
              let cropped = cgImage.cropping(to: cropRect) else { return nil }

        return NSImage(cgImage: cropped, size: NSSize(width: cropRect.width, height: cropRect.height))
    }
}
