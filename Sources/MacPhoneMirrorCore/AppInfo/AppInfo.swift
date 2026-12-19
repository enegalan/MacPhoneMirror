import Foundation

// Single source for display name, version, and copyright from Info.plist.

public enum AppInfo {
    public static let bundle: Bundle = .main

    public static var name: String {
        bundle.object(forInfoDictionaryKey: kCFBundleNameKey as String) as? String
            ?? "MacPhoneMirror"
    }

    public static var displayName: String {
        bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
            ?? name
    }

    /// Name shown on the iPhone during AssistiveTouch Bluetooth pairing.
    public static var bluetoothAdvertisedName: String {
        BluetoothHIDProfile.advertisedLocalName(displayName)
    }

    public static var version: String {
        bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    public static var build: String {
        bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    }

    public static var copyright: String {
        bundle.object(forInfoDictionaryKey: "NSHumanReadableCopyright") as? String
            ?? "© \(Calendar.current.component(.year, from: Date())) \(name)"
    }
}
