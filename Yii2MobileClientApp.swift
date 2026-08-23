//
//  Yii2MobileClientApp.swift
//  Yii2MobileClient
//
//  Created by Elnur Ayagan on 11.11.2025.
//

import SwiftUI

@main
struct Yii2MobileClientApp: App {
    @StateObject private var session = SessionViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(session)
        }
    }
}
