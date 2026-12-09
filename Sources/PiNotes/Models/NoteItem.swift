import Foundation
import CoreGraphics

struct NoteFrame: Codable, Equatable, Sendable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double

    init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    init(rect: CGRect) {
        self.x = Double(rect.origin.x)
        self.y = Double(rect.origin.y)
        self.width = Double(rect.size.width)
        self.height = Double(rect.size.height)
    }

    var cgRect: CGRect {
        CGRect(x: x, y: y, width: width, height: height)
    }
}

struct NoteItem: Codable, Identifiable, Equatable, Sendable {
    let id: UUID
    var content: String
    var frame: NoteFrame
    var isPinned: Bool
    var opacity: Double
    var createdAt: Date
    var updatedAt: Date

    static let defaultWidth: Double = DesignTokens.defaultWindowWidth
    static let defaultHeight: Double = DesignTokens.defaultWindowHeight
    static let minOpacity: Double = DesignTokens.minOpacity
    static let maxOpacity: Double = DesignTokens.maxOpacity
    static let defaultOpacity: Double = DesignTokens.defaultOpacity

    init(
        id: UUID = UUID(),
        content: String = "",
        frame: NoteFrame,
        isPinned: Bool = true,
        opacity: Double = NoteItem.defaultOpacity,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.content = content
        self.frame = frame
        self.isPinned = isPinned
        self.opacity = min(max(opacity, Self.minOpacity), Self.maxOpacity)
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var isEffectivelyEmpty: Bool {
        content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
