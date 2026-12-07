import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = NoteStore()
    private var notes: [UUID: NoteItem] = [:]
    private var noteOrder: [UUID] = []
    private var controllers: [UUID: NoteWindowController] = [:]
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMainMenu()
        setupStatusItem()
        restoreOrCreateInitialNotes()
    }

    func applicationWillTerminate(_ notification: Notification) {
        syncAllWindowFrames()
        store.saveImmediately(orderedNotes())
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // MARK: - Main Menu (Required for Edit shortcuts under LSUIElement)

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        // App Menu
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(
            withTitle: "退出 PiNotes",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        // File Menu
        let fileMenuItem = NSMenuItem()
        let fileMenu = NSMenu(title: "文件")
        let newItem = NSMenuItem(
            title: "新建便签",
            action: #selector(handleNewNoteMenuAction),
            keyEquivalent: "n"
        )
        newItem.target = self
        fileMenu.addItem(newItem)

        let closeItem = NSMenuItem(
            title: "关闭便签",
            action: #selector(NSWindow.performClose(_:)),
            keyEquivalent: "w"
        )
        fileMenu.addItem(closeItem)
        fileMenuItem.submenu = fileMenu
        mainMenu.addItem(fileMenuItem)

        // Edit Menu
        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "编辑")
        editMenu.addItem(withTitle: "撤销", action: Selector(("undo:")), keyEquivalent: "z")
        let redoItem = NSMenuItem(title: "重做", action: Selector(("redo:")), keyEquivalent: "z")
        redoItem.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(redoItem)
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "剪切", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "拷贝", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "粘贴", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "全选", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        NSApp.mainMenu = mainMenu
    }

    // MARK: - Menu Bar Status Item

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            let image = NSImage(systemSymbolName: "note.text", accessibilityDescription: "PiNotes")
            image?.isTemplate = true
            button.image = image
            button.toolTip = "PiNotes（左键显示/隐藏，右键打开菜单）"
            button.target = self
            button.action = #selector(handleStatusItemClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        statusItem = item
    }

    @objc private func handleStatusItemClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            toggleAllNotesVisibility()
            return
        }

        let isRightClick = event.type == .rightMouseUp
            || (event.type == .leftMouseUp && event.modifierFlags.contains(.control))

        if isRightClick {
            showStatusMenu()
        } else {
            toggleAllNotesVisibility()
        }
    }

    private func showStatusMenu() {
        guard let statusItem, let button = statusItem.button else { return }

        let menu = NSMenu()
        let newNoteItem = NSMenuItem(title: "新建便签", action: #selector(handleNewNoteMenuAction), keyEquivalent: "n")
        newNoteItem.target = self
        menu.addItem(newNoteItem)

        let showAllItem = NSMenuItem(title: "显示全部", action: #selector(handleShowAllMenuAction), keyEquivalent: "")
        showAllItem.target = self
        menu.addItem(showAllItem)

        let hideAllItem = NSMenuItem(title: "隐藏全部", action: #selector(handleHideAllMenuAction), keyEquivalent: "")
        hideAllItem.target = self
        menu.addItem(hideAllItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "退出 PiNotes", action: #selector(handleQuitMenuAction), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
        button.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func handleNewNoteMenuAction() {
        createNewNote(relativeTo: activeNoteID())
    }

    @objc private func handleShowAllMenuAction() {
        showAllNotes()
    }

    @objc private func handleHideAllMenuAction() {
        hideAllNotes()
    }

    @objc private func handleQuitMenuAction() {
        NSApp.terminate(nil)
    }

    // MARK: - Note Lifecycle

    private func restoreOrCreateInitialNotes() {
        let savedNotes = store.loadNotes()
        if savedNotes.isEmpty {
            createNewNote(relativeTo: nil)
            return
        }

        for savedNote in savedNotes {
            var adjusted = savedNote
            adjusted.frame = NoteFrame(rect: ensureFrameVisible(savedNote.frame.cgRect))
            notes[adjusted.id] = adjusted
            noteOrder.append(adjusted.id)
            let controller = makeController(for: adjusted)
            controllers[adjusted.id] = controller
            controller.show(makeKey: false)
        }

        if let lastID = noteOrder.last, let lastController = controllers[lastID] {
            NSApp.activate(ignoringOtherApps: true)
            lastController.show(makeKey: true)
        }
    }

    private func createNewNote(relativeTo anchorID: UUID?) {
        let frame = nextNoteFrame(relativeTo: anchorID)
        let note = NoteItem(frame: NoteFrame(rect: frame))
        notes[note.id] = note
        noteOrder.append(note.id)

        let controller = makeController(for: note)
        controllers[note.id] = controller

        NSApp.activate(ignoringOtherApps: true)
        controller.show(makeKey: true)
        store.saveImmediately(orderedNotes())
    }

    private func makeController(for note: NoteItem) -> NoteWindowController {
        let controller = NoteWindowController(note: note)

        controller.onContentChange = { [weak self] id, content in
            guard let self, var item = self.notes[id] else { return }
            item.content = content
            item.updatedAt = Date()
            self.notes[id] = item
            self.store.scheduleSave(self.orderedNotes())
        }

        controller.onPinToggle = { [weak self] id, isPinned in
            guard let self, var item = self.notes[id] else { return }
            item.isPinned = isPinned
            item.updatedAt = Date()
            self.notes[id] = item
            self.store.saveImmediately(self.orderedNotes())
        }

        controller.onOpacityChange = { [weak self] id, opacity, commit in
            guard let self, var item = self.notes[id] else { return }
            item.opacity = opacity
            item.updatedAt = Date()
            self.notes[id] = item
            if commit {
                self.store.saveImmediately(self.orderedNotes())
            } else {
                self.store.scheduleSave(self.orderedNotes())
            }
        }

        controller.onFrameChange = { [weak self] id, frame, immediate in
            guard let self, var item = self.notes[id] else { return }
            item.frame = NoteFrame(rect: frame)
            item.updatedAt = Date()
            self.notes[id] = item
            if immediate {
                self.store.saveImmediately(self.orderedNotes())
            } else {
                self.store.scheduleSave(self.orderedNotes())
            }
        }

        controller.onCreateNew = { [weak self] anchorID in
            self?.createNewNote(relativeTo: anchorID)
        }

        controller.onDeleteConfirmed = { [weak self] id in
            guard let self else { return }
            self.controllers.removeValue(forKey: id)
            self.notes.removeValue(forKey: id)
            self.noteOrder.removeAll { $0 == id }
            self.store.saveImmediately(self.orderedNotes())
        }

        return controller
    }

    private func toggleAllNotesVisibility() {
        if controllers.isEmpty {
            createNewNote(relativeTo: nil)
            return
        }

        let hasVisibleWindow = controllers.values.contains { $0.panel.isVisible }
        if hasVisibleWindow {
            hideAllNotes()
        } else {
            showAllNotes()
        }
    }

    private func showAllNotes() {
        if controllers.isEmpty {
            createNewNote(relativeTo: nil)
            return
        }

        NSApp.activate(ignoringOtherApps: true)
        for id in noteOrder {
            controllers[id]?.show(makeKey: false)
        }
        if let lastID = noteOrder.last {
            controllers[lastID]?.show(makeKey: true)
        }
    }

    private func hideAllNotes() {
        for controller in controllers.values {
            controller.hide()
        }
    }

    // MARK: - Helpers

    private func activeNoteID() -> UUID? {
        if let keyPanel = NSApp.keyWindow as? NotePanel {
            return controllers.first(where: { $0.value.panel === keyPanel })?.key
        }
        return noteOrder.last
    }

    private func orderedNotes() -> [NoteItem] {
        noteOrder.compactMap { notes[$0] }
    }

    private func syncAllWindowFrames() {
        for (id, controller) in controllers {
            if var item = notes[id] {
                item.frame = NoteFrame(rect: controller.panel.frame)
                notes[id] = item
            }
        }
    }

    private func nextNoteFrame(relativeTo anchorID: UUID?) -> CGRect {
        let size = CGSize(
            width: DesignTokens.defaultWindowWidth,
            height: DesignTokens.defaultWindowHeight
        )
        let screenFrame = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame
            ?? CGRect(x: 0, y: 0, width: 1440, height: 900)

        if let anchorID, let anchorController = controllers[anchorID] {
            let anchorFrame = anchorController.panel.frame
            var nextOrigin = CGPoint(
                x: anchorFrame.origin.x + DesignTokens.cascadeOffsetX,
                y: anchorFrame.origin.y + DesignTokens.cascadeOffsetY
            )
            if nextOrigin.x + size.width > screenFrame.maxX - 16 {
                nextOrigin.x = screenFrame.minX + 60
            }
            if nextOrigin.y < screenFrame.minY + 16 {
                nextOrigin.y = screenFrame.maxY - size.height - 60
            }
            return CGRect(origin: nextOrigin, size: size)
        }

        let origin = CGPoint(
            x: screenFrame.midX - size.width / 2,
            y: screenFrame.midY - size.height / 2 + 40
        )
        return CGRect(origin: origin, size: size)
    }

    private func ensureFrameVisible(_ rect: CGRect) -> CGRect {
        let width = max(rect.width, DesignTokens.minWindowWidth)
        let height = max(rect.height, DesignTokens.minWindowHeight)
        let candidate = CGRect(x: rect.origin.x, y: rect.origin.y, width: width, height: height)

        let isVisibleOnAnyScreen = NSScreen.screens.contains { screen in
            screen.visibleFrame.intersects(candidate.insetBy(dx: 24, dy: 24))
        }
        if isVisibleOnAnyScreen {
            return candidate
        }

        let screenFrame = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame
            ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        return CGRect(
            x: screenFrame.midX - width / 2,
            y: screenFrame.midY - height / 2,
            width: width,
            height: height
        )
    }
}
