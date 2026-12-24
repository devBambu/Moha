import SwiftUI

struct SelectionChipButtonStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .fontWeight(isSelected ? .bold : .regular)
            .foregroundStyle(isSelected ? .white : Color.primary)
            .frame(minWidth: 44, minHeight: 44)
            .padding(.horizontal, 8)
            .background(isSelected ? Color.accentColor : Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
