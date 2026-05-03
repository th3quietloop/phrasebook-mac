import Foundation
import CoreGraphics

enum RingAction: Sendable, Equatable {
    case scrollUp
    case scrollDown
    case confirm
    case ignore
}

enum RingMode: String, Sendable, CaseIterable, Identifiable, Codable {
    case shutter
    case f15

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .shutter: return "Camera Shutter (default)"
        case .f15: return "F15 (toggle on the ring)"
        }
    }
}

enum KeyMapper {
    static let nxKeyTypeSoundUp: Int32 = 0
    static let nxKeyTypeSoundDown: Int32 = 1
    static let nxKeyTypePlay: Int32 = 16

    static func actionForSystemDefinedKey(keyCode: Int32) -> RingAction {
        switch keyCode {
        case nxKeyTypeSoundUp: return .scrollUp
        case nxKeyTypeSoundDown: return .scrollDown
        case nxKeyTypePlay: return .confirm
        default: return .ignore
        }
    }

    static func actionForVirtualKey(_ keyCode: Int64, mode: RingMode) -> RingAction {
        switch (mode, keyCode) {
        case (.f15, 0x71): return .confirm
        case (_, 0x24): return .confirm
        case (_, 0x4C): return .confirm
        default: return .ignore
        }
    }
}
