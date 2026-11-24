//
//  AppViewModel.swift
//  Braille Reader OCR
//
//  Created by Shifat Gani on 11/23/26.
//

import AVKit
import Combine
import Foundation
import SwiftUI
import VisionKit

enum DataScannerAccessStatusType {
    case notDetermined
    case cameraAccessNotGranted
    case cameraNotAvailable
    case scannerAvailable
    case scannerNotAvailable
}

@MainActor
final class AppViewModel: ObservableObject {
    @Published var dataScannerAccesStatus: DataScannerAccessStatusType = .notDetermined
    @Published var recognizedItems: [RecognizedItem] = []
    @Published var recognizesMultipleItems = false
    
    @Published var readyText = ""

    func handleTappedText(_ raw: String) {
        readyText = raw
    }
    
    var headerText: String {
        if recognizedItems.isEmpty {
            return "Scanning text"
        } else {
            return "Recognized item"
        }
    }
    
    var recognizedDataType: DataScannerViewController.RecognizedDataType {
        .text()
    }
    
    private var isScannerAvailable: Bool {
        DataScannerViewController.isAvailable && DataScannerViewController.isSupported
    }
    
    func requestDataScannerAccessStatus() async {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            dataScannerAccesStatus = .cameraNotAvailable
            return
        }
        
        switch AVCaptureDevice.authorizationStatus(for: .video) {
       
        case .authorized:
            dataScannerAccesStatus = isScannerAvailable ? .scannerAvailable : .scannerNotAvailable
            
        case .restricted, .denied:
            dataScannerAccesStatus = .cameraAccessNotGranted
            
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            if granted {
                dataScannerAccesStatus = isScannerAvailable ? .scannerAvailable : .scannerNotAvailable
            } else {
                dataScannerAccesStatus = .cameraAccessNotGranted
            }
            
        default: break
        }
    }
}
