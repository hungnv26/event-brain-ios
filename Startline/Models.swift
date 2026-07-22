import Foundation

struct EventInfo: Codable, Identifiable, Hashable {
    let event: String
    let name: String
    let venue: String
    let docs: Int
    let days: [String]
    var id: String { event }
}

struct ScheduleEntry: Codable, Hashable {
    let time: String
    let entry: String
}

struct AmendmentDetail: Codable, Hashable {
    let doc: String
    let amends: String?
    let entries: [ScheduleEntry]
}

struct ScheduleResponse: Codable {
    let doc: String?
    let entries: [ScheduleEntry]?
    let warning: String?
    let amendments: [AmendmentDetail]?
    let error: String?
}

struct DiffResponse: Codable {
    let summary: String?
    let error: String?
}

struct AskResponse: Codable {
    let answer: String
    let engine: String?
}

struct DocFile: Codable, Identifiable, Hashable {
    let path: String
    let name: String
    let filename: String
    let ext: String
    let category: String
    let size: Int
    var id: String { path }

    var isImage: Bool { ["png", "jpg", "jpeg"].contains(ext.lowercased()) }

    var sizeText: String {
        let kb = Double(size) / 1024
        return kb >= 1024 ? String(format: "%.1f MB", kb / 1024)
                          : String(format: "%.0f KB", kb)
    }
}

struct DocsResponse: Codable {
    let event: String
    let count: Int
    let files: [DocFile]
}

struct FAQItem: Codable, Identifiable, Hashable {
    let q: String
    let a: String
    var id: String { q }
}

struct FAQResponse: Codable {
    let event: String
    let generated: Bool
    let items: [FAQItem]
}

enum Day: String, CaseIterable {
    case mon, tue, wed, thu, fri, sat, sun

    var label: String { rawValue.uppercased() }

    static var today: Day? {
        let weekday = Calendar.current.component(.weekday, from: Date())
        // Calendar weekday: 1 = Sunday ... 7 = Saturday
        let map: [Int: Day] = [1: .sun, 2: .mon, 3: .tue, 4: .wed,
                               5: .thu, 6: .fri, 7: .sat]
        return map[weekday]
    }
}
