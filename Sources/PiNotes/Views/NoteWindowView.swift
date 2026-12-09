import AppKit
import QuartzCore

@MainActor
final class NoteWindowView: NSVisualEffectView {
    let editorView: NoteEditorView

    var onContentChange: ((String) -> Void)?
    var onTogglePin: (() -> Void)?
    var onOpacityChange: ((Double) -> Void)?
    var onOpacityCommit: ((Double) -> Void)?
    var onCreateNew: (() -> Void)?
    var onRequestClose: (() -> Void)?

    var content: String {
        editorView.text
    }

    var isPinned: Bool {
        didSet {
            updatePinButtonState()
        }
    }

    var opacityValue: Double {
        didSet {
            opacityControl.value = opacityValue
        }
    }

    var isKeyWindow: Bool = false {
        didSet {
            updateAppearanceColors()
        }
    }

    private let surfaceTintView = NSView()
    private let headerView = DragHeaderView()
    private let toolbarContentView = NSView()
    private let separatorView = NSView()
    private let borderOverlayView = NonInteractiveOverlayView()

    private let pinButton: ToolbarIconButton
    private let newButton: ToolbarIconButton
    private let opacityControl: OpacitySliderControl
    private let closeButton: ToolbarIconButton

    private var separatorHeightConstraint: NSLayoutConstraint?
    private var hoverTrackingArea: NSTrackingArea?
    private var isHoveringWindow = false
    private var isDraggingOpacity = false

