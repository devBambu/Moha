import SwiftUI
import UIKit

// SwiftUI Menu는 메뉴가 뜨는 위치를 지정할 수 없어서, 넓은 영역을 눌러도 메뉴가 오른쪽 끝에 붙도록 UIKit 버튼을 사용한다.
struct TrailingMenuButton<Value>: UIViewRepresentable {
    struct Option {
        let value: Value
        let title: String
        let isSelected: Bool
    }

    let menuTitle: String
    let options: [Option]
    let accessibilityLabel: String
    let accessibilityValue: String
    let onSelect: (Value) -> Void

    func makeUIView(context: Context) -> TrailingMenuUIButton {
        let button = TrailingMenuUIButton(type: .custom)
        button.showsMenuAsPrimaryAction = true
        return button
    }

    func updateUIView(_ button: TrailingMenuUIButton, context: Context) {
        // 선택 상태가 바뀔 때마다 체크 표시를 갱신하기 위해 메뉴를 다시 만든다.
        let actions = options.map { option in
            UIAction(title: option.title, state: option.isSelected ? .on : .off) { _ in
                onSelect(option.value)
            }
        }
        button.menu = UIMenu(title: menuTitle, children: actions)
        button.accessibilityLabel = accessibilityLabel
        button.accessibilityValue = accessibilityValue
    }
}

final class TrailingMenuUIButton: UIButton {
    override func menuAttachmentPoint(for configuration: UIContextMenuConfiguration) -> CGPoint {
        CGPoint(x: bounds.maxX, y: bounds.maxY)
    }
}
