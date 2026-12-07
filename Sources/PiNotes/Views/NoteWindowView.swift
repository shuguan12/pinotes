import AppKit
import Observation
import SwiftUI

@MainActor
@Observable
final class NoteWindowModel {
    var content: String
    var isPinned: Bool
    var opacity: Double
    var isKeyWindow: Bool = false

    var onContentChange: ((String) -> Void)?
    var onTogglePin: (() -> Void)?
    var onOpacityChange: ((Double) -> Void)?
    var onOpacityCommit: ((Double) -> Void)?
    var onCreateNew: (() -> Void)?
    var onRequestClose: (() -> Void)?

    init(note: NoteItem) {
        self.content = note.content
        self.isPinned = note.isPinned
        self.opacity = note.opacity
    }
}

struct NoteWindowView: View {
    @Bindable var model: NoteWindowModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale
    @State private var isHoveringWindow = false

    var body: some View {
        ZStack {
            VisualEffectBackground(material: .popover, blendingMode: .behindWindow, state: .active)

            surfaceTint

            VStack(spacing: 0) {
                headerBar

                Rectangle()
                    .fill(separatorColor)
                    .frame(height: 1 / displayScale)

                editorArea
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.cornerRadius, style: .continuous)
                .strokeBorder(borderColor, lineWidth: max(1 / displayScale, 0.5))
        )
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) {
                isHoveringWindow = hovering
            }
        }
        .onChange(of: model.content) { _, newValue in
            model.onContentChange?(newValue)
        }
    }

    private var headerBar: some View {
        ZStack {
            WindowDragArea()

            HStack(spacing: 4) {
                ToolbarIconButton(
                    systemName: model.isPinned ? "pin.fill" : "pin",
                    tooltip: model.isPinned ? "取消置顶" : "始终置顶",
                    isActive: model.isPinned,
                    isDestructive: false
                ) {
                    model.onTogglePin?()
                }

                ToolbarIconButton(
                    systemName: "plus",
                    tooltip: "新建便签 (⌘N)",
                    isActive: false,
                    isDestructive: false
                ) {
                    model.onCreateNew?()
                }

                Spacer(minLength: 8)

                OpacitySliderControl(
                    value: Binding(
                        get: { model.opacity },
                        set: { newValue in
                            model.opacity = newValue
                            model.onOpacityChange?(newValue)
                        }
                    ),
                    range: DesignTokens.minOpacity...DesignTokens.maxOpacity,
                    onCommit: { finalValue in
                        model.onOpacityCommit?(finalValue)
                    }
                )

                ToolbarIconButton(
                    systemName: "xmark",
                    tooltip: "关闭便签 (⌘W)",
                    isActive: false,
                    isDestructive: true
                ) {
                    model.onRequestClose?()
                }
            }
            .padding(.horizontal, DesignTokens.headerHorizontalPadding)
            .opacity(isHoveringWindow ? 1.0 : DesignTokens.idleToolbarOpacity)
        }
        .frame(height: DesignTokens.headerHeight)
    }

    private var editorArea: some View {
        ZStack(alignment: .topLeading) {
            NoteEditorView(text: $model.content)

            if model.content.isEmpty {
                Text(DesignTokens.placeholderText)
                    .font(.system(size: DesignTokens.editorFontSize, weight: .regular))
                    .foregroundStyle(Color(nsColor: .tertiaryLabelColor))
                    .padding(.horizontal, DesignTokens.editorInsetHorizontal)
                    .padding(.vertical, DesignTokens.editorInsetVertical)
                    .allowsHitTesting(false)
            }
        }
    }

    private var surfaceTint: Color {
        colorScheme == .dark
            ? Color.black.opacity(0.16)
            : Color.white.opacity(0.32)
    }

    private var borderColor: Color {
        if colorScheme == .dark {
            return Color.white.opacity(model.isKeyWindow ? 0.18 : 0.12)
        } else {
            return Color.black.opacity(model.isKeyWindow ? 0.14 : 0.10)
        }
    }

    private var separatorColor: Color {
        colorScheme == .dark
            ? Color.white.opacity(0.06)
            : Color.black.opacity(0.06)
    }
}

