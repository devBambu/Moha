//
//  PlanView.swift
//  Moha
//
//  Created by 변예린 on 8/21/26.
//

import SwiftUI

struct PlanView: View {
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    @State private var isCalendarPresented: Bool = false
    @State private var store: PlanStore
    @State private var scrolledDate: CalendarDay? // 날짜 스트립 스크롤의 가운데 날짜
    
    init(dataActor: PlanDataActor) {
        _store = State(initialValue: PlanStore(dataActor: dataActor))
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            overviewCard
                .padding(.top, 16)
            addPlanButton
                .padding(.top, 8)
            planList
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background {
            Color(.background)
                .ignoresSafeArea()
        }
        .sheet(isPresented: addPlanSheetIsPresented) {
            addPlanSheet
                .disabled(store.state.isSavingPlan)
                .interactiveDismissDisabled(store.state.isSavingPlan)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active {
                store.send(.appBecameActive(now: .now, calendar: calendar))
            }
        }
        .task {
            store.send(.viewAppeared)
            for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                // 날짜가 바뀌면 시스템이 알림 게시 -> NotificationCenter가 알림 전달
                // View의 task는 메인 액터에서 돔. 화면이 사라지면 알아서 취소됨.
                if scenePhase == .active {
                    store.send(.dayChanged(now: .now, calendar: calendar))
                }
            }
        }
    }
}

