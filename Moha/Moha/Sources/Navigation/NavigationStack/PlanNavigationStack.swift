//
//  HomeNavigationStack.swift
//  Moha
//
//  Created by 변예린 on 8/21/26.
//

import SwiftUI
import SwiftData

struct PlanNavigationStack: View {
    @Environment(\.modelContext) private var modelContext

    @Bindable var router: PlanRouter
    
    var body: some View {
        NavigationStack(path: $router.path) {
            PlanView(modelContext: modelContext)
                .navigationDestination(for: PlanRoute.self) { route in
                    destinationView(for: route)
                }
        }
    }
    
    @ViewBuilder
    private func destinationView(for route: PlanRoute) -> some View {
        switch route {
        case .createTodo:
            Text("Create")
        }
    }
}
