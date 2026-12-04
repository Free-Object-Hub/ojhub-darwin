import Foundation

enum LikesState {
	static var data: [String: Set<Int>] = [
		"p": [], "c": [], "n": [], "g": [], "w": [], "f": [], "v": []
	]
	static var polls: [String: Int] = [:]
	static var chIdToStr: [Int: String] = [:]

	static func setup() {
		let channels = ["p", "c", "n", "c", "c", "c", "n", "g", "w", "f", "c", "v", "c"]
		for (i, ch) in channels.enumerated() {
			chIdToStr[i] = ch
		}
	}

	static func transform(_ ch: Int) -> String {
		if ch == -3 { return "f" }
		if ch == -2 { return "g" }
		if ch == -1 { return "w" }
		if ch >= 0 { return "p" }
		return String(ch)
	}

	static func get(_ ch: String, _ preId: Int) -> Int {
		guard let set = data[ch] else { return 0 }
		let id = abs(preId)
		if set.contains(id) { return 1 }
		if set.contains(-id) { return -1 }
		return 0
	}

	static func get(_ ch: Int, _ preId: Int) -> Int {
		return get(transform(ch), preId)
	}

	static func likeAdd(_ ch: String, _ preId: Int) {
		guard var set = data[ch] else { return }
		let id = abs(preId)
		set.remove(id)
		set.insert(-id)
		data[ch] = set
	}

	static func dislAdd(_ ch: String, _ preId: Int) {
		guard var set = data[ch] else { return }
		let id = abs(preId)
		set.remove(-id)
		set.insert(id)
		data[ch] = set
	}

	static func remove(_ ch: String, _ preId: Int) {
		guard var set = data[ch] else { return }
		let id = abs(preId)
		set.remove(id)
		set.remove(-id)
		data[ch] = set
	}

	static func push(_ channel: String, _ ids: [Int]?) {
		guard data[channel] != nil else { return }
		var set = Set<Int>()
		if let ids = ids {
			for id in ids { set.insert(id) }
		}
		data[channel] = set
	}

	static func pollMine(_ id: Int) -> Int {
		return polls["n\(id)"] ?? 0
	}

	static func pollSetMine(_ id: Int, _ mask: Int) {
		let key = "n\(id)"
		if mask != 0 {
			polls[key] = mask
		} else {
			polls.removeValue(forKey: key)
		}
	}

	static func load(_ parsed: [String: Any]?) {
		guard let parsed = parsed else { return }
		for (key, value) in parsed {
			if key == "polls" {
				if let p = value as? [String: Any] {
					for (pollKey, v) in p {
						if let m = v as? Int {
							polls[pollKey] = m
						}
					}
				}
				continue
			}
			if let ids = value as? [Int] {
				push(key, ids)
			} else if let ids = value as? [Any] {
				push(key, ids.compactMap { $0 as? Int })
			}
		}
	}

	static func initLikes() {
		if AppState.token.isEmpty { return }
		Http.cached(AppState.sData[2] + "likesT" + AppState.php) { data in
			guard let data = data, !data.isEmpty, data.first == "{" else { return }
			polls.removeAll()
			if let d = data.data(using: .utf8),
			   let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any] {
				load(obj)
			}
		}
	}

	static func checker(_ ch: Int, _ preId: Int, _ type: Int) {
		guard let channel = chIdToStr[ch], var set = data[channel] else { return }
		let id = abs(preId)
		if set.contains(id) || set.contains(-id) {
			remove(channel, id)
			return
		}
		if type == 1 {
			dislAdd(channel, id)
		} else {
			likeAdd(channel, id)
		}
	}

	static func clearAll() {
		polls.removeAll()
		for k in data.keys {
			data[k] = []
		}
	}
}
