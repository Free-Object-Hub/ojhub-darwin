import Foundation

/**
 * Сеть. Страницы зовут только Http.go / Http.cached: запрос в фоне, ответ
 * сырой строкой в UI-поток. Разбор ответа и коды вроде "-4" пишутся прямо в done().
 */
enum Http {
	static var defaultHeaders: [String: String] = [:]
	static let CONNECT_MS: TimeInterval = 15
	static let READ_MS: TimeInterval = 20

	/// Content-Type для POST с телом формы.
	static let URLENC: [String: String] = [
		"Content-Type": "application/x-www-form-urlencoded"
	]

	typealias Done = (String?) -> Void

	// ---- Кеш GET-ответов. Только UI-поток. ----
	static let CACHE_MS: TimeInterval = 60
	private struct Hit {
		let body: String
		let t: Date
	}
	private static var cache: [String: Hit] = [:]
	private static let cacheOrder = NSMutableArray() // simple LRU

	static func dropCache() {
		cache.removeAll()
		cacheOrder.removeAllObjects()
	}

	/**
	 * GET с кешем. Тот же контракт, что у go: done в UI-потоке, nil — сеть упала.
	 * В кеш кладётся только JSON ("[" или "{").
	 */
	static func cached(_ url: String, _ d: @escaping Done) {
		if let h = cache[url], Date().timeIntervalSince(h.t) < CACHE_MS {
			Exec.ui {
				d(h.body)
			}
			return
		}
		go("GET", url, nil) { data in
			if let data = data, data.hasPrefix("[") || data.hasPrefix("{") {
				cache[url] = Hit(body: data, t: Date())
				// primitive LRU
				cacheOrder.remove(url)
				cacheOrder.add(url)
				while cacheOrder.count > 32 {
					if let oldest = cacheOrder.firstObject as? String {
						cache.removeValue(forKey: oldest)
						cacheOrder.removeObject(at: 0)
					}
				}
			}
			d(data)
		}
	}

	static func go(_ method: String, _ url: String, _ body: String?, _ d: @escaping Done) {
		if method != "GET" {
			dropCache()
		}

		Exec.net {
			var result: String? = nil
			print("ojhub: HTTP \(method) \(url)")
			do {
				result = try req(method, url, body, body == nil ? nil : URLENC)
			} catch {
				print("ojhub: \(method) \(url) failed \(error)")
			}
			let data = result
			Exec.ui {
				print("ojhub: HTTP \(method) \(url) done with \(data ?? "nil")")
				d(data)
			}
		}
	}

	static func req(_ method: String, _ urlStr: String, _ body: String?, _ headers: [String: String]?) throws -> String {
		if Thread.isMainThread {
			fatalError("Http on UI thread")
		}

		guard let url = URL(string: urlStr) else {
			throw NSError(domain: "Http", code: 1, userInfo: [NSLocalizedDescriptionKey: "bad url"])
		}

		var request = URLRequest(url: url, timeoutInterval: CONNECT_MS)
		request.httpMethod = method
		request.timeoutInterval = READ_MS

		var all: [String: String] = [:]
		if Api.isOurs(urlStr) {
			all.merge(defaultHeaders) { _, new in new }
		}
		if let headers = headers {
			all.merge(headers) { _, new in new }
		}
		for (k, v) in all {
			request.setValue(v, forHTTPHeaderField: k)
		}

		if let body = body {
			request.httpBody = body.data(using: .utf8)
		}

		let semaphore = DispatchSemaphore(value: 0)
		var resultData: Data?
		var resultError: Error?
		var statusCode = 0

		let task = URLSession.shared.dataTask(with: request) { data, response, error in
			resultData = data
			resultError = error
			if let http = response as? HTTPURLResponse {
				statusCode = http.statusCode
			}
			semaphore.signal()
		}
		task.resume()
		_ = semaphore.wait(timeout: .now() + READ_MS + CONNECT_MS + 5)

		if let error = resultError {
			throw error
		}
		guard let data = resultData else {
			throw NSError(domain: "Http", code: 2, userInfo: [NSLocalizedDescriptionKey: "no data"])
		}
		let text = String(data: data, encoding: .utf8) ?? ""
		if statusCode < 200 || statusCode >= 300 {
			let snippet = text.count > 500 ? String(text.prefix(500)) : text
			throw NSError(domain: "Http", code: statusCode, userInfo: [NSLocalizedDescriptionKey: "\(statusCode) \(snippet)"])
		}
		return text
	}
}
