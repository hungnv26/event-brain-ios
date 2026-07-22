import SwiftUI

/// Sportity-style document browser: every source PDF and image for the
/// selected event, grouped by its folder, tap to open.
struct DocsView: View {
    @State private var events: [EventInfo] = []
    @State private var selected = ""
    @State private var files: [DocFile] = []
    @State private var filter = ""
    @State private var loading = true
    @State private var error: String?

    /// Files grouped by category folder, folders sorted, "General" (root) first.
    private var groups: [(category: String, files: [DocFile])] {
        let shown = filter.isEmpty ? files : files.filter {
            $0.name.localizedCaseInsensitiveContains(filter)
                || $0.category.localizedCaseInsensitiveContains(filter)
        }
        let byCat = Dictionary(grouping: shown) { $0.category }
        return byCat.keys.sorted { ($0.isEmpty ? "" : $0) < ($1.isEmpty ? "" : $1) }
            .map { (($0.isEmpty ? "General" : $0), byCat[$0]!.sorted { $0.name < $1.name }) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if loading {
                    ProgressView("Loading documents…")
                } else if let error {
                    ContentUnavailableView("Can't load documents",
                        systemImage: "folder.badge.questionmark",
                        description: Text(error))
                } else {
                    List {
                        ForEach(groups, id: \.category) { group in
                            Section(header: folderHeader(group.category, group.files.count)) {
                                ForEach(group.files) { file in
                                    NavigationLink(value: file) { docRow(file) }
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .searchable(text: $filter, prompt: "Search documents")
                }
            }
            .navigationTitle("Documents")
            .navigationDestination(for: DocFile.self) { file in
                DocViewer(event: selected, file: file)
            }
            .toolbar {
                if events.count > 1 {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Picker("Event", selection: $selected) {
                                ForEach(events) { Text($0.name).tag($0.event) }
                            }
                        } label: { Image(systemName: "calendar") }
                    }
                }
            }
        }
        .task { await loadEvents() }
        .onChange(of: selected) { Task { await loadDocs() } }
    }

    private func folderHeader(_ category: String, _ count: Int) -> some View {
        HStack {
            Image(systemName: "folder.fill")
            Text(category.replacingOccurrences(of: "/", with: " › "))
            Spacer()
            Text("\(count)").foregroundStyle(.secondary)
        }
        .font(.footnote)
        .textCase(nil)
    }

    private func docRow(_ file: DocFile) -> some View {
        HStack(spacing: 12) {
            Image(systemName: file.isImage ? "photo" : "doc.richtext")
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(file.name).font(.body).lineLimit(2)
                Text("\(file.ext.uppercased()) · \(file.sizeText)")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    private func loadEvents() async {
        do {
            events = try await APIClient.events()
            if selected.isEmpty { selected = events.first?.event ?? "" }
            await loadDocs()
        } catch {
            self.error = error.localizedDescription
            loading = false
        }
    }

    private func loadDocs() async {
        guard !selected.isEmpty else { return }
        loading = true
        error = nil
        do {
            files = try await APIClient.docs(event: selected).files
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }
}
