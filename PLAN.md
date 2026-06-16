# TaskMaster 개발 계획

> macOS 메뉴바에 상주하는 초경량 To-Do 앱

---

## 1. 개요

- **프로젝트명**: TaskMaster
- **플랫폼**: macOS 26 Tahoe 이상
- **언어/프레임워크**: Swift 6, SwiftUI
- **타입**: 메뉴바 상주 앱 (Dock 미표시)
- **데이터**: 로컬 저장 (`@AppStorage` + JSON 인코딩)
- **번들 ID(안)**: `com.dokyun.taskmaster`

---

## 2. 기술 스택

| 영역 | 선택 | 이유 |
|---|---|---|
| UI | SwiftUI | macOS 13+ `MenuBarExtra` API로 메뉴바 앱 구현이 가장 간결 |
| 메뉴바 | `MenuBarExtra(style: .window)` | 팝오버 형태의 커스텀 UI 가능 |
| 저장소 | `@AppStorage` + `Codable` JSON | 외부 의존성 없이 영구 저장 |
| 빌드 | Xcode 16+ | Swift 6 + macOS 26 SDK |
| 배포 | 로컬 빌드 (서명/공증은 추후) | MVP는 개인 사용 우선 |

**의존성**: 없음 (순수 SwiftUI/Foundation)

---

## 3. 기능 명세 (MVP)

### 3.1 메뉴바 아이콘
- SF Symbol `checklist` 아이콘 표시
- 미완료 태스크 개수가 1개 이상이면 옆에 숫자 뱃지
- 클릭 시 팝오버 열림/닫힘 토글

### 3.2 팝오버 UI 구조

```
┌────────────────────────────────────┐
│ [+ 새 태스크 입력...           ↵ ] │  ← 입력 영역
├────────────────────────────────────┤
│ ☐  우유 사기                    ✕  │
│ ☐  PR 리뷰하기                  ✕  │  ← 리스트
│ ☑  ̶이̶메̶일̶ ̶답̶장̶                  ✕  │
├────────────────────────────────────┤
│ 완료 항목 숨기기      ◯━     2 / 3 │  ← 설정/카운터
│ [ 완료 항목 모두 지우기 ]          │
└────────────────────────────────────┘
```

### 3.3 동작 상세

**태스크 추가**
- 텍스트 입력 후 Enter → 리스트 최상단(또는 최하단)에 추가
- 빈 문자열/공백만 입력 시 무시
- 추가 후 입력 필드는 비우고 포커스 유지

**완료 처리**
- 좌측 체크박스 클릭 → 완료/미완료 토글
- 완료된 항목: 취소선 + 흐린 색상
- 토글 시 부드러운 애니메이션

**삭제**
- 행 hover 시 우측 ✕ 버튼 노출 (평소엔 숨김)
- 클릭 즉시 삭제 (확인 다이얼로그 없음 — MVP는 단순하게)

**완료 항목 숨기기 (토글)**
- 메뉴바 팝오버 하단 토글로 ON/OFF
- ON: 완료된 항목은 리스트에서 숨김 (데이터는 유지)
- OFF: 완료된 항목도 하단에 흐리게 표시
- 상태는 `@AppStorage("hideCompleted")` 로 영구 저장

**완료 항목 모두 지우기**
- 버튼 클릭 → 완료된 모든 태스크 영구 삭제
- "완료 항목 숨기기" 토글 상태와 무관하게 **항상 노출** (숨긴 상태에서도 정리 가능)
- 완료 항목이 0개면 비활성화

**카운터 표시**
- `미완료 / 전체` 형식 (예: `2 / 5`)

### 3.4 UX 디테일
- ESC → 팝오버 닫기
- ⌘N → 입력창 포커스 (팝오버가 열려 있을 때)
- 앱 재실행 시 모든 태스크/설정 복원
- Dock 아이콘 미표시 (`LSUIElement = YES`)

---

## 4. 아키텍처

### 4.1 파일 구조

