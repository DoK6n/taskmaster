import Foundation
import SwiftData

/// 구버전(UserDefaults + JSON) 저장 데이터를 SwiftData 저장소로 1회성 이관한다.
/// 앱 최초 실행 시 한 번만 동작하며, 이관 여부는 별도 플래그로 기록한다.
enum LegacyMigrator {
    private static let legacyKey = "taskmaster.tasks.v1"
    private static let migratedFlag = "taskmaster.migratedToSwiftData"

    /// 구 저장 포맷 디코딩 전용 구조체. updatedAt/tags는 과거 데이터 호환을 위해 옵셔널.
    private struct LegacyTask: Codable {
        let id: UUID
        var title: String
        var isDone: Bool
        let createdAt: Date
        var updatedAt: Date?
        var tags: [String]?
    }

    static func migrateIfNeeded(into context: ModelContext) {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: migratedFlag) else { return }
        defer { defaults.set(true, forKey: migratedFlag) }

        guard let data = defaults.data(forKey: legacyKey),
              let legacy = try? JSONDecoder().decode([LegacyTask].self, from: data),
              !legacy.isEmpty else { return }

        for item in legacy {
            context.insert(
                TodoTask(
                    title: item.title,
                    isDone: item.isDone,
                    createdAt: item.createdAt,
                    updatedAt: item.updatedAt ?? item.createdAt,
                    tags: item.tags ?? []
                )
            )
        }
        try? context.save()
        // 원본(taskmaster.tasks.v1)은 롤백 대비를 위해 삭제하지 않고 남겨둔다.
    }
}