    init(note: NoteItem) {
        self.isPinned = note.isPinned
        self.opacityValue = note.opacity
        self.editorView = NoteEditorView(initialText: note.content)

        self.pinButton = ToolbarIconButton(
            systemName: note.isPinned ? "pin.fill" : "pin",
            tooltip: note.isPinned ? "取消置顶" : "始终置顶",
            isActive: note.isPinned,
            isDestructive: false
        )
        self.newButton = ToolbarIconButton(
            systemName: "plus",
            tooltip: "新建便签 (⌘N)",
            isActive: false,
            isDestructive: false
        )
        self.opacityControl = OpacitySliderControl(
            value: note.opacity,
            range: DesignTokens.minOpacity...DesignTokens.maxOpacity
        )
        self.closeButton = ToolbarIconButton(
            systemName: "xmark",
            tooltip: "关闭便签 (⌘W)",
            isActive: false,
            isDestructive: true
        )

        super.init(frame: .zero)

        setupVisualEffect()
        setupHierarchy()
        setupConstraints()
        bindActions()
        updateToolbarOpacity(animated: false)
        updateAppearanceColors()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupVisualEffect() {
        material = .popover
        blendingMode = .behindWindow
        state = .active
        wantsLayer = true
        layer?.cornerRadius = DesignTokens.cornerRadius
        layer?.cornerCurve = .continuous
        layer?.masksToBounds = true
    }

    private func setupHierarchy() {
        surfaceTintView.translatesAutoresizingMaskIntoConstraints = false
        surfaceTintView.wantsLayer = true
        addSubview(surfaceTintView)

        headerView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(headerView)

        toolbarContentView.translatesAutoresizingMaskIntoConstraints = false
        toolbarContentView.wantsLayer = true
        headerView.addSubview(toolbarContentView)

        for control in [pinButton, newButton, opacityControl, closeButton] {
            control.translatesAutoresizingMaskIntoConstraints = false
            toolbarContentView.addSubview(control)
        }

        separatorView.translatesAutoresizingMaskIntoConstraints = false
        separatorView.wantsLayer = true
        addSubview(separatorView)

        editorView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(editorView)

        borderOverlayView.translatesAutoresizingMaskIntoConstraints = false
        borderOverlayView.wantsLayer = true
        borderOverlayView.layer?.cornerRadius = DesignTokens.cornerRadius
        borderOverlayView.layer?.cornerCurve = .continuous
        borderOverlayView.layer?.backgroundColor = NSColor.clear.cgColor
        addSubview(borderOverlayView)
    }

    private func setupConstraints() {
        let separatorHeight = separatorView.heightAnchor.constraint(equalToConstant: 0.5)
        self.separatorHeightConstraint = separatorHeight

        NSLayoutConstraint.activate([
            surfaceTintView.leadingAnchor.constraint(equalTo: leadingAnchor),
            surfaceTintView.trailingAnchor.constraint(equalTo: trailingAnchor),
            surfaceTintView.topAnchor.constraint(equalTo: topAnchor),
            surfaceTintView.bottomAnchor.constraint(equalTo: bottomAnchor),

            headerView.leadingAnchor.constraint(equalTo: leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: trailingAnchor),
            headerView.topAnchor.constraint(equalTo: topAnchor),
            headerView.heightAnchor.constraint(equalToConstant: DesignTokens.headerHeight),

            toolbarContentView.leadingAnchor.constraint(
                equalTo: headerView.leadingAnchor,
                constant: DesignTokens.headerHorizontalPadding
            ),
            toolbarContentView.trailingAnchor.constraint(
                equalTo: headerView.trailingAnchor,
                constant: -DesignTokens.headerHorizontalPadding
            ),
            toolbarContentView.topAnchor.constraint(equalTo: headerView.topAnchor),
            toolbarContentView.bottomAnchor.constraint(equalTo: headerView.bottomAnchor),

            pinButton.leadingAnchor.constraint(equalTo: toolbarContentView.leadingAnchor),
            pinButton.centerYAnchor.constraint(equalTo: toolbarContentView.centerYAnchor),

            newButton.leadingAnchor.constraint(equalTo: pinButton.trailingAnchor, constant: 4),
            newButton.centerYAnchor.constraint(equalTo: toolbarContentView.centerYAnchor),

            closeButton.trailingAnchor.constraint(equalTo: toolbarContentView.trailingAnchor),
            closeButton.centerYAnchor.constraint(equalTo: toolbarContentView.centerYAnchor),

            opacityControl.trailingAnchor.constraint(equalTo: closeButton.leadingAnchor, constant: -4),
            opacityControl.centerYAnchor.constraint(equalTo: toolbarContentView.centerYAnchor),
            opacityControl.leadingAnchor.constraint(greaterThanOrEqualTo: newButton.trailingAnchor, constant: 8),

            separatorView.leadingAnchor.constraint(equalTo: leadingAnchor),
            separatorView.trailingAnchor.constraint(equalTo: trailingAnchor),
            separatorView.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            separatorHeight,

            editorView.leadingAnchor.constraint(equalTo: leadingAnchor),
            editorView.trailingAnchor.constraint(equalTo: trailingAnchor),
            editorView.topAnchor.constraint(equalTo: separatorView.bottomAnchor),
            editorView.bottomAnchor.constraint(equalTo: bottomAnchor),

            borderOverlayView.leadingAnchor.constraint(equalTo: leadingAnchor),
            borderOverlayView.trailingAnchor.constraint(equalTo: trailingAnchor),
            borderOverlayView.topAnchor.constraint(equalTo: topAnchor),
            borderOverlayView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    private func bindActions() {
        editorView.onTextChange = { [weak self] newText in
            self?.onContentChange?(newText)
        }

        pinButton.onAction = { [weak self] in
            self?.onTogglePin?()
        }

        newButton.onAction = { [weak self] in
            self?.onCreateNew?()
        }

        closeButton.onAction = { [weak self] in
            self?.onRequestClose?()
        }

        opacityControl.onDraggingStateChange = { [weak self] dragging in
            guard let self else { return }
            self.isDraggingOpacity = dragging
            self.updateToolbarOpacity(animated: true)
        }

        opacityControl.onValueChange = { [weak self] newValue in
            guard let self else { return }
            self.opacityValue = newValue
            self.onOpacityChange?(newValue)
        }

        opacityControl.onValueCommit = { [weak self] finalValue in
            guard let self else { return }
            self.opacityValue = finalValue
            self.onOpacityCommit?(finalValue)
        }
    }

    private func updatePinButtonState() {
        pinButton.update(
            systemName: isPinned ? "pin.fill" : "pin",
            tooltip: isPinned ? "取消置顶" : "始终置顶",
            isActive: isPinned
        )
    }

    private func updateToolbarOpacity(animated: Bool) {
        let targetAlpha: CGFloat = (isHoveringWindow || isDraggingOpacity)
            ? 1.0
            : CGFloat(DesignTokens.idleToolbarOpacity)
        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.15
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                toolbarContentView.animator().alphaValue = targetAlpha
            }
        } else {
            toolbarContentView.alphaValue = targetAlpha
        }
    }

    private var isDarkAppearance: Bool {
        effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }

    private var backingScale: CGFloat {
        max(window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2.0, 1.0)
    }

    private func updateAppearanceColors() {
        let dark = isDarkAppearance
        let hairline = max(1.0 / backingScale, 0.5)

        surfaceTintView.layer?.backgroundColor = (
            dark ? NSColor.black.withAlphaComponent(0.16) : NSColor.white.withAlphaComponent(0.32)
        ).cgColor

        let borderColor: NSColor
        if dark {
            borderColor = NSColor.white.withAlphaComponent(isKeyWindow ? 0.18 : 0.12)
        } else {
            borderColor = NSColor.black.withAlphaComponent(isKeyWindow ? 0.14 : 0.10)
        }
        borderOverlayView.layer?.borderWidth = hairline
        borderOverlayView.layer?.borderColor = borderColor.cgColor

        separatorHeightConstraint?.constant = hairline
        separatorView.layer?.backgroundColor = (
            dark ? NSColor.white.withAlphaComponent(0.06) : NSColor.black.withAlphaComponent(0.06)
        ).cgColor
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateAppearanceColors()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateAppearanceColors()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        updateAppearanceColors()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverTrackingArea {
            removeTrackingArea(hoverTrackingArea)
        }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        hoverTrackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        isHoveringWindow = true
        updateToolbarOpacity(animated: true)
    }

    override func mouseExited(with event: NSEvent) {
        isHoveringWindow = false
        updateToolbarOpacity(animated: true)
    }
}

// MARK: - Helper Views

private final class DragHeaderView: NSView {
    override func mouseDown(with event: NSEvent) {
        window?.performDrag(with: event)
    }

    override var mouseDownCanMoveWindow: Bool { true }
}

private final class NonInteractiveOverlayView: NSView {
    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }
}

@MainActor
private final class ToolbarIconButton: NSView {
    var onAction: (() -> Void)?