```
taskmaster/
├── TaskMaster.xcodeproj
├── TaskMaster/
│   ├── TaskMasterApp.swift          # @main, MenuBarExtra 진입점
│   ├── Models/
│   │   └── Task.swift               # Task struct (id, title, isDone, createdAt)
│   ├── Stores/
│   │   └── TaskStore.swift          # ObservableObject, CRUD + 영구 저장
│   ├── Views/
│   │   ├── MenuBarView.swift        # 팝오버 루트 뷰
│   │   ├── TaskInputView.swift      # 상단 입력 영역
│   │   ├── TaskRowView.swift        # 개별 태스크 행
│   │   └── FooterView.swift         # 토글/카운터/지우기 버튼
│   ├── Assets.xcassets
│   └── Info.plist                   # LSUIElement = YES
└── PLAN.md
```

### 4.2 데이터 모델

```swift
struct Task: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var isDone: Bool
    let createdAt: Date
}
```

### 4.3 저장 전략

- `TaskStore` 가 `[Task]` 를 보유
- `didSet` 에서 JSON 인코딩 후 `UserDefaults` 에 저장
- 앱 시작 시 `UserDefaults` 에서 디코딩하여 복원
- 설정값(`hideCompleted`)은 `@AppStorage` 로 별도 관리

---

## 5. 개발 단계 (Phase)

### Phase 1: 프로젝트 셋업 (30분)
- [ ] Xcode 프로젝트 생성 (macOS App, SwiftUI)
- [ ] `Info.plist` 에 `LSUIElement = YES` 추가
- [ ] `MenuBarExtra` 기본 골격 작성 — 아이콘만 표시
- [ ] 빌드/실행 확인

### Phase 2: 데이터 모델 + Store (1시간)
- [ ] `Task` struct 정의
- [ ] `TaskStore` 작성 (add/toggle/delete/clearCompleted)
- [ ] UserDefaults 영구 저장 로직
- [ ] 단위 테스트(선택)

### Phase 3: UI 구현 (2~3시간)
- [ ] `MenuBarView` 레이아웃
- [ ] `TaskInputView` — Enter 입력 처리
- [ ] `TaskRowView` — 체크박스, 취소선, hover 시 삭제 버튼
- [ ] `FooterView` — 토글, 카운터, 지우기 버튼
- [ ] 미완료 개수 뱃지를 메뉴바 아이콘에 반영

### Phase 4: UX 다듬기 (1~2시간)
- [ ] 완료 항목 숨기기 토글 동작
- [ ] 애니메이션 (토글, 추가, 삭제)
- [ ] ESC / ⌘N 키보드 단축키
- [ ] 빈 상태 (태스크 0개) UI

### Phase 5: 검증 (30분)
- [ ] 앱 재실행 후 데이터 복원 확인
- [ ] 다양한 케이스 수동 테스트 (대량 태스크, 긴 제목, 특수문자 등)
- [ ] 다크모드/라이트모드 모두 확인

**예상 총 소요 시간: 5~7시간 (MVP 완성까지)**

---

## 6. 추후 확장 (out of scope)

이번 MVP에는 포함하지 않지만 나중에 고려할 수 있는 기능:

- 글로벌 단축키 (⌃⌥Space로 어디서든 열기)
- 우선순위 / 마감일
- 카테고리 / 태그
- iCloud 동기화
- 드래그로 순서 변경
- 앱 시작 시 자동 실행 (LaunchAtLogin)
- 코드 사이닝 + 공증 + DMG 배포

---

## 7. 다음 액션

PLAN 승인되면 → Phase 1 (Xcode 프로젝트 셋업)부터 착수합니다.

확인할 점:
- 번들 ID `com.dokyun.taskmaster` 로 진행해도 될지
- 새 태스크 추가 위치: **최상단** vs **최하단** (기본은 최상단으로 가려고 함)
- 메뉴바 아이콘에 미완료 개수 뱃지를 **숫자로** 보여줄지, **점(●)으로만** 표시할지
