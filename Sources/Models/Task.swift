import Foundation
import SwiftData

@Model
final class TodoTask {
    var title: String
    var isDone: Bool
    var createdAt: Date
    var updatedAt: Date
    var tags: [String]
    /// 진행 중인 작업 세션의 시작 시각. nil이면 작업 중이 아님.
    var startedAt: Date?
    /// 종료된 작업 세션들의 누적 시간(초). 진행 중인 세션은 포함하지 않는다.
    var accumulatedSeconds: Double = 0

    init(title: String, isDone: Bool = false, createdAt: Date = Date(), updatedAt: Date? = nil, tags: [String] = []) {
        self.title = title
        self.isDone = isDone
        self.createdAt = createdAt
        self.updatedAt = updatedAt ?? createdAt
        self.tags = tags
        self.startedAt = nil
        self.accumulatedSeconds = 0
    }

    // MARK: - Mutations
    // @Model 프로퍼티를 직접 변경하면 SwiftData가 자동으로 영속화한다.

    func toggleDone() {
        // 완료 처리 시 진행 중이던 타이머는 자동으로 종료해 시간을 누적한다.
        if !isDone { stopWork() }
        isDone.toggle()
        updatedAt = Date()
    }

    // MARK: - Work Timer

    var isRunning: Bool { startedAt != nil }

    func startWork() {
        guard startedAt == nil, !isDone else { return }
        startedAt = Date()
        updatedAt = Date()
    }

    func stopWork() {
        guard let start = startedAt else { return }
        accumulatedSeconds += max(0, Date().timeIntervalSince(start))
        startedAt = nil
        updatedAt = Date()
    }

    /// 진행 중인 세션과 누적 시간을 모두 버리고 타이머를 0으로 되돌린다.
    func resetWork() {
        guard startedAt != nil || accumulatedSeconds > 0 else { return }
        startedAt = nil
        accumulatedSeconds = 0
        updatedAt = Date()
    }

    /// 누적 시간 + 진행 중인 세션의 경과 시간(초)
    func elapsedSeconds(at now: Date = Date()) -> Double {
        accumulatedSeconds + (startedAt.map { max(0, now.timeIntervalSince($0)) } ?? 0)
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
