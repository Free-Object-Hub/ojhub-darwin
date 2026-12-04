import UIKit

/**
 * Данные одного джейла. root есть только пока джейл активен.
 * Поворот, смена языка и возврат на джейл — один и тот же createRoot.
 * context — UIViewController, его обновляет JailRuntime и обнуляет в deinit.
 */
final class JailContext {
	let id: Int
	weak var context: UIViewController?
	var root: UIView?
	/// Куда страницы монтируют содержимое. Аналог J.helperMain.
	var helperMain: UIView?
	let link: VirtualLink

	/// [method, tags, platforms, channel, custom]. Как helperFindData в createJail.
	var helperFindData: [Any] = JailContext.defaultFind()
	/// [channel, cache, query, page]. Тело cache в Prefs не пишем.
	var cacheFinds: [Any] = JailContext.defaultCache()
	var globalWiki: Int = 0
	var guideEditorFrame: Int = 0
	var projectsChannel: Int = 1
	/**
	 * В вебе стартует строкой "getShow(jId,117)". Пока страниц нет — пусто.
	 */
	var lastUsedProfile: String = ""
	var lastChannel: Int = 0
	var headerPhoneSwitcher: Int = 0
	var scrollY: CGFloat = 0
	/**
	 * Вертикально прокручиваемый View текущей страницы (UIScrollView).
	 * Страница регистрирует его через setScroller.
	 */
	weak var scroller: UIScrollView?
	private var scrollPending = false

	init(id: Int) {
		self.id = id
		self.link = VirtualLink()
		self.helperFindData = JailContext.defaultFind()
		self.cacheFinds = JailContext.defaultCache()
		JailContext.bind(self)
		self.link._init("?")
	}

	func findViewById(_ viewId: Int) -> UIView? {
		return root?.viewWithTag(viewId)
	}

	/// Аналог J.q / J.id
	func q(_ viewId: Int) -> UIView? {
		return findViewById(viewId)
	}

	/**
	 * Контракт страниц: createRoot зовёт link.get(), то есть функцию страницы,
	 * при КАЖДОМ показе (смена стола, поворот, новая Activity). Страница
	 * обязана рисовать из данных джейла и идти в сеть только если данных нет.
	 */
	func createRoot(in host: UIView) {
		destroyRoot()
		guard context != nil else { return }
		scrollPending = scrollY > 0

		let hm = UIView()
		hm.translatesAutoresizingMaskIntoConstraints = false
		helperMain = hm
		root = hm
		host.addSubview(hm)
		NSLayoutConstraint.activate([
			hm.topAnchor.constraint(equalTo: host.topAnchor),
			hm.leadingAnchor.constraint(equalTo: host.leadingAnchor),
			hm.trailingAnchor.constraint(equalTo: host.trailingAnchor),
			hm.bottomAnchor.constraint(equalTo: host.bottomAnchor)
		])

		let selfRef = self
		link.onRender = { [weak selfRef] _ in
			guard let selfRef = selfRef, selfRef.root != nil else { return }
			selfRef.paintSubtitle()
		}
		link._render()

		// _i true: страница внутри get() не пушит адрес, он уже в стеке.
		link._i = true
		do {
			try link.get()
		} catch {
			print("ojhub: link.get j\(id) \(link.search()) \(error)")
		}
	}

	func destroyRoot() {
		captureState() // до того, как View уйдут
		link.onRender = nil
		clearSubtitle()
		let dead = root
		dropViews()
		dead?.removeFromSuperview()
	}

	/// Снять ссылки на View.
	func dropViews() {
		root = nil
		helperMain = nil
		scroller = nil
	}

	/// Снять состояние с живых View в поля данных.
	func captureState() {
		if root != nil, let scroller = scroller {
			scrollY = scroller.contentOffset.y
		}
	}

	/**
	 * Страница отдаёт свой скроллер. Сохранённая позиция применяется один раз
	 * после createRoot. Новая страница по навигации начинается с нуля.
	 */
	func setScroller(_ v: UIScrollView?) {
		scroller = v
		guard let v = v else { return }
		if scrollPending {
			scrollPending = false
			let y = scrollY
			DispatchQueue.main.async {
				if self.scroller === v {
					v.setContentOffset(CGPoint(x: 0, y: y), animated: false)
				}
			}
		} else {
			scrollY = 0
		}
	}

	/// Адрес джейла — subtitle navigationItem.
	private func paintSubtitle() {
		guard let vc = context else { return }
		let addr = link.search()
		if addr == "?" || addr.isEmpty {
			vc.navigationItem.prompt = nil
		} else {
			vc.navigationItem.prompt = addr
		}
	}

	private func clearSubtitle() {
		context?.navigationItem.prompt = nil
	}

	private static func bind(_ J: JailContext) {
		J.link.defTitle = "OjHub UIKit"
		J.link.basePage = { [weak J] in
			guard let J = J else { return }
			J.link.set("")
			J.clearMain()
			PageMain.pageMain(J.id)
		}

		J.link.actions[""] = { (_: Any?) in
			PageMain.pageMain(J.id)
		} as VirtualLink.Call

		J.link.actions["news"] = { (_: Any?) in
			PageNews.pageNews(J.id)
		} as VirtualLink.Call

		J.link.actions["login"] = { (_: Any?) in
			PageLogin.pageLogin(J.id)
		} as VirtualLink.Call

		J.link.actions["profile"] = { (_: Any?) in
			PageMyProfile.pageMyProfile(J.id)
		} as VirtualLink.Call

		J.link.actions["newscomms"] = { (value: Any?) in
			var id = 0
			if let s = value as? String, let n = Int(s) {
				id = n
			} else if let n = value as? Int {
				id = n
			}
			PageNewsComms.pageNewsComms(J.id, id)
		} as VirtualLink.Call
	}

	func clearMain() {
		helperMain?.subviews.forEach { $0.removeFromSuperview() }
	}

	static func defaultFind() -> [Any] {
		return [0, [Any](), [Any](), 1, ""]
	}

	static func defaultCache() -> [Any] {
		return [1, "", "", 1]
	}

	/// Канал, строка поиска и страница. Слот кэша пустой.
	func cacheForDisk() -> [Any] {
		let src = cacheFinds.isEmpty ? JailContext.defaultCache() : cacheFinds
		let channel = (src[0] as? Int) ?? 1
		let query = (src.count > 2 ? src[2] as? String : nil) ?? ""
		let page = (src.count > 3 ? src[3] as? Int : nil) ?? 1
		return [channel, "", query, page]
	}
}
