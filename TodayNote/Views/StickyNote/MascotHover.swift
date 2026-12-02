import AppKit
import SwiftUI

// MARK: - 眼神跟随

/// 视线环境值：由悬浮图标按鼠标位置计算后注入，
/// 所有眼睛绘制部件（MascotEye / OPEye 等）读取后偏移瞳孔。
struct MascotGazeKey: EnvironmentKey {
    /// 单位化视线，分量范围 -1...1；y 为正表示看向下方。
    static let defaultValue = CGSize.zero
}

extension EnvironmentValues {
    var mascotGaze: CGSize {
        get { self[MascotGazeKey.self] }
        set { self[MascotGazeKey.self] = newValue }
    }
}

enum MascotHoverMath {
    /// 由鼠标在图标内的相对位置计算视线偏移（单位化，-1...1）。
    /// 返回值直接用于 SwiftUI 视图偏移：x 正 = 向右看，y 正 = 向下看。
    /// - Parameter point: 鼠标在图标内的局部坐标（SwiftUI 坐标系，原点左上，y 向下）。
    static func gazeFromLocalPoint(_ point: CGPoint, side: CGFloat) -> CGSize {
        let half = side / 2
        guard half > 0 else { return .zero }
        // 相对中心的位置：鼠标在上 → dy 为负（向上看），在下 → 为正（向下看）。
        let dx = (point.x - half) / half
        let dy = (point.y - half) / half
        let length = (dx * dx + dy * dy).squareRoot()
        guard length > 0.001 else { return .zero }
        let intensity = min(1, length)
        return CGSize(width: dx / length * intensity, height: dy / length * intensity)
    }

    /// 屏幕坐标系（原点左下，y 向上）版本：由图标中心与鼠标位置计算视线偏移。
    /// 返回值同样转换为视图方向（y 正 = 向下看）。
    static func gaze(iconCenter: CGPoint, mouse: CGPoint, fullIntensityDistance: CGFloat = 160) -> CGSize {
        let dx = mouse.x - iconCenter.x
        // 屏幕 y 向上，视图 y 向下，故取反使返回值符合视图方向约定。
        let dy = iconCenter.y - mouse.y
        let distance = (dx * dx + dy * dy).squareRoot()
        guard distance > 0.5 else { return .zero }
        let intensity = min(1, distance / max(1, fullIntensityDistance))
        return CGSize(width: dx / distance * intensity, height: dy / distance * intensity)
    }
}

// MARK: - 贴边吸附

/// 图标拖动结束后吸附到最近的屏幕边缘。
enum EdgeSnapper {
    enum Edge: CaseIterable {
        case left
        case right
        case top
        case bottom
    }

    /// 计算吸附后的窗口位置：贴靠最近的边，另一方向保持在可见区域内。
    static func snap(_ frame: NSRect, in visible: NSRect, margin: CGFloat = 8) -> NSRect {
        let distances: [(edge: Edge, distance: CGFloat)] = [
            (.left, frame.minX - visible.minX),
            (.right, visible.maxX - frame.maxX),
            (.top, visible.maxY - frame.maxY),
            (.bottom, frame.minY - visible.minY),
        ]
        guard let nearest = distances.min(by: { abs($0.distance) < abs($1.distance) })?.edge else {
            return frame
        }

        var result = frame
        switch nearest {
        case .left:
            result.origin.x = visible.minX + margin
        case .right:
            result.origin.x = visible.maxX - frame.width - margin
        case .top:
            result.origin.y = visible.maxY - frame.height - margin
        case .bottom:
            result.origin.y = visible.minY + margin
        }

        // 另一方向保持在可见区域内，避免贴边后跑出屏幕。
        let minX = visible.minX + margin
        let maxX = visible.maxX - frame.width - margin
        let minY = visible.minY + margin
        let maxY = visible.maxY - frame.height - margin
        result.origin.x = max(minX, min(maxX, result.origin.x))
        result.origin.y = max(minY, min(maxY, result.origin.y))
        return result
    }
}
