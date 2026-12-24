import SwiftUI

struct PlanFormSheet: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.locale) private var locale

    @State private var store = PlanFormStore()
    @State private var isTimePickerPresented = false
    @State private var pickerDate = Date.now
    @State private var memoInput = ""
    @State private var isMemoLimitAlertPresented = false
    @State private var initialFormHeight: CGFloat = 0
    @State private var initialHeaderHeight: CGFloat = 0
    @State private var initialContentMinY: CGFloat?
    @State private var scrollFadeOpacity: Double = 0
    @FocusState private var isMemoFocused: Bool

    private static let addPlanButtonHeight: CGFloat = 50
    private static let addPlanButtonVerticalPadding: CGFloat = 12
    private static let memoBottomID = "memoBottom"
    private static let scrollFadeHeight: CGFloat = 24

    @Binding var isSaveFailed: Bool

    let targetDate: CalendarDay
    let onSubmit: (Plan) -> Void

    var body: some View {
        let fadeHeight = Self.scrollFadeHeight

        NavigationStack {
            ScrollViewReader { scrollProxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        taskSection
                        timePeriodSection
                        startTimeSection
                        prioritySection
                        memoSection
                    }
                    .padding(.horizontal, 20)
                    .onGeometryChange(for: CGFloat.self) { geometry in
                        geometry.frame(in: .scrollView).minY
                    } action: { minY in
                        if let initialContentMinY {
                            let scrolledDistance = initialContentMinY - minY
                            scrollFadeOpacity = Double(min(max(scrolledDistance / fadeHeight, 0), 1))
                        } else {
                            initialContentMinY = minY
                        }
                    }
                    .onGeometryChange(for: CGFloat.self) { geometry in
                        geometry.size.height
                    } action: { height in
                        // 메모가 늘어나도 시트 높이는 유지하고 폼 안에서 스크롤한다.
                        if initialFormHeight == 0 && height > 0 {
                            initialFormHeight = height
                        }
                        if isMemoFocused {
                            scrollProxy.scrollTo(Self.memoBottomID, anchor: .bottom)
                        }
                    }
                }
                .onGeometryChange(for: CGFloat.self) { geometry in
                    geometry.size.height
                } action: { _ in
                    if isMemoFocused {
                        scrollProxy.scrollTo(Self.memoBottomID, anchor: .bottom)
                    }
                }
                .onChange(of: isMemoFocused) { _, isFocused in
                    if isFocused {
                        scrollProxy.scrollTo(Self.memoBottomID, anchor: .bottom)
                    }
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                Text("PlanFormSheet.title \(formattedTargetDate)")
                    .font(.title3)
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.top, 40)
                    .padding(.bottom, 16)
                    .background(Color(.systemBackground))
                    .onGeometryChange(for: CGFloat.self) { geometry in
                        geometry.size.height
                    } action: { height in
                        if initialHeaderHeight == 0 && height > 0 {
                            initialHeaderHeight = height
                        }
                    }
                    .overlay(alignment: .bottom) {
                        LinearGradient(
                            colors: [Color(.systemBackground), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: fadeHeight)
                        .offset(y: fadeHeight)
                        .opacity(scrollFadeOpacity)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                addPlanButton
            }
            .scrollIndicators(.hidden)
            .toolbar(.hidden, for: .navigationBar)
            .alert("PlanFormSheet.memoLimitAlertTitle", isPresented: $isMemoLimitAlertPresented) {
                Button("PlanFormSheet.done", role: .cancel) {}
            } message: {
                Text("PlanFormSheet.memoLimitAlertMessage")
            }
        }
        .alert("PlanFormSheet.saveFailed", isPresented: $isSaveFailed) {
            Button("PlanFormSheet.done", role: .cancel) {}
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(.systemBackground))
        // 스크롤 영역이 아닌 폼과 버튼의 높이를 사용해 시트 크기와 측정값의 순환을 피한다.
        .presentationDetents(initialFormHeight > 0 && initialHeaderHeight > 0
            ? [.height(ceil(initialHeaderHeight + initialFormHeight + Self.addPlanButtonHeight + 2 * Self.addPlanButtonVerticalPadding))]
            : [.large])
    }


}

