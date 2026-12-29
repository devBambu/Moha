import SwiftUI

struct PlanTaskCard: View {
    let title: String
    let startTimeText: String?
    let memo: String?
    let isHighPriority: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text("×")
                .font(.title2)
                .foregroundStyle(.red)
                .frame(width: 22)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 8)

                    if isHighPriority {
                        Text(PlanPriority.high.title)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if startTimeText != nil || memo != nil {
                    HStack(spacing: 8) {
                        if let startTimeText {
                            Text(startTimeText)
                                .monospacedDigit()
                        }
                        if let memo {
                            Text(memo)
                                .lineLimit(1)
                        }
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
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
