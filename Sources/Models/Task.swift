import Foundation
import SwiftData

@Model
final class TodoTask {
    var title: String
    var isDone: Bool
    var createdAt: Date
    var updatedAt: Date
    var tags: [String]

    init(title: String, isDone: Bool = false, createdAt: Date = Date(), updatedAt: Date? = nil, tags: [String] = []) {
        self.title = title
        self.isDone = isDone
        self.createdAt = createdAt
        self.updatedAt = updatedAt ?? createdAt
        self.tags = tags
    }

    // MARK: - Mutations
    // @Model 프로퍼티를 직접 변경하면 SwiftData가 자동으로 영속화한다.

    func toggleDone() {
        isDone.toggle()
        updatedAt = Date()
    }

    func rename(to newTitle: String) {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != title else { return }
        title = trimmed
        updatedAt = Date()
    }

    func addTag(_ tag: String) {
        let trimmed = tag.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard !trimmed.isEmpty, !tags.contains(trimmed) else { return }
        tags.append(trimmed)
        updatedAt = Date()
    }

    func removeTag(_ tag: String) {
        guard tags.contains(tag) else { return }
        tags.removeAll { $0 == tag }
        updatedAt = Date()
    }
}