//MARK: Plan Section
extension PlanFormSheet {
    private var taskSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("PlanFormSheet.task")
                .font(.footnote)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 8) {
                TextField(
                    "PlanFormSheet.task",
                    text: Binding(
                        get: { store.state.planTitle },
                        set: { store.send(.planTitleChanged($0)) }
                    ),
                    prompt: Text("PlanFormSheet.taskPlaceholder").foregroundStyle(.secondary)
                )
                .padding(.horizontal, 12)
                .frame(minHeight: 52)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                HStack {
                    if let project = selectedProject {
                        Text(verbatim: project.name)
                    } else {
                        Text("PlanFormSheet.projectPlaceholder")
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.down")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .padding(.leading, 12)
                .padding(.trailing, 4)
                .frame(minHeight: 52)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                // 행은 보이기만 하고, 터치·메뉴·VoiceOver는 위에 덮은 버튼이 맡는다.
                .accessibilityHidden(true)
                .overlay {
                    TrailingMenuButton(
                        menuTitle: String(localized: "PlanFormSheet.projectPickerTitle"),
                        options: projectMenuOptions,
                        accessibilityLabel: String(localized: "PlanFormSheet.projectPickerTitle"),
                        accessibilityValue: selectedProject?.name ?? String(localized: "PlanFormSheet.noProject"),
                        onSelect: { store.send(.projectSelected($0)) }
                    )
                }
            }
        }
    }

    private var selectedProject: Project? {
        store.state.availableProjects.first { $0.id == store.state.projectID }
    }
    
    private var projectMenuOptions: [TrailingMenuButton<UUID?>.Option] {
        let noProject = TrailingMenuButton<UUID?>.Option(
            value: nil,
            title: String(localized: "PlanFormSheet.noProject"),
            isSelected: store.state.projectID == nil
        )
        let projects = store.state.availableProjects.map { project in
            TrailingMenuButton<UUID?>.Option(
                value: project.id,
                title: project.name,
                isSelected: store.state.projectID == project.id
            )
        }
        return [noProject] + projects
    }
}

//MARK: timePeriod Section
extension PlanFormSheet {
    private var timePeriodSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("PlanFormSheet.timePeriod")
                .font(.footnote)
                .foregroundStyle(.secondary)
            
            HStack(spacing: 8) {
                ForEach(PlanTimePeriod.allCases, id: \.self) { timePeriod in
                    let isSelected = store.state.timePeriod == timePeriod
                    Button {
                        store.send(.timePeriodSelected(timePeriod))
                    } label: {
                        Text(timePeriod.title)
                    }
                    .buttonStyle(SelectionChipButtonStyle(isSelected: isSelected))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }
}

//MARK: startTime Section
extension PlanFormSheet {
    private var startTimeSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("PlanFormSheet.time")
                .font(.footnote)
                .foregroundStyle(.secondary)

