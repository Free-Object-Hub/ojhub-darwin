import UIKit

/**
 * Map джейлов. Root jId = 0 не особенный: это просто первый lastJid++.
 * Вложенных джейлов нет.
 * Статика держит данные, не View и не VC.
 */
enum JailRuntime {
	private static var jails: [Int: JailContext] = [:]
	private static var lastJid: Int = 0
	private static var activeId: Int = -1
	/** Процесс жив. После убийства статика пустая, и мы читаем Prefs. */
	private static var alive = false

	static func Jexec(_ jId: Int) -> JailContext? {
		return jails[jId]
	}

	static func get(_ jId: Int) -> JailContext? {
		return Jexec(jId)
	}

	/**
	 * Для колбэков из фона: джейл жив И у него есть root (иначе nil).
	 * Только UI-поток.
	 */
	static func live(_ jId: Int) -> JailContext? {
		guard let J = jails[jId], J.root != nil else { return nil }
		return J
	}

	static func activeId() -> Int {
		return activeId
	}

	static func active() -> JailContext? {
		return Jexec(activeId)
	}

	static func count() -> Int {
		return jails.count
	}

	static func list() -> [JailContext] {
		return Array(jails.values)
	}

	static func onViewControllerAppear(_ vc: UIViewController) {
		if !alive {
			restore()
			alive = true
		}
		for J in jails.values {
			J.context = vc
			J.dropViews()
		}
		if jails.isEmpty {
			let id = createJail()
			Jexec(id)?.context = vc
			activeId = id
		}
		activate(activeId)
	}

	static func onViewControllerDisappear(_ vc: UIViewController) {
		for J in jails.values {
			if J.context === vc {
				J.link.onRender = nil
				J.context = nil
				J.dropViews()
			}
		}
	}

	@discardableResult
	static func createJail() -> Int {
		let id = lastJid
		lastJid += 1
		let J = JailContext(id: id)
		J.context = liveContext()
		jails[id] = J
		return id
	}

	/**
	 * Показ = createRoot из данных. Смена джейла сходится сюда.
	 * Предыдущий root выбрасывается.
	 */
	static func activate(_ jId: Int) {
		guard let next = Jexec(jId) else { return }
		if next.root != nil && activeId == jId {
			refreshSwitcher(next.context)
			return
		}
		if activeId != jId {
			Jexec(activeId)?.destroyRoot()
		}
		activeId = jId
		guard let a = next.context else { return }
		if let host = a.view.viewWithTag(Ids.JAIL_HOST), next.root == nil {
			next.createRoot(in: host)
		}
		refreshSwitcher(a)
	}

	/** Последний джейл не уничтожаем: шелу нечего показать. */
	static func destroyJail(_ jId: Int) {
		if jails.count <= 1 { return }
		guard let J = Jexec(jId) else { return }
		let a = J.context ?? liveContext()
		J.destroyRoot()
		J.link._destroy()
		J.context = nil
		jails.removeValue(forKey: jId)
		if activeId == jId {
			activeId = -1
			if let fallback = jails.keys.first {
				let next = Jexec(fallback)
				if next?.context == nil {
					next?.context = a
				}
				activate(fallback)
			}
		} else {
			refreshSwitcher(a)
		}
	}

	/**
	 * Кладёт состояние всех джейлов в пачку.
	 * Перед сериализацией снимаем состояние с живых View (scrollY).
	 */
	static func write(_ b: Prefs.Batch) {
		for J in jails.values {
			J.captureState()
		}
		var root: [String: Any] = [:]
		root["v"] = 1
		root["active"] = activeId
		root["lastJid"] = lastJid
		var arr: [[String: Any]] = []
		for J in jails.values {
			var o: [String: Any] = [:]
			o["id"] = J.id
			o["stack"] = J.link.history()
			o["pos"] = J.link.position()
			o["helperFindData"] = J.helperFindData
			o["cacheFinds"] = J.cacheForDisk()
			o["globalWiki"] = J.globalWiki
			o["guideEditorFrame"] = J.guideEditorFrame
			o["projectsChannel"] = J.projectsChannel
			o["lastUsedProfile"] = J.lastUsedProfile
			o["lastChannel"] = J.lastChannel
			o["headerPhoneSwitcher"] = J.headerPhoneSwitcher
			o["scrollY"] = J.scrollY
			arr.append(o)
		}
		root["jails"] = arr
		if let data = try? JSONSerialization.data(withJSONObject: root),
		   let str = String(data: data, encoding: .utf8) {
			b.set("Jails", str)
		}
	}

	private static func restore() {
		guard let raw = Prefs.get("Jails"), !raw.isEmpty,
		      let data = raw.data(using: .utf8),
		      let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
		      let arr = root["jails"] as? [[String: Any]] else { return }

		var maxId = -1
		for o in arr {
			guard let id = o["id"] as? Int else { continue }
			let J = JailContext(id: id)
			var stack: [String] = []
			if let st = o["stack"] as? [String] {
				stack = st
			}
			J.link.restore(stack, (o["pos"] as? Int) ?? 0)
			J.helperFindData = (o["helperFindData"] as? [Any]) ?? JailContext.defaultFind()
			J.cacheFinds = (o["cacheFinds"] as? [Any]) ?? JailContext.defaultCache()
			J.globalWiki = (o["globalWiki"] as? Int) ?? 0
			J.guideEditorFrame = (o["guideEditorFrame"] as? Int) ?? 0
			J.projectsChannel = (o["projectsChannel"] as? Int) ?? 1
			J.lastUsedProfile = (o["lastUsedProfile"] as? String) ?? ""
			J.lastChannel = (o["lastChannel"] as? Int) ?? 0
			J.headerPhoneSwitcher = (o["headerPhoneSwitcher"] as? Int) ?? 0
			J.scrollY = CGFloat((o["scrollY"] as? Double) ?? 0)
			jails[id] = J
			if id > maxId { maxId = id }
		}
		lastJid = (root["lastJid"] as? Int) ?? (maxId + 1)
		if lastJid <= maxId { lastJid = maxId + 1 }
		activeId = (root["active"] as? Int) ?? -1
		if Jexec(activeId) == nil, let first = jails.keys.first {
			activeId = first
		}
	}

	private static func refreshSwitcher(_ a: UIViewController?) {
		guard let a = a,
		      let bar = a.view.viewWithTag(Ids.SWITCHER) as? UIStackView else { return }
		DesktopSwitcher.rebuild(bar, activeId: activeId)
	}

	private static func liveContext() -> UIViewController? {
		for J in jails.values {
			if let c = J.context { return c }
		}
		return nil
	}
}
