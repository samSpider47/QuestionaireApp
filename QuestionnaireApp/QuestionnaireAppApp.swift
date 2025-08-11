//
//  QuestionnaireAppApp.swift
//  QuestionnaireApp
//
//  Created by Shyam Alanghat on 11/08/25.
//

import SwiftUI

@main
struct QuestionnaireAppApp: App {
    
    let persistenceController = PersistenceController.shared
    @Environment(\.scenePhase) private var scenePhase  // 👈 Add scene phase tracking

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .background || newPhase == .inactive {
                persistenceController.saveContext()
            }
        }
    }
}