            HStack(spacing: 0) {
                Button {
                    let startTime = store.state.startTime
                        ?? store.state.timePeriod.defaultStartTime
                        ?? PlanTime(hour: 9, minute: 0)
                    pickerDate = date(for: startTime)
                    isTimePickerPresented = true
                } label: {
                    HStack {
                        if let startTimeText {
                            Text(startTimeText)
                            .foregroundStyle(.primary)
                        } else {
                            Text("PlanFormSheet.addTime")
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if store.state.startTime == nil {
                            Image(systemName: "clock")
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 44, minHeight: 44)
                        }
                    }
                    .padding(.leading, 12)
                    .frame(minHeight: 52)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("PlanFormSheet.time"))
                .accessibilityValue(
                    startTimeText ?? String(localized: "PlanFormSheet.addTime")
                )
                .popover(isPresented: $isTimePickerPresented, arrowEdge: .top) {
                    timePicker
                }

                if store.state.startTime != nil {
                    Button {
                        store.send(.startTimeCleared)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 44, minHeight: 52)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("PlanFormSheet.clearTime"))
                }
            }
            .padding(.trailing, 4)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var timePicker: some View {
        VStack(spacing: 0) {
            Button("PlanFormSheet.done") {
                let components = calendar.dateComponents([.hour, .minute], from: pickerDate)
                guard let hour = components.hour, let minute = components.minute else { return }
                store.send(.startTimeChanged(PlanTime(hour: hour, minute: minute)))
                isTimePickerPresented = false
            }
            .fontWeight(.semibold)
            .frame(minHeight: 44)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.horizontal, 16)
            .padding(.top, 12)

            DatePicker(
                "PlanFormSheet.time",
                selection: $pickerDate,
                displayedComponents: .hourAndMinute
            )
            .labelsHidden()
            .datePickerStyle(.wheel)
        }
        .presentationCompactAdaptation(.popover)
    }
}

extension PlanFormSheet {
    private var prioritySection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("PlanFormSheet.priority")
                .font(.footnote)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                ForEach(PlanPriority.allCases, id: \.self) { priority in
                    let isSelected = store.state.priority == priority
                    Button {
                        store.send(.prioritySelected(priority))
                    } label: {
                        Text(priority.title)
                    }
                    .buttonStyle(SelectionChipButtonStyle(isSelected: isSelected))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }
}

extension PlanFormSheet {
    private var addPlanButton: some View {
        Button {
            if let plan = store.makePlan(planDate: targetDate) {
                onSubmit(plan)
            }
        } label: {
            Text("PlanFormSheet.addPlan")
                .fontWeight(.bold)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: Self.addPlanButtonHeight)
                .background(Color.accentColor)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .disabled(!store.state.canSubmit)
        .opacity(store.state.canSubmit ? 1 : 0.5)
        .padding(.horizontal, 20)
        .padding(.vertical, Self.addPlanButtonVerticalPadding)
        .background(Color(.systemBackground))
    }

    private var memoSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("PlanFormSheet.memo")
                .font(.footnote)
                .foregroundStyle(.secondary)

            TextField(
                "PlanFormSheet.memo",
                text: $memoInput,
                prompt: Text("PlanFormSheet.memoPlaceholder").foregroundStyle(.secondary),
                axis: .vertical
            )
            .focused($isMemoFocused)
            .lineLimit(1...)
            .padding(12)
            .frame(minHeight: 52)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .onChange(of: memoInput) { _, memo in
                let limitedMemo = String(memo.prefix(PlanFormState.memoCharacterLimit))
                if memo != limitedMemo {
                    memoInput = limitedMemo
                    isMemoLimitAlertPresented = true
                }
                store.send(.memoChanged(limitedMemo))
            }

            Text("\(store.state.memo.count) / \(PlanFormState.memoCharacterLimit)")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .id(Self.memoBottomID)
        }
    }
}

//MARK: Helper
extension PlanFormSheet {
    private var formattedTargetDate: String {
        DateTextFormatter.monthDay(for: targetDate, locale: locale, calendar: calendar)
    }
    
    private var startTimeText: String? {
        store.state.startTime.map { time in
            DateTextFormatter.time(
                for: date(for: time),
                locale: locale,
                calendar: calendar
            )
        }
    }
    
    // datePicker 표시용 Date 타입 변환 메서드
    private func date(for startTime: PlanTime) -> Date {
        calendar.date(
            from: DateComponents(
                year: 2001,
                month: 1,
                day: 1,
                hour: startTime.hour,
                minute: startTime.minute
            )
        ) ?? .now
    }
}

#Preview {
    PlanFormSheet(isSaveFailed: .constant(false), targetDate: CalendarDay(year: 2026, month: 7, day: 31), onSubmit: { _ in })
}
