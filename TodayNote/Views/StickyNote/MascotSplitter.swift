import AppKit
import SwiftUI

/// 伪 Live2D 分层动画：把透明底立绘按颈部比例切成头 / 身两片，
/// 头部绕颈部轻微摆动、身体呼吸起伏，合成后接近看板娘效果。
/// 仅对带透明通道的素材启用（带背景图切开会露背景）。
struct MascotSplitPersonView: View {
    let headImage: NSImage
    let bodyImage: NSImage
    let headTilt: Double
    let breath: CGFloat
    let displayHeight: CGFloat

    var body: some View {
        ZStack(alignment: .top) {
            Image(nsImage: bodyImage)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .offset(y: breath * 1.5)
            Image(nsImage: headImage)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .rotationEffect(.degrees(headTilt), anchor: .bottom)
        }
        .frame(height: displayHeight)
    }
}

enum MascotSplitter {
    /// 检测图片是否为透明底（有 alpha 通道且角落/边缘像素透明）。
    static func hasTransparency(_ image: NSImage) -> Bool {
        guard let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff) else { return false }
        guard rep.samplesPerPixel == 4 || rep.bitsPerPixel == 32 else { return false }
        let width = rep.pixelsWide
        let height = rep.pixelsHigh
        let samplePoints: [(Int, Int)] = [
            (0, 0), (width - 1, 0), (0, height - 1), (width - 1, height - 1),
            (width / 2, 0), (width / 2, height - 1),
        ]
        for (x, y) in samplePoints {
            if let color = rep.colorAt(x: x, y: y), color.alphaComponent < 0.98 {
                return true
            }
        }
        return false
    }

    /// 把立绘切成头 / 身两片。headRatio 为头部占整体高度的比例（切线即颈部）。
    static func split(_ image: NSImage, headRatio: CGFloat) -> (head: NSImage, body: NSImage)? {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let width = cgImage.width
        let height = cgImage.height
        let splitY = Int(CGFloat(height) * max(0.2, min(0.7, headRatio)))
        guard splitY > 4, height - splitY > 4 else { return nil }

        guard let headCG = cgImage.cropping(to: CGRect(x: 0, y: 0, width: width, height: splitY)),
              let bodyCG = cgImage.cropping(to: CGRect(x: 0, y: splitY, width: width, height: height - splitY)) else {
            return nil
        }
        let head = NSImage(cgImage: headCG, size: NSSize(width: width, height: splitY))
        let body = NSImage(cgImage: bodyCG, size: NSSize(width: width, height: height - splitY))
        return (head, body)
    }
}
