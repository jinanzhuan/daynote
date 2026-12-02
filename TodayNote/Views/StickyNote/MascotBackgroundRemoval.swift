import AppKit
import CoreImage
import Foundation
import Vision

/// 使用 Vision 主体分割，把带背景的 JPG 形象转换为透明背景 PNG。
/// 系统级 API（与照片 App「拷贝主体」同源），全部本地处理。
enum MascotBackgroundRemoval {
    static func removeBackground(for mascot: CustomMascot) async throws -> CustomMascot {
        let handler = VNImageRequestHandler(url: mascot.url)
        let request = VNGenerateForegroundInstanceMaskRequest()
        try handler.perform([request])
        guard let result = request.results?.first, !result.allInstances.isEmpty else {
            throw NSError(
                domain: "MascotBackgroundRemoval",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "未检测到前景主体，无法抠图"]
            )
        }
        let maskBuffer = try result.generateScaledMaskForImage(
            forInstances: result.allInstances,
            from: handler
        )

        let original = CIImage(contentsOf: mascot.url)!
        let mask = CIImage(cvPixelBuffer: maskBuffer)
        let clear = CIImage(color: CIColor(red: 0, green: 0, blue: 0, alpha: 0))
            .cropped(to: original.extent)

        guard let filter = CIFilter(name: "CIBlendWithMask") else {
            throw NSError(domain: "MascotBackgroundRemoval", code: 2,
                          userInfo: [NSLocalizedDescriptionKey: "Core Image 滤镜不可用"])
        }
        filter.setValue(original, forKey: kCIInputImageKey)
        filter.setValue(clear, forKey: kCIInputBackgroundImageKey)
        filter.setValue(mask, forKey: kCIInputMaskImageKey)

        guard let output = filter.outputImage,
              let cgImage = CIContext().createCGImage(output, from: output.extent) else {
            throw NSError(domain: "MascotBackgroundRemoval", code: 3,
                          userInfo: [NSLocalizedDescriptionKey: "图像合成失败"])
        }
        let rep = NSBitmapImageRep(cgImage: cgImage)
        guard let pngData = rep.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "MascotBackgroundRemoval", code: 4,
                          userInfo: [NSLocalizedDescriptionKey: "PNG 编码失败"])
        }

        let fileName = mascot.displayName + ".png"
        let target = CustomMascotStore.directory.appendingPathComponent(fileName)
        try pngData.write(to: target, options: .atomic)
        // 删除原 JPG，避免列表出现重复形象。
        try? FileManager.default.removeItem(at: mascot.url)

        return CustomMascot(
            fileName: fileName,
            displayName: mascot.displayName,
            url: target,
            isAnimated: false,
            alertSpeeches: mascot.alertSpeeches,
            scale: mascot.scale,
            headRatio: mascot.headRatio
        )
    }
}
