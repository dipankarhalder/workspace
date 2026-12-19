import AppKit
import Foundation
import SwiftData

enum RichTextDataCodec {
    static func decode(data: Data?, fallbackPlainText: String?) -> NSAttributedString {
        if let data,
           let decoded = try? NSAttributedString(
               data: data,
               options: [.documentType: NSAttributedString.DocumentType.rtfd],
               documentAttributes: nil
           ) {
            return decoded
        }
        if let data,
           let decoded = try? NSAttributedString(
               data: data,
               options: [.documentType: NSAttributedString.DocumentType.rtf],
               documentAttributes: nil
           ) {
            return decoded
        }
        return NSAttributedString(
            string: fallbackPlainText ?? "",
            attributes: [
                .font: NSFont(name: "Arial", size: 13) ?? NSFont.systemFont(ofSize: 13),
                .foregroundColor: NSColor.labelColor
            ]
        )
    }

    static func encode(_ attributedString: NSAttributedString) -> (plainText: String, data: Data?) {
        let fullRange = NSRange(location: 0, length: attributedString.length)
        let data = try? attributedString.data(
            from: fullRange,
            documentAttributes: [.documentType: NSAttributedString.DocumentType.rtfd]
        )
        return (attributedString.string, data)
    }
}

@Model
final class TodoItem {
    var title: String
    var notes: String?
    var richNotesData: Data?
    var isDone: Bool
    var createdAt: Date
    var dueDate: Date?

    var statusRaw: String?
    var priorityRaw: Int?
    var isFlagged: Bool?
    var project: Project?

    var dragIdentifier: String {
        String(UInt(bitPattern: ObjectIdentifier(self)))
    }

    var statusName: String {
        get {
            if let statusRaw, !statusRaw.isEmpty {
                return statusRaw
            }
            return isDone ? "DONE" : "TO DO"
        }
        set {
            statusRaw = newValue
            isDone = (newValue.uppercased() == "DONE")
        }
    }

    var priority: TaskPriority {
        get { TaskPriority(rawValue: priorityRaw ?? TaskPriority.medium.rawValue) ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }

    var flagged: Bool {
        get { isFlagged ?? false }
        set { isFlagged = newValue }
    }

    var taskNotes: String {
        get { notes ?? "" }
        set { notes = newValue }
    }

    var attributedNotes: NSAttributedString {
        get {
            RichTextDataCodec.decode(data: richNotesData, fallbackPlainText: notes)
        }
        set {
            let encoded = RichTextDataCodec.encode(newValue)
            notes = encoded.plainText
            richNotesData = encoded.data
        }
    }

    init(
        title: String,
        notes: String = "",
        richNotesData: Data? = nil,
        statusName: String = "TO DO",
        priority: TaskPriority = .medium,
        isFlagged: Bool = false,
        dueDate: Date? = nil,
        project: Project? = nil,
        createdAt: Date = .now
    ) {
        self.title = title
        self.notes = notes
        self.richNotesData = richNotesData
        self.statusRaw = statusName
        self.isDone = (statusName.uppercased() == "DONE")
        self.priorityRaw = priority.rawValue
        self.isFlagged = isFlagged
        self.dueDate = dueDate
        self.project = project
        self.createdAt = createdAt
    }
}
