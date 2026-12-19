@testable import MacPhoneMirrorCore
import CoreBluetooth
import Foundation
import Testing

// Advertisement identity for the BLE HID peripheral: 16-bit UUID and short local name.

struct BluetoothHIDAdvertisingTests {
    /// GATT registration keeps the Bluetooth SIG 128-bit HID UUID that CoreBluetooth accepts on add.
    @Test func hidServiceUUIDIs128BitHID() {
        #expect(BluetoothHIDProfile.hidService.data.count == 16)
        #expect(BluetoothHIDProfile.hidService == CBUUID(string: "00001812-0000-1000-8000-00805F9B34FB"))
    }

    /// iOS HID discovery requires the 16-bit 0x1812 UUID in the advertisement packet.
    @Test func advertisedHIDServiceUUIDIs16Bit() {
        #expect(BluetoothHIDProfile.hidServiceAdvertised.data.count == 2)
        #expect(BluetoothHIDProfile.hidServiceAdvertised == CBUUID(string: "1812"))
        // CoreBluetooth equates 16-bit 1812 with the 128-bit SIG form; only the on-air size differs.
        #expect(BluetoothHIDProfile.hidServiceAdvertised == BluetoothHIDProfile.hidService)
        #expect(BluetoothHIDProfile.hidService.data.count == 16)
    }

    /// The advertised name must fit the macOS CoreBluetooth local-name cap.
    @Test func advertisedNameFitsMacOSLimit() {
        #expect(BluetoothHIDProfile.advertisedName == "MacPhMir")
        #expect(BluetoothHIDProfile.advertisedName.utf8.count == BluetoothHIDProfile.advertisedLocalNameMaxUTF8Count)
        #expect(BluetoothHIDProfile.advertisedLocalNameMaxUTF8Count == 8)
    }

    /// MacPhoneMirror is 14 UTF-8 bytes, so the advertisement uses the 8-byte form.
    @Test func advertisedLocalNameMapsAppDisplayName() {
        let name = BluetoothHIDProfile.advertisedLocalName("MacPhoneMirror")
        #expect("MacPhoneMirror".utf8.count == 14)
        #expect(name == BluetoothHIDProfile.advertisedName)
        #expect(name.utf8.count <= BluetoothHIDProfile.advertisedLocalNameMaxUTF8Count)
    }

    /// Names that already fit are advertised unchanged, including the 8-byte boundary.
    @Test(arguments: ["", "HID", "MacPhMir", "12345678"])
    func advertisedLocalNameKeepsNamesThatFit(_ displayName: String) {
        #expect(displayName.utf8.count <= BluetoothHIDProfile.advertisedLocalNameMaxUTF8Count)
        #expect(BluetoothHIDProfile.advertisedLocalName(displayName) == displayName)
    }

    /// Names over 8 UTF-8 bytes are replaced; the cap is bytes, not characters.
    @Test(arguments: ["MacPhoneMirror", "123456789", "ááááá"])
    func advertisedLocalNameReplacesNamesOverLimit(_ displayName: String) {
        #expect(displayName.utf8.count > BluetoothHIDProfile.advertisedLocalNameMaxUTF8Count)
        #expect(BluetoothHIDProfile.advertisedLocalName(displayName) == BluetoothHIDProfile.advertisedName)
    }

    /// Pairing guides and advertising must share a name that fits the advertisement packet.
    @Test func bluetoothAdvertisedNameFitsMacOSLimit() {
        #expect(!AppInfo.bluetoothAdvertisedName.isEmpty)
        #expect(AppInfo.bluetoothAdvertisedName.utf8.count <= BluetoothHIDProfile.advertisedLocalNameMaxUTF8Count)
        #expect(
            AppInfo.bluetoothAdvertisedName
                == BluetoothHIDProfile.advertisedLocalName(AppInfo.displayName)
        )
    }

    /// Mouse, keyboard, and consumer reports share UUID 0x2A4D and must stay distinct subscriptions.
    @Test func reportSubscriptionKeysDistinguishSharedUUID() {
        let mouse = makeReportCharacteristic(.mouse)
        let keyboard = makeReportCharacteristic(.keyboard)
        let consumer = makeReportCharacteristic(.consumer)

        #expect(mouse.uuid == keyboard.uuid)
        #expect(mouse.uuid == consumer.uuid)
        let mouseKey = BluetoothHIDProfile.subscriptionKey(for: mouse)
        let keyboardKey = BluetoothHIDProfile.subscriptionKey(for: keyboard)
        let consumerKey = BluetoothHIDProfile.subscriptionKey(for: consumer)
        #expect(mouseKey != keyboardKey)
        #expect(mouseKey != consumerKey)
        #expect(keyboardKey != consumerKey)
        #expect(mouseKey != nil)
    }

    /// A Report characteristic without a Report Reference cannot identify which instance unsubscribed.
    @Test func reportSubscriptionKeyRequiresReportReference() {
        let bareReport = CBMutableCharacteristic(
            type: BluetoothHIDProfile.report,
            properties: [.notify],
            value: nil,
            permissions: [.readable]
        )
        #expect(BluetoothHIDProfile.subscriptionKey(for: bareReport) == nil)
    }

    private func makeReportCharacteristic(_ id: BluetoothHIDProfile.ReportID) -> CBMutableCharacteristic {
        let characteristic = CBMutableCharacteristic(
            type: BluetoothHIDProfile.report,
            properties: [.notify],
            value: nil,
            permissions: [.readable]
        )
        characteristic.descriptors = [
            CBMutableDescriptor(
                type: BluetoothHIDProfile.reportReference,
                value: BluetoothHIDProfile.reportReference(id, .input)
            ),
        ]
        return characteristic
    }
}
