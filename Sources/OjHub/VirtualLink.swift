import Foundation

/**
 * Роутер одного джейла. Порт createVirtualLink из nhConfig.js 0.99_BETA1
 * и API _.link из newHelper.js (compile / search / set / add / remove / get).
 *
 * История своя, location и History API не трогаем.
 * _i == true глушит push в set(): так страница, которую только что
 * открыли через get(), не пишет себя в историю второй раз.
 */
final class VirtualLink {

	typealias Call = (Any?) -> Void
	typealias Cmd = (String?) -> Void
	typealias Render = (VirtualLink) -> Void

	var defTitle: String = ""
	/// Последний title, который страница отдала в set().
	var title: String = ""

	/**
	 * Как actions в GHE: значение — либо Call, либо вложенный словарь.
	 * Вложенный объект в JS пишется ключом с хвостом "/": "news/".
	 * Динамический сегмент — ключ с ":".
	 */
	var actions: [String: Any] = [:]
	var commands: [String: Cmd] = [:]
	var basePage: () -> Void = {}

	/// Блокировка push. Публичная, как J.link._i в клиенте.
	var _i: Bool = true

	var onRender: Render?

	private var _cmd: [String] = []
	private var _stack: [String] = ["?"]
	private var _pos: Int = 0
	private var _inited: Bool = false

	func compile() -> [String] {
		return compile(search())
	}

	/// Срез после '?'. Пустая строка даёт [""], как "".split('&') в JS.
	func compile(_ e: String?) -> [String] {
		var e = e ?? ""
		if e.hasPrefix("?") { e = String(e.dropFirst()) }
		if e.isEmpty { return [""] }
		return e.components(separatedBy: "&")
	}

	func search() -> String {
		if _stack.isEmpty || _pos < 0 || _pos >= _stack.count { return "?" }
		return _stack[_pos]
	}

	func history() -> [String] {
		return _stack
	}

	func position() -> Int {
		return _pos
	}

	func _init(_ addr: String?) {
		if _inited { return }
		_inited = true
		if _stack.isEmpty { _stack.append("?") }
		if let addr = addr {
			var a = addr
			if !a.hasPrefix("?") { a = "?" + a }
			_stack[0] = a
		}
		_render()
	}

	/// Поднять историю из Prefs. get() после этого не пушит текущую страницу.
	func restore(_ stack: [String]?, _ pos: Int) {
		var next: [String] = []
		if let stack = stack {
			for s in stack {
				var ss = s.isEmpty ? "?" : s
				if !ss.hasPrefix("?") { ss = "?" + ss }
				next.append(ss)
			}
		}
		if next.isEmpty { next.append("?") }
		var p = pos
		if p < 0 || p >= next.count { p = next.count - 1 }
		_stack = next
		_pos = p
		_inited = true
		_i = true
		_cmd.removeAll()
		_render()
	}

	func set(_ page: String?) {
		set(page, defTitle)
	}

	func set(_ page: String?, _ title: String?) {
		if let title = title { self.title = title }
		if !_i {
			var link = compile()
			link[0] = page ?? ""
			var cut = Array(_stack[0..._pos])
			cut.append(join(link))
			_stack = cut
			_pos += 1
			_render()
		}
		_i = false
	}

	func add(_ cmd: String?) {
		guard let cmd = cmd else { return }
		var link = compile()
		if indexOf(link, cmd) >= 0 { return }
		link.append(cmd)
		_cmd.append(cmd)
		_stack[_pos] = join(link)
		_render()
	}

	func remove(_ cmd: String) {
		var link = compile()
		let idx = indexOf(link, cmd)
		if idx < 0 { return }
		link.remove(at: idx)
		if let ci = _cmd.index(of: cmd) {
			_cmd.remove(at: ci)
		}
		_stack[_pos] = join(link)
		_render()
	}

