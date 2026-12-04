import UIKit

/**
 * Упрощённый fingerprint устройства.
 * На Android сложнее (Build.* + settings). Здесь — стабильный идентификатор.
 */
enum Fingerprint {
	private static let key = "oschubFingerprint"

	static func device() -> String {
		if let existing = Prefs.get("device") { return existing }
		let id = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
		Prefs.set("device", id)
		return id
	}

	static func deviceDynamic() -> String {
		// можно расширить: model + systemVersion
		return "\(UIDevice.current.model)|\(UIDevice.current.systemVersion)"
	}

	static func reset() {
		Prefs.remove("device")
	}
}
