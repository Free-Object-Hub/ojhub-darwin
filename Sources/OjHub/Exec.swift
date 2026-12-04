import Foundation

/// Потоки. Аналог Exec.NET / Exec.UI.
enum Exec {
	static let NET = DispatchQueue(label: "ojhub.net", qos: .utility)
	static let UI = DispatchQueue.main

	static func net(_ block: @escaping () -> Void) {
		NET.async(execute: block)
	}

	static func ui(_ block: @escaping () -> Void) {
		if Thread.isMainThread {
			block()
		} else {
			UI.async(execute: block)
		}
	}
}
