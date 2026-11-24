//
//  Braille_Reader_OCRApp.swift
//  Braille Reader OCR
//
//  Created by Shifat Gani on 11/23/26.
//

import SwiftUI

@main
struct Braille_Reader_OCRApp: App {
    @StateObject private var vm = AppViewModel()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(vm)
                .task {
                    await vm.requestDataScannerAccessStatus()
                }
        }
    }
}
