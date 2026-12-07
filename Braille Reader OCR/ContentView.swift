//
//  ContentView.swift
//  Braille Reader OCR
//
//  Created by Shifat Gani on 11/23/26.
//  Based on the Youtube Tutorial for OCR logic
//  https://youtu.be/QQjLOlkxpvc?is=oM34NDFEqAX2mlaN


import SwiftUI
import VisionKit

struct ContentView: View {
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var ble: BluetoothManager
    
    var body: some View {
        switch vm.dataScannerAccesStatus {
        case .scannerAvailable:
            mainView
        case .cameraNotAvailable:
            Text("Your device doesn't have a valid camera")
        case .scannerNotAvailable:
            Text("Your device does not support the scanner")
        case .cameraAccessNotGranted:
            Text("Your device does not give us access to your camera")
        case .notDetermined:
            Text("Requesting camera access")
        }
    }
    
    private var mainView: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                DataScannerView(
                    recognizedItems: $vm.recognizedItems,
                    recognizedDataType: vm.recognizedDataType,
                    recognizesMultipleItems: vm.recognizesMultipleItems
                )
                .background {
                    Color.gray.opacity(0.3)
                }
                .frame(height: geo.size.height * 0.7)
                .ignoresSafeArea(edges: .top)

                VStack(spacing: 12) {
                    headerView

                    if case .text(let text)? = vm.recognizedItems.first {
                        Text(text.transcript)
                    }
                }
                .frame(height: geo.size.height * 0.3)
            }
            .background(Color(red: 114/255, green: 91/255, blue: 162/255))
        }
    }
    
    private var headerView: some View {
        VStack {
            Text(vm.headerText).padding(.top)
            Text(ble.status).font(.footnote)

            Button("Capture") {
                if case .text(let text)? = vm.recognizedItems.first {
                    ble.send(text.transcript)
                } else {
                    ble.status = "No text found"
                }
            }
            .tint(Color(red: 245/255, green: 196/255, blue: 71/255))
            .buttonStyle(.borderedProminent)
            .padding(.bottom)
        }.padding(.horizontal)
    }
}

#Preview {
    ContentView()
        .environmentObject(AppViewModel())
        .environmentObject(BluetoothManager())
}