    private let iconView = NSImageView()
    private var systemName: String
    private var isActive: Bool
    private let isDestructive: Bool
    private var isHovering = false
    private var isPressed = false
    private var trackingAreaRef: NSTrackingArea?

    init(systemName: String, tooltip: String, isActive: Bool, isDestructive: Bool) {
        self.systemName = systemName
        self.isActive = isActive
        self.isDestructive = isDestructive
        super.init(frame: .zero)

        self.toolTip = tooltip
        wantsLayer = true
        layer?.cornerRadius = DesignTokens.toolbarButtonCornerRadius
        layer?.cornerCurve = .continuous

        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.imageScaling = .scaleNone
        addSubview(iconView)

        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: DesignTokens.toolbarButtonSize),
            heightAnchor.constraint(equalToConstant: DesignTokens.toolbarButtonSize),
            iconView.centerXAnchor.constraint(equalTo: centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])

        refreshIcon()
        updateColors(animated: false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var mouseDownCanMoveWindow: Bool { false }

    func update(systemName: String, tooltip: String, isActive: Bool) {
        self.systemName = systemName
        self.toolTip = tooltip
        self.isActive = isActive
        refreshIcon()
        updateColors(animated: false)
    }

    private func refreshIcon() {
        let config = NSImage.SymbolConfiguration(pointSize: DesignTokens.toolbarIconSize, weight: .medium)
        let image = NSImage(systemSymbolName: systemName, accessibilityDescription: toolTip)?
            .withSymbolConfiguration(config)
        image?.isTemplate = true
        iconView.image = image
    }

    private var isDarkAppearance: Bool {
        effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }

    private func updateColors(animated: Bool) {
        let dark = isDarkAppearance

        let fgColor: NSColor
        if isDestructive && isHovering {
            fgColor = .systemRed
        } else if isActive {
            fgColor = .controlAccentColor
        } else {
            fgColor = isHovering ? .labelColor : .secondaryLabelColor
        }

        let bgColor: NSColor
        if isHovering {
            if isDestructive {
                bgColor = NSColor.systemRed.withAlphaComponent(dark ? 0.18 : 0.12)
            } else {
                bgColor = dark
                    ? NSColor.white.withAlphaComponent(isPressed ? 0.14 : 0.08)
                    : NSColor.black.withAlphaComponent(isPressed ? 0.11 : 0.06)
            }
        } else {
            bgColor = .clear
        }

        let apply = {
            self.iconView.contentTintColor = fgColor
            self.layer?.backgroundColor = bgColor.cgColor
        }

        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.12
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                apply()
            }
        } else {
            apply()
        }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateColors(animated: false)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingAreaRef {
            removeTrackingArea(trackingAreaRef)
        }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingAreaRef = area
    }

    override func mouseEntered(with event: NSEvent) {
        isHovering = true
        updateColors(animated: true)
    }

    override func mouseExited(with event: NSEvent) {
        isHovering = false
        isPressed = false
        updateColors(animated: true)
    }

    override func mouseDown(with event: NSEvent) {
        isPressed = true
        updateColors(animated: false)
    }

    override func mouseUp(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let inside = bounds.contains(point)
        isPressed = false
        updateColors(animated: true)
        if inside {
            onAction?()
        }
    }
}

