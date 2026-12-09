import AppKit

@MainActor
final class NoteEditorView: NSView, NSTextViewDelegate {
    let scrollView: NSScrollView
    let textView: PlainNoteTextView
    private let placeholderLabel: NonInteractiveTextField

    var onTextChange: ((String) -> Void)?

    var text: String {
        get { textView.string }
        set {
            guard textView.string != newValue else { return }
            let selectedRanges = textView.selectedRanges
            textView.string = newValue
            applyParagraphStyle()
            textView.selectedRanges = selectedRanges
            updatePlaceholderVisibility()
        }
    }

    init(initialText: String) {
        self.scrollView = NSScrollView()
        self.textView = PlainNoteTextView()
        self.placeholderLabel = NonInteractiveTextField(labelWithString: DesignTokens.placeholderText)
        super.init(frame: .zero)

        setupScrollViewAndTextView(initialText: initialText)
        setupPlaceholder()
        setupConstraints()
        updatePlaceholderVisibility()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupScrollViewAndTextView(initialText: String) {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.scrollerStyle = .overlay

        textView.delegate = self
        textView.drawsBackground = false
        textView.backgroundColor = .clear
        textView.isRichText = false
        textView.importsGraphics = false
        textView.allowsUndo = true
        textView.usesFindBar = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false

        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.minSize = NSSize(width: 0, height: 0)

        textView.textContainer?.containerSize = NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainerInset = NSSize(
            width: DesignTokens.editorInsetHorizontal,
            height: DesignTokens.editorInsetVertical
        )

        let attributes = makeTypingAttributes()
        textView.typingAttributes = attributes
        textView.font = attributes[.font] as? NSFont
        textView.textColor = .labelColor
        textView.insertionPointColor = .controlAccentColor

        textView.string = initialText
        applyParagraphStyle()

        scrollView.documentView = textView
        addSubview(scrollView)
    }

    private func setupPlaceholder() {
        placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        placeholderLabel.font = NSFont.systemFont(ofSize: DesignTokens.editorFontSize, weight: .regular)
        placeholderLabel.textColor = .tertiaryLabelColor
        placeholderLabel.lineBreakMode = .byTruncatingTail
        addSubview(placeholderLabel)
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),

            placeholderLabel.leadingAnchor.constraint(
                equalTo: leadingAnchor,
                constant: DesignTokens.editorInsetHorizontal
            ),
            placeholderLabel.topAnchor.constraint(
                equalTo: topAnchor,
                constant: DesignTokens.editorInsetVertical
            ),
            placeholderLabel.trailingAnchor.constraint(
                lessThanOrEqualTo: trailingAnchor,
                constant: -DesignTokens.editorInsetHorizontal
            )
        ])
    }

    private func makeTypingAttributes() -> [NSAttributedString.Key: Any] {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = DesignTokens.editorLineSpacing
        paragraphStyle.paragraphSpacing = DesignTokens.editorParagraphSpacing
        paragraphStyle.lineBreakMode = .byWordWrapping
        return [
            .font: NSFont.systemFont(ofSize: DesignTokens.editorFontSize, weight: .regular),
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: paragraphStyle
        ]
    }

    private func applyParagraphStyle() {
        let attributes = makeTypingAttributes()
        textView.typingAttributes = attributes
        guard let storage = textView.textStorage, storage.length > 0 else { return }
        storage.addAttributes(attributes, range: NSRange(location: 0, length: storage.length))
    }

    private func updatePlaceholderVisibility() {
        placeholderLabel.isHidden = !textView.string.isEmpty
    }

    // MARK: - NSTextViewDelegate

    func textDidChange(_ notification: Notification) {
        updatePlaceholderVisibility()
        if !textView.hasMarkedText() {
            onTextChange?(textView.string)
        }
    }
}

final class PlainNoteTextView: NSTextView {
    override func paste(_ sender: Any?) {
        pasteAsPlainText(sender)
    }
}

private final class NonInteractiveTextField: NSTextField {
    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }
}
