import SwiftUI

/// Everything Mac Manager has changed on this Mac, newest first, with the way
/// to undo each one — and a Restore button for anything in quarantine.
struct ChangesCard: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject private var log = ActivityLog.shared

    let health: HealthScanner
    let onChanged: () -> Void

    @State private var expanded: Set<String> = []
    @State private var pendingRestore: RestoreRequest?
    @State private var showAll = false

    struct RestoreRequest: Identifiable {
        var id: String { return run }
        let run: String
        let files: [HealthScanner.QuarantinedFile]
    }

    private var quarantineRuns: [String] {
        return ((try? FileManager.default.contentsOfDirectory(atPath: HealthScanner.quarantineRoot)) ?? [])
            .filter { !$0.hasPrefix(".") }.sorted(by: >)
    }

    var body: some View {
        let p = Palette(scheme)
        let entries = Array(log.entries.reversed())
        let shown = showAll ? entries : Array(entries.prefix(8))

        return Card {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("What Mac Manager has changed")
                        .font(.system(size: 13, weight: .semibold)).foregroundColor(p.textPrimary)
                    Text(entries.isEmpty
                            ? "Nothing yet. Every change made from this app is recorded here with how to undo it."
                            : "\(entries.count) change\(entries.count == 1 ? "" : "s") recorded. Checks and scans are not listed — they only read.")
                        .font(.system(size: 11)).foregroundColor(p.textSecondary)
                }
                Spacer()
                if entries.count > 8 {
                    Button(showAll ? "Show fewer" : "Show all") { self.showAll.toggle() }
                }
            }

            if !quarantineRuns.isEmpty { quarantineSection(p: p) }

            if !shown.isEmpty {
                Divider()
                ForEach(shown) { entry in self.row(p: p, entry: entry) }
            }
        }
        .alert(item: $pendingRestore) { request in
            Alert(title: Text("Restore \(request.files.count) file\(request.files.count == 1 ? "" : "s")?"),
                  message: Text(request.files.prefix(6).map { $0.original }.joined(separator: "\n")
                                + (request.files.count > 6 ? "\n…and \(request.files.count - 6) more" : "")
                                + "\n\nEach file goes back to where it came from and is loaded again. macOS will ask for your password for files outside your home folder."),
                  primaryButton: .default(Text("Restore")) {
                      self.health.restore(run: request.run) { _ in self.onChanged() }
                  },
                  secondaryButton: .cancel())
        }
    }

    private func quarantineSection(p: Palette) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider()
            Text("IN QUARANTINE").font(.system(size: 9, weight: .semibold))
                .foregroundColor(p.textMuted).tracking(0.6)

            ForEach(quarantineRuns.prefix(8), id: \.self) { run in
                self.quarantineRow(p: p, run: run)
            }
        }
    }

    private func quarantineRow(p: Palette, run: String) -> some View {
        let files = HealthScanner.quarantinedFiles(run: run)
        let threat = HealthScanner.containsKnownThreat(files)

        return HStack(alignment: .top, spacing: 8) {
            Image(systemName: threat ? "exclamationmark.shield.fill" : "archivebox")
                .font(.system(size: 11)).foregroundColor(threat ? p.critical : p.textMuted)
            VStack(alignment: .leading, spacing: 1) {
                Text("\(files.count) file\(files.count == 1 ? "" : "s") · \(run)")
                    .font(.system(size: 11, weight: .medium)).foregroundColor(p.textPrimary)
                Text(files.prefix(3).map { ($0.original as NSString).lastPathComponent }.joined(separator: ", ")
                     + (files.count > 3 ? " …" : ""))
                    .font(.system(size: 10, design: .monospaced)).foregroundColor(p.textMuted)
                    .lineLimit(1).truncationMode(.middle)
                if threat {
                    Text("Known malware. It cannot be restored. Delete this folder in Finder once your passwords are changed.")
                        .font(.system(size: 10)).foregroundColor(p.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer()
            if !threat {
                RowButton(title: "Restore", icon: "arrow.uturn.backward") {
                    self.pendingRestore = RestoreRequest(run: run, files: files)
                }
            }
            Button(action: { Shell.run("/usr/bin/open", [HealthScanner.quarantineRoot + "/" + run]) }) {
                Image(systemName: "folder").font(.system(size: 10)).foregroundColor(p.textMuted)
            }
            .buttonStyle(PlainButtonStyle())
        }
    }

    private func row(p: Palette, entry: ActivityEntry) -> some View {
        let open = expanded.contains(entry.id)
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM yyyy, HH:mm"

        return VStack(alignment: .leading, spacing: 3) {
            Button(action: {
                if open { self.expanded.remove(entry.id) } else { self.expanded.insert(entry.id) }
            }) {
                HStack(spacing: 8) {
                    Image(systemName: open ? "chevron.down" : "chevron.right")
                        .font(.system(size: 8, weight: .semibold)).foregroundColor(p.textMuted).frame(width: 10)
                    Text(formatter.string(from: entry.time))
                        .font(.system(size: 10, design: .monospaced)).foregroundColor(p.textMuted)
                        .frame(width: 118, alignment: .leading)
                    Text(entry.action)
                        .font(.system(size: 11, weight: .medium)).foregroundColor(p.textPrimary)
                        .frame(width: 150, alignment: .leading)
                    Text(entry.summary)
                        .font(.system(size: 11)).foregroundColor(p.textSecondary)
                        .lineLimit(1).truncationMode(.tail)
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())

            if open {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(entry.items.prefix(15), id: \.self) { item in
                        Text(item).font(.system(size: 10, design: .monospaced))
                            .foregroundColor(p.textSecondary).lineLimit(1).truncationMode(.middle)
                    }
                    if entry.items.count > 15 {
                        Text("…and \(entry.items.count - 15) more")
                            .font(.system(size: 10)).foregroundColor(p.textMuted)
                    }
                    Text("To undo: \(entry.undo)")
                        .font(.system(size: 10, weight: .medium)).foregroundColor(p.series1)
                        .padding(.top, 2)
                }
                .padding(.leading, 18)
            }
        }
    }
}
