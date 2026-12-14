import Foundation

/// One change the app made to this Mac.
struct ActivityEntry: Codable, Identifiable {
    let id: String
    let time: Date
    /// Short verb phrase: "Quarantined", "Disabled", "Moved to Trash".
    let action: String
    let summary: String
    /// The exact files, labels or processes affected.
    let items: [String]
    /// How to reverse it.
    let undo: String
}

/// A permanent record of everything the app has changed.
///
/// When something on the Mac misbehaves after using a tool like this, the first
/// question is "what did it actually do?". Without a record the honest answer
/// is a reconstruction from leftover files. With one it is a list.
final class ActivityLog: ObservableObject {

    static let shared = ActivityLog()
    static let fileName = "activity-log.json"

    @Published private(set) var entries: [ActivityEntry] = []

    private init() {
        entries = StateStore.load([ActivityEntry].self, from: ActivityLog.fileName).value ?? []
        if entries.isEmpty { backfillFromQuarantine() }
    }

    /// Safe to call from any thread.
    func record(action: String, summary: String, items: [String], undo: String) {
        let entry = ActivityEntry(id: UUID().uuidString, time: Date(), action: action,
                                  summary: summary, items: Array(items.prefix(200)), undo: undo)
        let apply = {
            self.entries.append(entry)
            if self.entries.count > 500 { self.entries.removeFirst(self.entries.count - 500) }
            StateStore.save(self.entries, as: ActivityLog.fileName)
        }
        if Thread.isMainThread { apply() } else { DispatchQueue.main.async(execute: apply) }
    }

    /// Quarantine runs made before the log existed are reconstructed from the
    /// folders themselves, which carry each file's original path in its name.
    private func backfillFromQuarantine() {
        let root = StateStore.directory.path + "/Quarantine"
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HHmmss"

        var rebuilt: [ActivityEntry] = []
        for run in ((try? FileManager.default.contentsOfDirectory(atPath: root)) ?? []).sorted() where !run.hasPrefix(".") {
            let files = ((try? FileManager.default.contentsOfDirectory(atPath: root + "/" + run)) ?? []).sorted()
            if files.isEmpty { continue }
            rebuilt.append(ActivityEntry(
                id: "backfill-" + run,
                time: formatter.date(from: run) ?? Date(),
                action: "Quarantined",
                summary: "\(files.count) startup file\(files.count == 1 ? "" : "s") moved to quarantine (recorded afterwards from the folder).",
                items: files.map { "/" + $0.replacingOccurrences(of: "__", with: "/") },
                undo: "Restore from the Changes card in Health."))
        }
        if !rebuilt.isEmpty {
            entries = rebuilt
            StateStore.save(entries, as: ActivityLog.fileName)
        }
    }
}