private extension PlanView {
    var planList: some View {
        List {
            if store.state.isPlansLoading && store.state.selectedDatePlans.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else if store.state.selectedDatePlans.isEmpty {
                Group {
                    if store.state.isPlansLoadFailed {
                        Text("PlanView.plansLoadFailed")
                    } else {
                        Text("PlanView.emptyPlans")
                    }
                }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            if !store.state.selectedDatePlans.isEmpty {
                ForEach(store.planSections) { section in
                    Text(section.timePeriod.title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .listRowInsets(EdgeInsets(
                            top: section.id == store.planSections.first?.id ? 0 : 12,
                            leading: 16, bottom: 6, trailing: 16
                        ))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)

                    ForEach(section.plans) { plan in
                        PlanTaskCard(
                            title: plan.title,
                            startTimeText: plan.startTime.map {
                                DateTextFormatter.time24Hour(for: $0.date(in: calendar), locale: locale, calendar: calendar)
                            },
                            memo: plan.memo,
                            isHighPriority: plan.priority == .high
                        )
                        .listRowInsets(EdgeInsets(top: 2, leading: 16, bottom: 2, trailing: 16))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                }

                if store.state.isPlansLoadFailed {
                    Button("PlanView.retryMorePlans") {
                        store.send(.loadMorePlans)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                } else if store.canLoadMorePlans {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .task(id: store.state.selectedDatePlans.count) {
                            store.send(.loadMorePlans)
                        }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
    }

    var header: some View {
        VStack(spacing: 0) {
            yearMonthButton
            selectedDateTitleRow
        }
        .padding(.horizontal, 16)
    }

    var yearMonthButton: some View {
        HStack {
            Button {
                isCalendarPresented = true
            } label: {
                HStack(spacing: 4) {
                    Text(DateTextFormatter.yearMonth(for: store.state.selectedDate, locale: locale, calendar: calendar))
                        .font(.footnote)
                        .fontWeight(.medium)

                    Image(systemName: "chevron.down")
                        .font(.footnote)
                }
                .foregroundStyle(.primary)
                .padding(.trailing, 8)
                .contentShape(Rectangle())
                .background {
                    // 레이아웃 높이는 레이블 그대로 두고 터치 영역만 44pt로 확장해, 아래 날짜 제목과 간격 없이 겹치게 함
                    Color.clear
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
            }
            .buttonStyle(.plain)
            .popover(isPresented: $isCalendarPresented) {
                PlanCalendarPopover(
                    selectedDate: store.state.selectedDate,
                    onSelect: { date in
                        store.send(.selectDate(date))
                        isCalendarPresented = false
                    },
                    onSelectToday: {
                        store.send(.selectToday)
                        isCalendarPresented = false
                    }
                )
                .presentationCompactAdaptation(.popover)
            }

            Spacer()
        }
    }

    var selectedDateTitleRow: some View {
        HStack {
            Text(DateTextFormatter.selectedDate(for: store.state.selectedDate, locale: locale, calendar: calendar))
                .font(.title2)
                .fontWeight(.bold)
                .allowsHitTesting(false)
                .accessibilityLabel(DateTextFormatter.accessibilityLabel(for: store.state.selectedDate, locale: locale, calendar: calendar))

            Spacer()

            todayButton
            displaySettingsButton
        }
    }

    @ViewBuilder
    var todayButton: some View {
        if !store.isSelectedDateToday {
            Button {
                store.send(.selectToday)
            } label: {
                Text("PlanView.today")
                    .frame(minWidth: 44)
                    .contentShape(Rectangle())
                // 줄 높이를 늘리지 않도록 44pt 터치 영역은 레이아웃 밖으로 확장
                    .background {
                        Color.clear
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
            }
            .font(.subheadline)
            .fontWeight(.semibold)
            .foregroundStyle(.blue)
        }
    }

    var displaySettingsButton: some View {
        Button {
            //TODO: 계획 표시 설정 동작
            print("plan setting")
        } label: {
            Image(systemName: "gearshape")
            // 줄 높이를 늘리지 않도록 44pt 터치 영역은 레이아웃 밖으로 확장
                .background {
                    Color.clear
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
        }
        .foregroundStyle(.primary)
    }

    var dateStrip: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(store.visibleDates, id: \.self) { date in
                    dateCell(for: date)
                }
            }
            .scrollTargetLayout() // LazyHStack의 각 날짜 칸을 스크롤 정렬 대상으로 등록 - scrollTargetLayout()은 해당 레이아웃의 직접 자식 뷰들을 스크롤 대상으로 취급
        }
        .scrollIndicators(.hidden)
        .scrollPosition(id: $scrolledDate, anchor: .center)
        .scrollTargetBehavior(.viewAligned) // 손을 떼어 스크롤이 멈출 때, scrollTargetLayout에서 등록한 날짜 칸 경계에 맞춰 멈춤. 기본 정렬은 앞쪽 가장자리를 기준으로 함.
        .frame(height: 66)
        .padding(.horizontal, 16)
        .onAppear {
            scrolledDate = store.state.selectedDate
        }
        .onChange(of: store.state.selectedDate) { _, selectedDate in
            if reduceMotion {
                scrolledDate = selectedDate
            } else {
                withAnimation {
                    scrolledDate = selectedDate
                }
            }
        }
    }

    var overviewCard: some View {
        VStack(spacing: 16) {
            dateStrip
            progressSummary
                .padding(.horizontal, 16)
        }
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity)
        .background(Color(.cardBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, 16)
    }

    var progressSummary: some View {
        let isLoading = store.state.isPlansLoading && store.state.selectedDatePlans.isEmpty
        let loadFailed = store.state.isPlansLoadFailed && store.state.selectedDatePlans.isEmpty
        let countText = isLoading || loadFailed
            ? Text(verbatim: "- / -")
            : Text("\(store.completedPlanCount) / \(store.totalPlanCount)")
        let accessibilityValue = loadFailed
            ? Text("PlanView.progressLoadFailed")
            : Text("PlanView.progressAccessibilityValue \(store.totalPlanCount) \(store.completedPlanCount)")

        return VStack(spacing: 8) {
            HStack {
                Text(progressTitle)
                    .font(.callout)
                    .fontWeight(.medium)
                Spacer()
                countText
                    .foregroundStyle(.blue)
                    .font(.callout)
                    .fontWeight(.medium)
            }

            if !isLoading && !loadFailed {
                ProgressView(
                    value: Double(store.completedPlanCount),
                    total: Double(max(store.totalPlanCount, 1))
                )
                .tint(.blue)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(progressTitle))
        .accessibilityValue(accessibilityValue)
    }

    var progressTitle: LocalizedStringKey {
        store.isSelectedDateToday ? "PlanView.todayPlans" : "PlanView.dayPlans"
    }

    var addPlanButton: some View {
        HStack {
            Spacer()
            Button {
                store.send(.addPlanButtonTapped)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                    Text("PlanView.addPlan")
                }
                .font(.body)
                .fontWeight(.semibold)
                .foregroundStyle(.blue)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
    }

    var addPlanSheetIsPresented: Binding<Bool> {
        Binding(
            get: { store.state.addPlanTargetDate != nil },
            set: { isPresented in
                if !isPresented {
                    store.send(.addPlanSheetDismissed)
                }
            }
        )
    }

    @ViewBuilder
    var addPlanSheet: some View {
        if let targetDate = store.state.addPlanTargetDate {
            PlanFormSheet(
                isSaveFailed: Binding(
                    get: { store.state.isSaveFailed },
                    set: { isPresented in
                        if !isPresented {
                            store.send(.saveFailureAlertDismissed)
                        }
                    }
                ),
                targetDate: targetDate,
                onSubmit: { store.send(.addPlan($0)) }
            )
        }
    }

    func dateCell(for date: CalendarDay) -> some View {
        let isSelected = store.isSelected(date)
        let isToday = store.isToday(date)

        return Button {
            store.send(.selectDate(date))
        } label: {
            VStack(spacing: 4) {
                Text(DateTextFormatter.weekday(for: date, locale: locale, calendar: calendar))
                    .font(.caption2)
                    .fontWeight(.regular)
                    .foregroundStyle(isSelected ? .white : .secondary)

                Text(verbatim: String(date.day))
                    .font(.footnote)
                    .fontWeight(.medium)
                    .foregroundStyle(isSelected ? .white : .primary)
                    .frame(height: 18)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 66)
            .contentShape(Rectangle()) // 터치 영역 설정 - background의 padding 2포인트까지 터치 영역으로 포함
        }
        .buttonStyle(.plain)
        .accessibilityLabel(DateTextFormatter.accessibilityLabel(for: date, locale: locale, calendar: calendar))
        .accessibilityValue(isToday ? Text("PlanView.today") : Text(verbatim: "")) // 접근성 VoiceOver
        .accessibilityAddTraits(isSelected ? .isSelected : []) // 접근성 VoiceOver
        .containerRelativeFrame(.horizontal, count: 7, span: 1, spacing: 0) // 날짜 한 칸의 너비를 스크롤뷰의 1/7로 설정
        .background {
            if isSelected {
                RoundedRectangle(cornerRadius: 12)
                    .fill(.blue)
                    .padding(.horizontal, 2)
            } else if isToday {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(.blue, lineWidth: 1)
                    .padding(.horizontal, 2)
            }
        }
    }
}

//MARK: - PlanView Preview
#Preview {
    MohaPreview { dataActor in
        PlanView(dataActor: dataActor)
    }
}

#Preview("계획 목록") {
    let today = CalendarDay(.now, calendar: .current)
    let plans = [
        Plan(planDate: today, title: "모닝 저널링", timePeriod: .morning,
             startTime: PlanTime(hour: 9, minute: 0), priority: .high, memo: "오늘의 목표 정리"),
        Plan(planDate: today, title: "인터뷰 자료 정리", timePeriod: .afternoon,
             startTime: PlanTime(hour: 14, minute: 30)),
        Plan(planDate: today, title: "자료 읽기", timePeriod: .evening)
    ]
    MohaPreview(plans: plans) { dataActor in
        PlanView(dataActor: dataActor)
    }
}
