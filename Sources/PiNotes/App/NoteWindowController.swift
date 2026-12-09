import AppKit
import SwiftUI

@MainActor
final class NoteWindowController: NSObject, NSWindowDelegate {
    let noteID: UUID
    let panel: NotePanel
    let model: NoteWindowModel

    var onContentChange: ((UUID, String) -> Void)?
    var onPinToggle: ((UUID, Bool) -> Void)?
    var onOpacityChange: ((UUID, Double, Bool) -> Void)?
    var onFrameChange: ((UUID, CGRect, Bool) -> Void)?
    var onCreateNew: ((UUID) -> Void)?
    var onDeleteConfirmed: ((UUID) -> Void)?

    private var isConfirmingDelete = false

    init(note: NoteItem) {
        self.noteID = note.id
        self.model = NoteWindowModel(note: note)
        self.panel = NotePanel(contentRect: note.frame.cgRect)
        super.init()

        panel.delegate = self
        panel.applyPinned(note.isPinned)
        panel.applyOpacity(note.opacity)

        let rootView = NoteWindowView(model: model)
        let hostingView = NSHostingView(rootView: rootView)
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor
        hostingView.layer?.cornerRadius = DesignTokens.cornerRadius
        hostingView.layer?.masksToBounds = true
        panel.contentView = hostingView
        panel.invalidateShadow()

        bindModelCallbacks()
    }

    private func bindModelCallbacks() {
        model.onContentChange = { [weak self] newText in
            guard let self else { return }
            self.onContentChange?(self.noteID, newText)
        }

        model.onTogglePin = { [weak self] in
            guard let self else { return }
            self.model.isPinned.toggle()
            self.panel.applyPinned(self.model.isPinned)
            self.onPinToggle?(self.noteID, self.model.isPinned)
        }

        model.onOpacityChange = { [weak self] newOpacity in
            guard let self else { return }
            self.panel.applyOpacity(newOpacity)
            self.onOpacityChange?(self.noteID, newOpacity, false)
        }

        model.onOpacityCommit = { [weak self] finalOpacity in
            guard let self else { return }
            self.panel.applyOpacity(finalOpacity)
            self.onOpacityChange?(self.noteID, finalOpacity, true)
        }

        model.onCreateNew = { [weak self] in
            guard let self else { return }
            self.onCreateNew?(self.noteID)
        }

        model.onRequestClose = { [weak self] in
            self?.requestClose()
        }
    }

    func show(makeKey: Bool = true) {
        if makeKey {
            panel.makeKeyAndOrderFront(nil)
            DispatchQueue.main.async { [weak self] in
                guard let self, let contentView = self.panel.contentView,
                      let textView = Self.findTextView(in: contentView) else { return }
                self.panel.makeFirstResponder(textView)
            }
        } else {
            panel.orderFront(nil)
        }
    }

    private static func findTextView(in view: NSView) -> NSTextView? {
        if let textView = view as? NSTextView {
            return textView
        }
        for subview in view.subviews {
            if let found = findTextView(in: subview) {
                return found
            }
        }
        return nil
    }

    func hide() {
        panel.orderOut(nil)
    }

    func requestClose() {
        if model.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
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
        model.isKeyWindow = true
    }

    func windowDidResignKey(_ notification: Notification) {
        model.isKeyWindow = false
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