	/// Системная Назад. false — истории нет.
	@discardableResult
	func back() -> Bool {
		if _pos <= 0 { return false }
		_goto(_pos - 1)
		return true
	}

	@discardableResult
	func forward() -> Bool {
		if _pos >= _stack.count - 1 { return false }
		_goto(_pos + 1)
		return true
	}

	private func _goto(_ pos: Int) {
		_pos = pos
		_i = true
		_render()
		do {
			try get()
		} catch {
			print("ojhub: goto \(search()) failed \(error)")
		}
	}

	func get() throws {
		_init(nil)
		let links = compile()
		let first = links.first ?? ""
		let eq = first.index(of: Character("="))
		let firstKey: String
		var firstValue: Any?
		if let eq = eq {
			firstKey = String(first[..<eq])
			firstValue = String(first[first.index(after: eq)...])
		} else {
			firstKey = first
			firstValue = nil
		}
		var cmdParts: [String] = []
		if links.count > 1 {
			cmdParts = Array(links[1...])
		}

		do {
			if !firstKey.contains("/") {
				guard let main = actions[firstKey] as? Call else {
					throw NSError(domain: "VirtualLink", code: 1, userInfo: [NSLocalizedDescriptionKey: "no action '\(firstKey)'"])
				}
				main(firstValue)
			} else {
				try dispatchNested(firstKey, firstValue)
			}
		} catch {
			basePage()
			throw error
		}

		// Снимок команд.
		_cmd.removeAll()
		var snapshot: [String] = []
		for c in cmdParts {
			if !c.isEmpty {
				_cmd.append(c)
				snapshot.append(c)
			}
		}
		for cmdPre in snapshot {
			let e2 = cmdPre.index(of: Character("="))
			let key: String
			let val: String?
			if let e2 = e2 {
				key = String(cmdPre[..<e2])
				val = String(cmdPre[cmdPre.index(after: e2)...])
			} else {
				key = cmdPre
				val = nil
			}
			if let cmd = commands[key] {
				cmd(val)
			} else {
				print("ojhub: command '\(key)' doesn't exist")
			}
		}
	}

	private func dispatchNested(_ firstKey: String, _ firstValue: Any?) throws {
		let route = firstKey.components(separatedBy: "/")
		var dir: Any = actions
		var dynamic: [String] = []
		var currentValue = firstValue

		for pointRaw in route {
			var point = pointRaw
			guard let map = dir as? [String: Any] else {
				throw NSError(domain: "VirtualLink", code: 2, userInfo: [NSLocalizedDescriptionKey: "bad nest at '\(point)'"])
			}
			if let dynKey = findDyn(map) {
				dynamic.append(point)
				point = dynKey
				if point.hasSuffix("/") {
					point = String(point.dropLast())
				}
			}
			if let kDir = map[point + "/"] {
				dir = kDir
			} else {
				if !dynamic.isEmpty {
					currentValue = dynamic
				}
				guard let fn = map[point] as? Call else {
					throw NSError(domain: "VirtualLink", code: 3, userInfo: [NSLocalizedDescriptionKey: "no action '\(point)'"])
				}
				fn(currentValue)
				return
			}
		}
	}

	private func findDyn(_ map: [String: Any]) -> String? {
		for key in map.keys {
			if key.hasPrefix(":") { return key }
		}
		return nil
	}

	/// Как в вебе: снять слушателей.
	func _destroy() {
		actions.removeAll()
		commands.removeAll()
		basePage = {}
		_stack.removeAll()
		_cmd.removeAll()
		onRender = nil
		_inited = false
	}

	func _render() {
		onRender?(self)
	}

	private func join(_ link: [String]) -> String {
		var sb = "?"
		for (i, part) in link.enumerated() {
			if i > 0 { sb += "&" }
			sb += part
		}
		return sb
	}

	private func indexOf(_ link: [String], _ cmd: String) -> Int {
		return link.index(of: cmd) ?? -1
	}
}
