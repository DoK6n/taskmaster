import SwiftUI
import SwiftData

@main
struct TaskMasterApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(for: TodoTask.self)
        } catch {
            fatalError("ModelContainer 생성 실패: \(error)")
        }
        // 구버전 UserDefaults 데이터 1회성 이관
        LegacyMigrator.migrateIfNeeded(into: container.mainContext)
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView()
        } label: {
            MenuBarLabel()
        }
        .menuBarExtraStyle(.window)
        .modelContainer(container)
    }
}

/// 메뉴바 아이콘. 미완료 태스크 존재 여부를 @Query로 구독해 자동 갱신한다.
private struct MenuBarLabel: View {
    @Query(filter: #Predicate<TodoTask> { !$0.isDone }) private var pending: [TodoTask]

    var body: some View {
        Image(systemName: pending.isEmpty ? "checklist" : "checklist.checked")
    }
}