@MainActor
private final class OpacitySliderControl: NSView {
    var onValueChange: ((Double) -> Void)?
    var onValueCommit: ((Double) -> Void)?
    var onDraggingStateChange: ((Bool) -> Void)?

    var value: Double {
        didSet {
            let clamped = min(max(value, range.lowerBound), range.upperBound)
            if clamped != value {
                value = clamped
                return
            }
            updateTooltipAndPercent()
            sliderTrack.value = clamped
        }
    }

    private let range: ClosedRange<Double>
    private let iconView = NSImageView()
    private let sliderTrack: OpacityTrackView
    private let percentLabel = NSTextField(labelWithString: "")
    private let stackView = NSStackView()
    private var trackingAreaRef: NSTrackingArea?
    private var isHovering = false
    private var isDragging = false

    init(value: Double, range: ClosedRange<Double>) {
        self.range = range
        let clamped = min(max(value, range.lowerBound), range.upperBound)
        self.value = clamped
        self.sliderTrack = OpacityTrackView(value: clamped, range: range)
        super.init(frame: .zero)

        let config = NSImage.SymbolConfiguration(pointSize: 11.5, weight: .medium)
        let image = NSImage(systemSymbolName: "circle.lefthalf.filled", accessibilityDescription: "透明度")?
            .withSymbolConfiguration(config)
        image?.isTemplate = true
        iconView.image = image
        iconView.imageScaling = .scaleNone

        percentLabel.font = NSFont.monospacedSystemFont(ofSize: 10.5, weight: .medium)
        percentLabel.textColor = .secondaryLabelColor
        percentLabel.alignment = .right
        percentLabel.isHidden = true
        percentLabel.translatesAutoresizingMaskIntoConstraints = false
        percentLabel.widthAnchor.constraint(equalToConstant: 30).isActive = true

        sliderTrack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            sliderTrack.widthAnchor.constraint(equalToConstant: 48),
            sliderTrack.heightAnchor.constraint(equalToConstant: DesignTokens.toolbarButtonSize)
        ])

        stackView.orientation = .horizontal
        stackView.alignment = .centerY
        stackView.spacing = 5
        stackView.edgeInsets = NSEdgeInsets(top: 0, left: 4, bottom: 0, right: 4)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.addArrangedSubview(iconView)
        stackView.addArrangedSubview(sliderTrack)
        stackView.addArrangedSubview(percentLabel)
        addSubview(stackView)

        NSLayoutConstraint.activate([
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor),
            stackView.topAnchor.constraint(equalTo: topAnchor),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor),
            heightAnchor.constraint(equalToConstant: DesignTokens.toolbarButtonSize)
        ])

        sliderTrack.onDraggingChange = { [weak self] dragging in
            guard let self else { return }
            self.isDragging = dragging
            self.percentLabel.isHidden = !dragging
            self.updateIconTint()
            self.onDraggingStateChange?(dragging)
        }
        sliderTrack.onValueChange = { [weak self] newValue in
            guard let self else { return }
            self.value = newValue
            self.onValueChange?(newValue)
        }
        sliderTrack.onValueCommit = { [weak self] finalValue in
            guard let self else { return }
            self.value = finalValue
            self.onValueCommit?(finalValue)
        }

        updateTooltipAndPercent()
        updateIconTint()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var mouseDownCanMoveWindow: Bool { false }

    private func updateTooltipAndPercent() {
        let percent = "\(Int((value * 100).rounded()))%"
        percentLabel.stringValue = percent
        toolTip = "透明度 \(percent)"
    }

    private func updateIconTint() {
        iconView.contentTintColor = (isHovering || isDragging) ? .labelColor : .secondaryLabelColor
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingAreaRef {
            removeTrackingArea(trackingAreaRef)
        }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingAreaRef = area
    }

    override func mouseEntered(with event: NSEvent) {
        isHovering = true
        updateIconTint()
    }

    override func mouseExited(with event: NSEvent) {
        isHovering = false
        updateIconTint()
    }
}

