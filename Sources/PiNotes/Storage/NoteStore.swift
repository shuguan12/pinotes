import Foundation

@MainActor
final class NoteStore {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private var pendingSaveTask: Task<Void, Never>?
    private let debounceNanoseconds: UInt64 = 400_000_000

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support", isDirectory: true)
            self.fileURL = appSupport
                .appendingPathComponent("PiNotes", isDirectory: true)
                .appendingPathComponent("notes.json")
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    func loadNotes() -> [NoteItem] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return []
        }
        do {
            let data = try Data(contentsOf: fileURL)
            let notes = try decoder.decode([NoteItem].self, from: data)
            return notes
        } catch {
            NSLog("PiNotes: failed to load notes from %@: %@", fileURL.path, error.localizedDescription)
            return []
        }
    }

    func scheduleSave(_ notes: [NoteItem]) {
        pendingSaveTask?.cancel()
        pendingSaveTask = Task { [weak self] in
            do {
                try await Task.sleep(nanoseconds: self?.debounceNanoseconds ?? 400_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            self?.writeToDisk(notes)
        }
    }

    func saveImmediately(_ notes: [NoteItem]) {
        pendingSaveTask?.cancel()
        pendingSaveTask = nil
        writeToDisk(notes)
    }

    private func writeToDisk(_ notes: [NoteItem]) {
        do {
            let directory = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let data = try encoder.encode(notes)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            NSLog("PiNotes: failed to save notes to %@: %@", fileURL.path, error.localizedDescription)
        }
    }
}
