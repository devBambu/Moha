import SwiftUI

struct MohaPreview<Content: View>: View {
    @State private var store: AppStore
    private let content: (PlanDataActor) -> Content

    init(plans: [Plan] = [], @ViewBuilder content: @escaping (PlanDataActor) -> Content) {
        self.content = content
        _store = State(initialValue: AppStore(makeDataActor: {
            let dataActor = try await PlanDataActor.make(isStoredInMemoryOnly: true)
            for plan in plans {
                try await dataActor.save(plan)
            }
            return dataActor
        }))
    }

    var body: some View {
        ZStack {
            switch store.state {
            case .loading:
                ProgressView()
            case let .ready(dataActor):
                content(dataActor)
            case .failed:
                Text("MohaApp.dataInitializationFailed")
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .task { await store.load() }
    }
}
