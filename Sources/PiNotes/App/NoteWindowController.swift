import AppKit

@MainActor
final class NoteWindowController: NSObject, NSWindowDelegate {
    let noteID: UUID
    let panel: NotePanel
    let contentView: NoteWindowView

    var onContentChange: ((UUID, String) -> Void)?
    var onPinToggle: ((UUID, Bool) -> Void)?
    var onOpacityChange: ((UUID, Double, Bool) -> Void)?
    var onFrameChange: ((UUID, CGRect, Bool) -> Void)?
    var onCreateNew: ((UUID) -> Void)?
    var onDeleteConfirmed: ((UUID) -> Void)?

    private var isConfirmingDelete = false

    init(note: NoteItem) {
        self.noteID = note.id
        self.panel = NotePanel(contentRect: note.frame.cgRect)
        self.contentView = NoteWindowView(note: note)
        super.init()

        panel.delegate = self
        panel.applyPinned(note.isPinned)
        panel.applyOpacity(note.opacity)
        panel.contentView = contentView
        panel.invalidateShadow()

        bindCallbacks()
    }

    private func bindCallbacks() {
        contentView.onContentChange = { [weak self] newText in
            guard let self else { return }
            self.onContentChange?(self.noteID, newText)
        }

        contentView.onTogglePin = { [weak self] in
            guard let self else { return }
            self.contentView.isPinned.toggle()
            self.panel.applyPinned(self.contentView.isPinned)
            self.onPinToggle?(self.noteID, self.contentView.isPinned)
        }

        contentView.onOpacityChange = { [weak self] newOpacity in
            guard let self else { return }
            self.panel.applyOpacity(newOpacity)
            self.onOpacityChange?(self.noteID, newOpacity, false)
        }

        contentView.onOpacityCommit = { [weak self] finalOpacity in
            guard let self else { return }
            self.panel.applyOpacity(finalOpacity)
            self.onOpacityChange?(self.noteID, finalOpacity, true)
        }

        contentView.onCreateNew = { [weak self] in
            guard let self else { return }
            self.onCreateNew?(self.noteID)
        }

        contentView.onRequestClose = { [weak self] in
            self?.requestClose()
        }
    }

    func show(makeKey: Bool = true) {
        if makeKey {
            panel.makeKeyAndOrderFront(nil)
            panel.makeFirstResponder(contentView.editorView.textView)
        } else {
            panel.orderFront(nil)
        }
    }

    func hide() {
        panel.orderOut(nil)
    }

    func requestClose() {
        if contentView.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            closeAndDelete()
            return
        }

        guard !isConfirmingDelete else { return }
        isConfirmingDelete = true

        let alert = NSAlert()
        alert.messageText = "删除这张便签？"
        alert.informativeText = "便签内容删除后无法恢复。"
        alert.alertStyle = .warning

        let cancelButton = alert.addButton(withTitle: "取消")
        cancelButton.keyEquivalent = "\u{1b}"

        let deleteButton = alert.addButton(withTitle: "删除")
        deleteButton.hasDestructiveAction = true

        alert.beginSheetModal(for: panel) { [weak self] response in
            guard let self else { return }
            self.isConfirmingDelete = false
            if response == .alertSecondButtonReturn {
                self.closeAndDelete()
            }
        }
    }

    private func closeAndDelete() {
        panel.delegate = nil
        panel.orderOut(nil)
        panel.close()
        onDeleteConfirmed?(noteID)
    }

    // MARK: - NSWindowDelegate

    func windowDidBecomeKey(_ notification: Notification) {
        contentView.isKeyWindow = true
    }

    func windowDidResignKey(_ notification: Notification) {
        contentView.isKeyWindow = false
    }

    func windowDidMove(_ notification: Notification) {
        onFrameChange?(noteID, panel.frame, false)
    }

    func windowDidResize(_ notification: Notification) {
        onFrameChange?(noteID, panel.frame, false)
    }

    func windowDidEndLiveResize(_ notification: Notification) {
        onFrameChange?(noteID, panel.frame, true)
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        requestClose()
        return false
    }
}
