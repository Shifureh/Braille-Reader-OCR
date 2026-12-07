//
//  BluetoothManager.swift
//  Braille Reader OCR
//
//  Created by Shifat Gani on 12/1/26.
//  Followed a Youtube Tutorial for Bluetooth logic
//  https://www.youtube.com/watch?v=2Fjc9JwTzP8
//

import Foundation
import CoreBluetooth
import Combine

final class BluetoothManager: NSObject, ObservableObject {
    private let serviceUUID = CBUUID(string: "93716FFD-0DD7-438E-B596-A8298F18D997")
    private let characteristicUUID = CBUUID(string: "01069FFE-EAA7-498D-B8F2-EC743793D64B")
    
    @Published var status = "Starting Bluetooth..."
    @Published var isConnected = false

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var characteristic: CBCharacteristic?

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    func send(_ text: String) {
        guard let peripheral, let characteristic,
              let data = text.data(using: .utf8) else {
            status = "Not connected"
            return
        }
        peripheral.writeValue(data, for: characteristic, type: .withResponse)
        status = "Sent: \(text)"
    }

    private func startScan() {
        status = "Scanning for the ESP32..."
        central.scanForPeripherals(withServices: [serviceUUID])
    }
}

extension BluetoothManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            startScan()
        case .unauthorized:
            status = "Bluetooth permission denied. Turn it on in Settings."
        case .poweredOff:
            status = "Bluetooth is off"
        default:
            status = "Bluetooth unavailable"
        }
    }

    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any],
                        rssi RSSI: NSNumber) {
        central.stopScan()
        self.peripheral = peripheral
        peripheral.delegate = self
        status = "Connecting..."
        central.connect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        status = "Connected, finding service..."
        peripheral.discoverServices([serviceUUID])
    }

    func centralManager(_ central: CBCentralManager,
                        didFailToConnect peripheral: CBPeripheral,
                        error: Error?) {
        status = "Connection failed"
        startScan()
    }

    func centralManager(_ central: CBCentralManager,
                        didDisconnectPeripheral peripheral: CBPeripheral,
                        error: Error?) {
        isConnected = false
        characteristic = nil
        self.peripheral = nil
        startScan()
    }
}

extension BluetoothManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let service = peripheral.services?.first(where: { $0.uuid == serviceUUID }) else {
            status = "Service not found"
            return
        }
        peripheral.discoverCharacteristics([characteristicUUID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didDiscoverCharacteristicsFor service: CBService,
                    error: Error?) {
        guard let found = service.characteristics?.first(where: { $0.uuid == characteristicUUID }) else {
            status = "Characteristic not found"
            return
        }
        characteristic = found
        isConnected = true
        status = "Ready to send"
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didWriteValueFor characteristic: CBCharacteristic,
                    error: Error?) {
        if let error {
            status = "Write failed: \(error.localizedDescription)"
        }
    }
}
