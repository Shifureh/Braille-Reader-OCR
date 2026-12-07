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
    @StateObject private var ble = BluetoothManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(vm)
                .environmentObject(ble)
                .task {
                    await vm.requestDataScannerAccessStatus()
                }
        }
    }
}
