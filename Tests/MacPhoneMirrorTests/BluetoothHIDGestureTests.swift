@testable import MacPhoneMirrorCore
import Foundation
import Testing

// Cancellation cleanup for HID gesture helpers that sleep between press/release reports.

@Suite(.serialized)
struct BluetoothHIDGestureTests {
    @Test func clickLeftCancellationReleasesButton() async {
        let transport = BluetoothHIDTransport.shared
        _ = transport.setButton(.left, pressed: false)

        let task = Task {
            try await transport.clickLeft()
        }
        task.cancel()
        _ = try? await task.value

        #expect(transport.getActiveButtons() == 0)
    }

    @Test func performDragCancellationReleasesButton() async {
        let transport = BluetoothHIDTransport.shared
        _ = transport.setButton(.left, pressed: false)

        let task = Task {
            try await transport.performDrag(
                from: (0.2, 0.2),
                to: (0.8, 0.8),
                steps: 8,
                stepDelayNs: 50_000_000,
                holdAtEndNs: 50_000_000
            )
        }
        try? await Task.sleep(nanoseconds: 5_000_000)
        task.cancel()
        _ = try? await task.value

        #expect(transport.getActiveButtons() == 0)
    }

    @Test func sendKeyChordCancellationReleasesKeys() async {
        let transport = BluetoothHIDTransport.shared
        transport.transmitKeyboardReport(HIDKeyboardReport(modifiers: 0, keyCodes: []))

        let task = Task {
            try await transport.sendKeyChord(modifiers: 0x01, keyCode: 0x04)
        }
        task.cancel()
        _ = try? await task.value

        #expect(transport.cachedKeyboard == Data([0, 0, 0, 0, 0, 0, 0, 0]))
    }

    @Test func sendConsumerPulseCancellationReleasesUsage() async {
        let transport = BluetoothHIDTransport.shared
        transport.transmitConsumerReport(0)

        let task = Task {
            try await transport.sendConsumerPulse(.power)
        }
        task.cancel()
        _ = try? await task.value

        #expect(transport.cachedConsumer == Data([0, 0]))
    }

    /// Last-unsubscribe discovery can drop a later release; reset so the next subscribe is idle.
    @Test func resetInputStateClearsHeldReports() {
        let transport = BluetoothHIDTransport.shared
        _ = transport.setButton(.left, pressed: true)
        transport.transmitMouseReport(
            HIDMouseReport(buttons: MouseButton.left.rawValue, x: 120, y: 240, wheel: 0)
        )
        transport.transmitKeyboardReport(HIDKeyboardReport(modifiers: 0x01, keyCodes: [0x04]))
        transport.transmitConsumerReport(ConsumerUsage.power.rawValue)

        transport.resetInputState()

        #expect(transport.getActiveButtons() == 0)
        #expect(transport.cachedMouse[0] == 0)
        #expect(transport.cachedKeyboard == Data([0, 0, 0, 0, 0, 0, 0, 0]))
        #expect(transport.cachedConsumer == Data([0, 0]))
    }
}
