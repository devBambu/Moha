import SwiftUI

struct PlanFormSheet: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.locale) private var locale

    @State private var store = PlanFormStore()
    @State private var isSubjectPickerPresented = false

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

                        TextField(
                            "PlanFormSheet.taskPlaceholder",
                            text: Binding(
                                get: { store.state.title },
                                set: { store.send(.titleChanged($0)) }
                            )
                        )
                        .padding(.horizontal, 12)
                        .frame(minHeight: 48)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Button {
                        isSubjectPickerPresented = true
                    } label: {
                        HStack {
                            Text("PlanFormSheet.subject")
                                .fontWeight(.bold)

                            Spacer()

                            if let subject = selectedSubject {
                                Text(verbatim: subject.name)
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("PlanFormSheet.noSubject")
                                    .foregroundStyle(.secondary)
                            }

                            Image(systemName: "chevron.right")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 52)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
            }
            .scrollIndicators(.hidden)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $isSubjectPickerPresented) {
                PlanFormSubjectPicker(
                    subjects: store.state.availableSubjects,
                    selectedSubjectID: store.state.subjectID,
                    onSelect: { subjectID in
                        store.send(.subjectSelected(subjectID))
                    }
                )
            }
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

private struct PlanFormSubjectPicker: View {
    @Environment(\.dismiss) private var dismiss

    let subjects: [Subject]
    let selectedSubjectID: Subject.ID?
    let onSelect: (Subject.ID?) -> Void

    var body: some View {
        List {
            selectionRow(title: "PlanFormSheet.noSubject", subjectID: nil)

            ForEach(subjects) { subject in
                Button {
                    select(subject.id)
                } label: {
                    HStack {
                        Text(subject.name)
                        Spacer()
                        if selectedSubjectID == subject.id {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.blue)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .navigationTitle("PlanFormSheet.subjectPickerTitle")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }

    private func selectionRow(title: LocalizedStringKey, subjectID: Subject.ID?) -> some View {
        Button {
            select(subjectID)
        } label: {
            HStack {
                Text(title)
                Spacer()
                if selectedSubjectID == subjectID {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.blue)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func select(_ subjectID: Subject.ID?) {
        onSelect(subjectID)
        dismiss()
    }
}

#Preview {
    PlanFormSheet(targetDate: CalendarDay(year: 2026, month: 7, day: 31))
}