private struct ToolbarIconButton: View {
    let systemName: String
    let tooltip: String
    let isActive: Bool
    let isDestructive: Bool
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: DesignTokens.toolbarIconSize, weight: .medium))
                .foregroundStyle(foregroundColor)
                .frame(width: DesignTokens.toolbarButtonSize, height: DesignTokens.toolbarButtonSize)
                .background(
                    RoundedRectangle(cornerRadius: DesignTokens.toolbarButtonCornerRadius, style: .continuous)
                        .fill(backgroundColor)
                )
                .contentShape(RoundedRectangle(cornerRadius: DesignTokens.toolbarButtonCornerRadius, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) {
                isHovering = hovering
            }
        }
        .help(tooltip)
    }

    private var foregroundColor: Color {
        if isDestructive && isHovering {
            return Color.red
        }
        if isActive {
            return Color.accentColor
        }
        return isHovering ? Color.primary : Color.secondary
    }

    private var backgroundColor: Color {
        guard isHovering else { return .clear }
        if isDestructive {
            return Color.red.opacity(colorScheme == .dark ? 0.18 : 0.12)
        }
        return colorScheme == .dark
            ? Color.white.opacity(0.08)
            : Color.black.opacity(0.06)
    }
}

private struct OpacitySliderControl: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let onCommit: (Double) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovering = false
    @State private var isDragging = false

    private var percentageText: String {
        "\(Int((value * 100).rounded()))%"
    }

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "circle.lefthalf.filled")
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(isHovering || isDragging ? Color.primary : Color.secondary)

            GeometryReader { geometry in
                let width = max(geometry.size.width, 1)
                let fraction = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
                let clampedFraction = min(max(fraction, 0), 1)
                let thumbDiameter: CGFloat = 9
                let thumbX = clampedFraction * (width - thumbDiameter)

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(trackBackgroundColor)
                        .frame(height: 3)

                    Capsule()
                        .fill(trackFillColor)
                        .frame(width: max(thumbX + thumbDiameter / 2, 3), height: 3)

                    Circle()
                        .fill(thumbColor)
                        .shadow(color: .black.opacity(0.22), radius: 1, y: 0.5)
                        .frame(width: thumbDiameter, height: thumbDiameter)
                        .offset(x: thumbX)
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { gesture in
                            isDragging = true
                            let progress = min(max(gesture.location.x / width, 0), 1)
                            let updated = range.lowerBound + progress * (range.upperBound - range.lowerBound)
                            value = (updated * 100).rounded() / 100
                        }
                        .onEnded { _ in
                            isDragging = false
                            onCommit(value)
                        }
                )
            }
            .frame(width: 48, height: DesignTokens.toolbarButtonSize)

            if isDragging {
                Text(percentageText)
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: 30, alignment: .trailing)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 4)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) {
                isHovering = hovering
            }
        }
        .animation(.easeOut(duration: 0.12), value: isDragging)
        .help("透明度 \(percentageText)")
    }

    private var trackBackgroundColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.16) : Color.black.opacity(0.14)
    }

    private var trackFillColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.62) : Color.black.opacity(0.55)
    }

    private var thumbColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.92) : Color.white
    }
}

private struct VisualEffectBackground: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode
    let state: NSVisualEffectView.State

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = state
    }
}

private struct WindowDragArea: NSViewRepresentable {
    func makeNSView(context: Context) -> DragRegionNSView {
        DragRegionNSView()
    }

    func updateNSView(_ nsView: DragRegionNSView, context: Context) {}
}

private final class DragRegionNSView: NSView {
    override func mouseDown(with event: NSEvent) {
        window?.performDrag(with: event)
    }

    override var mouseDownCanMoveWindow: Bool { true }
}