@MainActor
private final class OpacityTrackView: NSView {
    var onValueChange: ((Double) -> Void)?
    var onValueCommit: ((Double) -> Void)?
    var onDraggingChange: ((Bool) -> Void)?

    var value: Double {
        didSet {
            needsDisplay = true
        }
    }

    private let range: ClosedRange<Double>

    init(value: Double, range: ClosedRange<Double>) {
        self.value = value
        self.range = range
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var mouseDownCanMoveWindow: Bool { false }

    private var isDarkAppearance: Bool {
        effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        let dark = isDarkAppearance
        let width = max(bounds.width, 1)
        let midY = bounds.midY
        let trackHeight: CGFloat = 3
        let thumbDiameter: CGFloat = 9

        let fraction = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
        let clampedFraction = min(max(fraction, 0), 1)
        let thumbX = clampedFraction * (width - thumbDiameter)

        // Track background
        let bgRect = NSRect(x: 0, y: midY - trackHeight / 2, width: width, height: trackHeight)
        let bgPath = NSBezierPath(roundedRect: bgRect, xRadius: trackHeight / 2, yRadius: trackHeight / 2)
        (dark ? NSColor.white.withAlphaComponent(0.16) : NSColor.black.withAlphaComponent(0.14)).setFill()
        bgPath.fill()

        // Track active fill
        let fillWidth = max(thumbX + thumbDiameter / 2, trackHeight)
        let fillRect = NSRect(x: 0, y: midY - trackHeight / 2, width: fillWidth, height: trackHeight)
        let fillPath = NSBezierPath(roundedRect: fillRect, xRadius: trackHeight / 2, yRadius: trackHeight / 2)
        (dark ? NSColor.white.withAlphaComponent(0.62) : NSColor.black.withAlphaComponent(0.55)).setFill()
        fillPath.fill()

        // Thumb with subtle shadow
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.22)
        shadow.shadowBlurRadius = 2
        shadow.shadowOffset = NSSize(width: 0, height: -0.5)
        shadow.set()

        let thumbRect = NSRect(x: thumbX, y: midY - thumbDiameter / 2, width: thumbDiameter, height: thumbDiameter)
        let thumbPath = NSBezierPath(ovalIn: thumbRect)
        (dark ? NSColor.white.withAlphaComponent(0.92) : NSColor.white).setFill()
        thumbPath.fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        onDraggingChange?(true)
        updateValue(for: event, commit: false)
    }

    override func mouseDragged(with event: NSEvent) {
        updateValue(for: event, commit: false)
    }

    override func mouseUp(with event: NSEvent) {
        updateValue(for: event, commit: true)
        onDraggingChange?(false)
    }

    private func updateValue(for event: NSEvent, commit: Bool) {
        let point = convert(event.locationInWindow, from: nil)
        let width = max(bounds.width, 1)
        let progress = min(max(Double(point.x / width), 0), 1)
        let updated = range.lowerBound + progress * (range.upperBound - range.lowerBound)
        let rounded = (updated * 100).rounded() / 100
        value = rounded
        if commit {
            onValueCommit?(rounded)
        } else {
            onValueChange?(rounded)
        }
    }
}
