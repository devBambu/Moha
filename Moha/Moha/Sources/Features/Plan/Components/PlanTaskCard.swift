import SwiftUI

struct PlanTaskCard: View {
    let title: String
    let startTimeText: String?
    let memo: String?
    let isHighPriority: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Text("×")
                    .font(.title2)
                    .foregroundStyle(.red)
                    .frame(width: 22)
                    .accessibilityHidden(true)

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let startTimeText {
                        Text(startTimeText)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }

                    if isHighPriority {
                        Text(PlanPriority.high.title)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 0)
                }
            }

            if let memo {
                Text(memo)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(8)
                    .frame(maxWidth: .infinity, minHeight: 54, alignment: .topLeading)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 6))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 44)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.cardBackground), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilityText))
    }

    private var accessibilityText: String {
        [title, startTimeText, isHighPriority ? PlanPriority.high.title : nil, memo]
            .compactMap { $0 }
            .joined(separator: ", ")
    }
}

#Preview("기본 카드") {
    VStack(spacing: 8) {
        PlanTaskCard(title: "자료 조사", startTimeText: nil, memo: nil, isHighPriority: false)
        PlanTaskCard(title: "모닝 저널링", startTimeText: "오전 9:00",
                     memo: "오늘의 컨디션과 목표 정리하기", isHighPriority: true)
        PlanTaskCard(title: "인터뷰 자료를 읽고 핵심 내용을 정리하기", startTimeText: "오후 2:30",
                     memo: "다음 기획 회의에서 공유할 내용을 정리하고 질문을 준비한다.", isHighPriority: false)
    }
    .padding()
    .background(Color(.systemGroupedBackground))
}

#Preview("큰 글자") {
    PlanTaskCard(title: "인터뷰 자료를 읽고 핵심 내용을 정리하기", startTimeText: "오후 2:30",
                 memo: "회의에서 공유할 질문 준비", isHighPriority: true)
        .padding()
        .dynamicTypeSize(.accessibility3)
}
