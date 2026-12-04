import Foundation

/// Адрес сервера и версия протокола. Пути (sData) лежат в AppState.
enum Api {
	static let URL_BUILD = 133
	static let ORIGIN = "https://objecthub.xyz"

	/// Наш ли это сервер. user-token уходит только на него.
	static func isOurs(_ url: String?) -> Bool {
		guard let url = url else { return false }
		return url == ORIGIN || url.hasPrefix(ORIGIN + "/")
	}
}
