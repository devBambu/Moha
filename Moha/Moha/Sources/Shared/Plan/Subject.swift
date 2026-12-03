import Foundation

// #39에서 SwiftData 모델로 대체한다.
nonisolated struct Subject: Identifiable, Hashable, Sendable {
    let id: UUID
    let name: String

    init(id: UUID = UUID(), name: String) {
        self.id = id
        self.name = name
    }
}
