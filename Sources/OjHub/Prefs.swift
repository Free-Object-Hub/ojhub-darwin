import Foundation

/// Как Slocal = new _.storage(localStorage, 'oschub').
/// Ключ на диске: "oschub" + key.
enum Prefs {
	static let PREFIX = "oschub"

	private static var defaults: UserDefaults { UserDefaults.standard }

	static func get(_ key: String) -> String? {
		return defaults.string(forKey: PREFIX + key)
	}

	static func set(_ key: String, _ value: String?) {
		if let value = value {
			defaults.set(value, forKey: PREFIX + key)
		} else {
			defaults.removeObject(forKey: PREFIX + key)
		}
		defaults.synchronize()
	}

	static func remove(_ key: String) {
		defaults.removeObject(forKey: PREFIX + key)
		defaults.synchronize()
	}

	static func clear() {
		// Только наши ключи
		let keys = defaults.dictionaryRepresentation().keys.filter { $0.hasPrefix(PREFIX) }
		for k in keys {
			defaults.removeObject(forKey: k)
		}
		defaults.synchronize()
	}

	static func batch() -> Batch {
		return Batch()
	}

	/// Пачка записей. Неизменённые значения не пишутся.
	final class Batch {
		private var changes: [String: String?] = [:]
		private var dirty = false

		func set(_ key: String, _ value: String?) {
			let k = Prefs.PREFIX + key
			let old = Prefs.defaults.string(forKey: k)
			if value == old { return }
			changes[k] = value
			dirty = true
		}

		func commit() {
			guard dirty else { return }
			for (k, v) in changes {
				if let v = v {
					Prefs.defaults.set(v, forKey: k)
				} else {
					Prefs.defaults.removeObject(forKey: k)
				}
			}
			Prefs.defaults.synchronize()
			changes.removeAll()
			dirty = false
		}
	}
}
