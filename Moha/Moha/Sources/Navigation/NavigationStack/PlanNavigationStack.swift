//
//  HomeNavigationStack.swift
//  Moha
//
//  Created by 변예린 on 8/21/26.
//

import SwiftUI

struct PlanNavigationStack: View {
    @Bindable var router: PlanRouter
    let dataActor: PlanDataActor
    
    var body: some View {
        NavigationStack(path: $router.path) {
            PlanView(dataActor: dataActor)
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
