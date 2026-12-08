import SwiftUI

struct PlanFormSheet: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.locale) private var locale

    @State private var store = PlanFormStore()

    let targetDate: CalendarDay

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("PlanFormSheet.title \(formattedTargetDate)")
                        .font(.title3)
                        .fontWeight(.bold)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("PlanFormSheet.task")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        VStack(alignment: .leading, spacing: 8) {
                            TextField(
                                "PlanFormSheet.taskPlaceholder",
                                text: Binding(
                                    get: { store.state.title },
                                    set: { store.send(.titleChanged($0)) }
                                )
                            )
                            .padding(.horizontal, 12)
                            .frame(minHeight: 52)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            
                            HStack {
                                if let subject = selectedSubject {
                                    Text(verbatim: subject.name)
                                } else {
                                    Text("PlanFormSheet.subjectPlaceholder")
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
                                    menuTitle: String(localized: "PlanFormSheet.subjectPickerTitle"),
                                    options: subjectMenuOptions,
                                    accessibilityLabel: String(localized: "PlanFormSheet.subjectPickerTitle"),
                                    accessibilityValue: selectedSubject?.name ?? String(localized: "PlanFormSheet.noSubject"),
                                    onSelect: { store.send(.subjectSelected($0)) }
                                )
                            }
                        }
                    }

                    timePeriodSection
                    startTimeSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
            }
            .scrollIndicators(.hidden)
            .toolbar(.hidden, for: .navigationBar)
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
    }

    private var selectedSubject: Subject? {
        store.state.availableSubjects.first { $0.id == store.state.subjectID }
    }

    private var subjectMenuOptions: [TrailingMenuButton<UUID?>.Option] {
        let noSubject = TrailingMenuButton<UUID?>.Option(
            value: nil,
            title: String(localized: "PlanFormSheet.noSubject"),
            isSelected: store.state.subjectID == nil
        )
        let subjects = store.state.availableSubjects.map { subject in
            TrailingMenuButton<UUID?>.Option(
                value: subject.id,
                title: subject.name,
                isSelected: store.state.subjectID == subject.id
            )
        }
        return [noSubject] + subjects
    }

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
                        Text(timePeriodTitle(for: timePeriod))
                            .fontWeight(isSelected ? .bold : .regular)
                            .foregroundStyle(isSelected ? .white : Color.primary)
                            .frame(minWidth: 44, minHeight: 44)
                            .padding(.horizontal, 8)
                            .background(isSelected ? Color.accentColor : Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }

    private var startTimeSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("PlanFormSheet.time")
                .font(.footnote)
                .foregroundStyle(.secondary)

            HStack {
                if let startTime = store.state.startTime {
                    DatePicker(
                        "PlanFormSheet.time",
                        selection: startTimeBinding(for: startTime),
                        displayedComponents: .hourAndMinute
                    )
                    .labelsHidden()
                    .datePickerStyle(.compact)
                    .accessibilityLabel(Text("PlanFormSheet.time"))

                    Spacer()

                    Button {
                        store.send(.startTimeCleared)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("PlanFormSheet.clearTime"))
                } else {
                    Button {
                        let startTime = store.state.timePeriod.defaultStartTime
                            ?? PlanStartTime(hour: 9, minute: 0)
                        store.send(.startTimeChanged(startTime))
                    } label: {
                        HStack {
                            Text("PlanFormSheet.addTime")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Image(systemName: "clock")
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 44, minHeight: 44)
                        }
                        .padding(.leading, 12)
                        .padding(.trailing, 4)
                        .frame(minHeight: 52)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("PlanFormSheet.addTime"))
                }
            }
            .padding(.leading, 12)
            .padding(.trailing, 4)
            .frame(minHeight: 52)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func startTimeBinding(for startTime: PlanStartTime) -> Binding<Date> {
        Binding(
            get: {
                calendar.date(
                    from: DateComponents(
                        year: 2001,
                        month: 1,
                        day: 1,
                        hour: startTime.hour,
                        minute: startTime.minute
                    )
                ) ?? .now
            },
            set: { date in
                let components = calendar.dateComponents([.hour, .minute], from: date)
                guard let hour = components.hour, let minute = components.minute else { return }
                store.send(.startTimeChanged(PlanStartTime(hour: hour, minute: minute)))
            }
        )
    }

    private func timePeriodTitle(for timePeriod: PlanTimePeriod) -> String {
        switch timePeriod {
        case .morning:
            String(localized: "PlanFormSheet.morning")
        case .afternoon:
            String(localized: "PlanFormSheet.afternoon")
        case .evening:
            String(localized: "PlanFormSheet.evening")
        case .unspecified:
            String(localized: "PlanFormSheet.unspecified")
        }
    }

    private var formattedTargetDate: String {
        var style = Date.FormatStyle.dateTime.locale(locale)
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        return targetDate.startDate(in: calendar).formatted(style.month(.abbreviated).day())
    }
}

#Preview {
    PlanFormSheet(targetDate: CalendarDay(year: 2026, month: 7, day: 31))
}
