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

        // "알림" 태그 리마인더: 권한 요청 후 저장된 태스크 기준으로 예약 알림 동기화
        ReminderScheduler.shared.setUp()
        let allTasks = (try? container.mainContext.fetch(FetchDescriptor<TodoTask>())) ?? []
        ReminderScheduler.shared.sync(tasks: allTasks)
    }

    var body: some Scene {
        MenuBarExtra {
            // MenuBarExtra(.window)의 팝오버 콘텐츠는 Scene 레벨 .modelContainer를
            // 상속받지 못한다. 컨테이너를 콘텐츠·라벨 뷰에 직접 주입해야 @Query가
            // 올바른 컨텍스트에 연결된다.
            MenuBarView()
                .modelContainer(container)
        } label: {
            MenuBarLabel()
                .modelContainer(container)
        }
        .menuBarExtraStyle(.window)
    }
}

/// 메뉴바 아이콘. 미완료 태스크 존재 여부와 작업 중 개수를 @Query로 구독해 자동 갱신한다.
private struct MenuBarLabel: View {
    @Query(filter: #Predicate<TodoTask> { !$0.isDone }) private var pending: [TodoTask]
    @Query(filter: #Predicate<TodoTask> { $0.startedAt != nil }) private var running: [TodoTask]

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: pending.isEmpty ? "checklist" : "checklist.checked")
            // 작업 중인 태스크가 있으면 개수를 작은 숫자로 표시
            if !running.isEmpty {
                Text("\(running.count)")
                    .font(.system(size: 9, weight: .bold))
                    .monospacedDigit()
            }
        }
    }
}
