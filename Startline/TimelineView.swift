import SwiftUI

/// One event's day timeline: day chips, filter, NOW/NEXT highlighting,
/// amendment banner with the AI diff summary.
struct TimelineView: View {
    let event: EventInfo

    @State private var day: String = ""
    @State private var schedule: ScheduleResponse?
    @State private var filter = ""
    @State private var showAmendments = false
    @State private var diffSummary: String?
    @State private var loading = true

    private var isToday: Bool { Day.today?.rawValue == day }

    private var nowHM: String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: Date())
    }

    private var rows: [ScheduleEntry] {
        var all = schedule?.entries ?? []
        if showAmendments, let amds = schedule?.amendments {
            all += amds.flatMap(\.entries)
            all.sort { $0.time < $1.time }
        }
        guard !filter.isEmpty else { return all }
        return all.filter { $0.entry.localizedCaseInsensitiveContains(filter) }
    }

    private var nextIndex: Int? {
        guard isToday, filter.isEmpty else { return nil }
        return rows.firstIndex { $0.time >= nowHM }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Day", selection: $day) {
                ForEach(event.days, id: \.self) { d in
                    Text(Day(rawValue: d)?.label ?? d.uppercased()).tag(d)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.top, 6)

            if let warning = schedule?.warning {
                amendmentBanner(warning)
            }

            if loading {
                Spacer(); ProgressView(); Spacer()
            } else if let err = schedule?.error {
                Spacer()
                ContentUnavailableView("No schedule", systemImage: "calendar.badge.exclamationmark",
                                       description: Text(err))
                Spacer()
            } else {
                timelineList
            }
        }
        .navigationTitle(event.name)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $filter, prompt: "Filter timeline")
        .task(id: day) { await loadDay() }
        .onAppear {
            if day.isEmpty {
                day = event.days.contains(Day.today?.rawValue ?? "") ?
                    Day.today!.rawValue : (event.days.first ?? "sat")
            }
        }
    }

    private var timelineList: some View {
        ScrollViewReader { proxy in
            List {
                ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                    HStack(alignment: .top, spacing: 14) {
                        Text(row.time)
                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                            .foregroundStyle(i == nextIndex ? Color.primary : Color.accentColor)
                        Text(row.entry)
                            .font(.system(size: 15))
                    }
                    .id(i)
                    .padding(.vertical, 2)
                    .opacity(nextIndex.map { i < $0 ? 0.45 : 1 } ?? 1)
                    .listRowBackground(i == nextIndex ?
                        Color.accentColor.opacity(0.22) : Color.clear)
                }
            }
            .listStyle(.plain)
            .onChange(of: loading) {
                if let next = nextIndex { proxy.scrollTo(next, anchor: .center) }
            }
        }
    }

    private func amendmentBanner(_ warning: String) -> some View {
        Button {
            showAmendments.toggle()
            if showAmendments, diffSummary == nil { Task { await loadDiff() } }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Label("Amendment for this day — tap for what changed",
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.subheadline.bold())
                if showAmendments {
                    Text(diffSummary ?? "Summarising changes…")
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(.orange, lineWidth: 1))
            .foregroundStyle(.orange)
        }
        .buttonStyle(.plain)
        .padding(.horizontal)
        .padding(.top, 8)
    }

    private func loadDay() async {
        guard !day.isEmpty else { return }
        loading = true
        showAmendments = false
        diffSummary = nil
        schedule = try? await APIClient.schedule(day: day, event: event.event)
        loading = false
    }

    private func loadDiff() async {
        guard let amds = schedule?.amendments else { return }
        var parts: [String] = []
        for a in amds {
            let slug = a.doc.lowercased()
                .replacingOccurrences(of: "[^a-z0-9]+", with: "-",
                                      options: .regularExpression)
            if let d = try? await APIClient.diff(slug: slug, event: event.event),
               let s = d.summary {
                parts.append(s)
            }
        }
        diffSummary = parts.isEmpty ? "Diff unavailable." : parts.joined(separator: " ")
    }
}
