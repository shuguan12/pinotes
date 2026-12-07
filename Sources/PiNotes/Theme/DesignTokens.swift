import CoreGraphics
import SwiftUI

enum DesignTokens {
    static let defaultWindowWidth: Double = 300
    static let defaultWindowHeight: Double = 320
    static let minWindowWidth: CGFloat = 220
    static let minWindowHeight: CGFloat = 180
    static let cascadeOffsetX: CGFloat = 28
    static let cascadeOffsetY: CGFloat = -28

    static let cornerRadius: CGFloat = 12
    static let headerHeight: CGFloat = 34
    static let headerHorizontalPadding: CGFloat = 10
    static let toolbarButtonSize: CGFloat = 24
    static let toolbarButtonCornerRadius: CGFloat = 6
    static let toolbarIconSize: CGFloat = 12.5
    static let idleToolbarOpacity: Double = 0.55

    static let editorFontSize: CGFloat = 13.5
    static let editorLineSpacing: CGFloat = 4
    static let editorParagraphSpacing: CGFloat = 4
    static let editorInsetHorizontal: CGFloat = 14
    static let editorInsetVertical: CGFloat = 10

    static let minOpacity: Double = 0.30
    static let maxOpacity: Double = 1.00
    static let defaultOpacity: Double = 0.95

    static let placeholderText = "记点什么…"
}
