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
                            }
                            .padding(.leading, 12)
                            .padding(.trailing, 4)
                            .frame(minHeight: 52)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay {
                                GeometryReader { geometry in
                                    Menu {
                                        Section("PlanFormSheet.subjectPickerTitle") {
                                            Button {
                                                store.send(.subjectSelected(nil))
                                            } label: {
                                                if store.state.subjectID == nil {
                                                    Label("PlanFormSheet.noSubject", systemImage: "checkmark")
                                                } else {
                                                    Text("PlanFormSheet.noSubject")
                                                }
                                            }

                                            ForEach(store.state.availableSubjects) { subject in
                                                Button {
                                                    store.send(.subjectSelected(subject.id))
                                                } label: {
                                                    if store.state.subjectID == subject.id {
                                                        Label(subject.name, systemImage: "checkmark")
                                                    } else {
                                                        Text(subject.name)
                                                    }
                                                }
                                            }
                                        }
                                    } label: {
                                        Color.clear
                                            .frame(width: 44, height: geometry.size.height)
                                            // 메뉴 기준점은 오른쪽에 두고 터치 판정만 필드 전체로 넓힌다.
                                            .contentShape(.interaction, SubjectMenuHitArea(width: geometry.size.width))
                                    }
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                    .accessibilityLabel(Text("PlanFormSheet.subjectPickerTitle"))
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    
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

    private var formattedTargetDate: String {
        var style = Date.FormatStyle.dateTime.locale(locale)
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        return targetDate.startDate(in: calendar).formatted(style.month(.abbreviated).day())
    }
}

private struct SubjectMenuHitArea: Shape {
    let width: CGFloat

    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: rect.maxX - width, y: rect.minY, width: width, height: rect.height))
    }
}

#Preview {
    PlanFormSheet(targetDate: CalendarDay(year: 2026, month: 7, day: 31))
}
