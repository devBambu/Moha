//
//  MohaApp.swift
//  Moha
//
//  Created by 변예린 on 8/14/26.
//

import SwiftUI

@main
struct MohaApp: App {
    @State private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            ZStack {
                switch store.state {
                case .loading:
                    ProgressView("MohaApp.loading")
                case let .ready(dataActor):
                    MohaView(dataActor: dataActor)
                case .failed:
                    VStack(spacing: 16) {
                        Text("MohaApp.dataInitializationFailed")
                        Button("MohaApp.retry") {
                            Task { await store.load() }
                        }
                    }
                    .padding()
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .task { await store.load() }
        }
    }
}
