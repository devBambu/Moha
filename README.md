# 모하 (Moha)

> 오늘 뭐 하지? → **모하**

**모하**는 혼자 일하는 사람을 위한 iOS 업무 관리 앱입니다.

프리랜서, 1인 개발자·디자이너, 1인 창업자처럼 계획과 실행을 스스로 책임지는 사람이
팀이나 관리자 없이도 꾸준한 작업 습관을 유지할 수 있도록 돕습니다.

할 일을 체크하고 끝나는 체크리스트가 아니라, 하루의 작업을 하나의 사이클로 연결합니다.

```
계획 → 실행 → 기록 → 개선 → 다시 계획
```

- **계획**: 프로젝트, 할 일, 시간대, 시작 예정 시간으로 하루 계획을 세웁니다.
- **기록**: 완료 / 부분 완료 / 미완료(O / △ / X)와 실제 작업 시간, 미완료 사유를 가볍게 남깁니다.
- **개선**: 쌓인 기록을 요일·시간대별로 분석해 다음 계획에 반영할 수 있도록 리포트로 보여줍니다.

## 현재 구현된 기능

### 탭 구조
- 계획 / 리포트 / 설정 3개 탭과 탭별 독립 내비게이션 스택

### 계획 탭
- 오늘을 기준으로 앞뒤 1주씩, 3주 날짜 범위 표시 및 날짜 선택
- 캘린더 팝오버로 원하는 날짜 이동, 오늘로 돌아가기
- 앱 복귀·자정·시간대 변경 시 '오늘' 자동 갱신

### 계획 추가 시트 (입력 UI)
- 할 일 입력
- 프로젝트 선택
- 시간대(오전 / 오후 / 저녁 / 미지정) 선택과 시작 예정 시간 설정
- 우선도(낮음 / 보통 / 높음) 선택
- 메모 입력 (최대 200자, 초과 시 알림)

### 데이터
- SwiftData 기반 `Plan` 모델 정의

### 접근성
- 날짜 칸, 헤더, 진행 상황에 VoiceOver 라벨과 선택 상태 제공
- 동작 줄이기(Reduce Motion) 설정 대응

## MVP 로드맵

목표: **2026년 12월 App Store 제출** (iPhone)

- [ ] 계획 저장·조회·수정·삭제
- [ ] 프로젝트 생성·이름 변경·보관·삭제
- [ ] 실행 결과 기록 (완료 / 부분 완료 / 미완료)
- [ ] 실제 작업 시간 기록 (타이머 또는 직접 입력)
- [ ] 미완료 사유 기록 (선택지 또는 직접 입력)
- [ ] 하루 회고
- [ ] 리포트 탭 (정량 분석)
- [ ] iCloud 동기화 (사용자 설정)
- [ ] 위젯

MVP 이후에는 **음성 입력 → 실행 지원 알림 → AI 코칭** 순서로 확장할 예정입니다.

## 기술 스택

| Category | Technology |
| --- | --- |
| Language | Swift |
| UI | SwiftUI |
| Architecture | MVI (State · Action · Store) |
| State Management | Observation (`@Observable`) |
| Concurrency | Swift Concurrency (async/await, AsyncSequence) |
| Persistence | SwiftData |
| Sync (예정) | iCloud (CloudKit) |
| Widget (예정) | WidgetKit |
| Minimum Target | iOS 17.0 |

외부 라이브러리 없이 Apple 기본 프레임워크만 사용합니다.

## 아키텍처

### MVI

```
View ──send(Action)──▶ Store ──update──▶ State ──render──▶ View
```

- **State**: 화면을 그리는 데 필요한 최소한의 값
- **Action**: 사용자 입력과 시스템 이벤트를 "무슨 일이 일어났는지"로 표현
- **Store**: `@MainActor @Observable` 객체로, Action을 받아 State를 변경하고 부수 효과를 조율

View는 Store에 Action만 보내고, 비즈니스 로직은 Store에 둡니다.
기능마다 Store를 따로 두어 책임 범위를 나눕니다. (예: `PlanStore`, `PlanFormStore`)

### 폴더 구조

```
Moha/Sources
├── Features       # 기능 단위 화면 (State / Action / Store / View)
│   ├── Plan
│   └── PlanForm
├── Navigation     # 탭별 Router와 Route, NavigationStack
├── Shared         # 여러 기능이 함께 쓰는 도메인 타입과 스타일
│   ├── Date
│   ├── Plan
│   └── Styles
└── DesignSystem   # 앱 도메인에 의존하지 않는 재사용 UI 컴포넌트
```

`DesignSystem`은 Moha의 도메인 타입을 참조하지 않도록 유지해, 이후 별도 Swift Package로 분리할 수 있게 합니다.

## 설계 포인트

### 시간대에 흔들리지 않는 날짜 — `CalendarDay`
계획은 "특정 시각"이 아니라 "특정 날짜"에 속합니다.
`Date`로 저장하면 시간대가 바뀔 때 날짜가 하루씩 밀릴 수 있어서, 연·월·일만 가진 `CalendarDay` 타입으로 날짜를 표현합니다.
시간대가 바뀌어도 사용자가 선택한 날짜는 그대로 두고, '오늘'만 새 시간대 기준으로 다시 계산합니다.

### 날짜 변경을 AsyncSequence로 감지
자정이 지나면 `NSCalendarDayChanged` 알림을 `NotificationCenter.notifications(named:)`로 받아 처리합니다.
`.task`와 함께 써서 View가 사라지면 구독도 자동으로 취소됩니다.

### iCloud 동기화를 고려한 모델
`Plan` 모델은 CloudKit 동기화 조건에 맞춰 모든 속성에 기본값을 두거나 옵셔널로 선언합니다.
enum 값은 raw value 문자열로 저장해 저장 형식과 `#Predicate` 호환성을 안정적으로 유지합니다.

## Status

🚧 MVP 개발 중입니다.
