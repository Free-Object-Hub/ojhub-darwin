import UIKit

enum PageNews {
	static func pageNews(_ jId: Int) {
		guard let J = JailRuntime.live(jId) else { return }
		J.link.set("news")
		J.clearMain()

		let sv = UIScrollView()
		sv.translatesAutoresizingMaskIntoConstraints = false

		let col = UIStackView()
		col.axis = .vertical
		col.spacing = 8
		col.translatesAutoresizingMaskIntoConstraints = false
		sv.addSubview(col)

		NSLayoutConstraint.activate([
			col.topAnchor.constraint(equalTo: sv.contentLayoutGuide.topAnchor, constant: 8),
			col.leadingAnchor.constraint(equalTo: sv.frameLayoutGuide.leadingAnchor),
			col.trailingAnchor.constraint(equalTo: sv.frameLayoutGuide.trailingAnchor),
			col.bottomAnchor.constraint(equalTo: sv.contentLayoutGuide.bottomAnchor, constant: -8),
			col.widthAnchor.constraint(equalTo: sv.frameLayoutGuide.widthAnchor)
		])

		guard let helper = J.helperMain else { return }
		helper.addSubview(sv)
		NSLayoutConstraint.activate([
			sv.topAnchor.constraint(equalTo: helper.topAnchor),
			sv.leadingAnchor.constraint(equalTo: helper.leadingAnchor),
			sv.trailingAnchor.constraint(equalTo: helper.trailingAnchor),
			sv.bottomAnchor.constraint(equalTo: helper.bottomAnchor)
		])
		J.setScroller(sv)

		more(jId, col, 0)
	}

	static func more(_ jId: Int, _ col: UIStackView, _ page: Int) {
		Http.cached(AppState.sData[0] + "newsAll" + AppState.php + "?page=\(page)") { data in
			guard let J = JailRuntime.live(jId) else { return }
			if !J.link.search().hasPrefix("?news") { return }
			Renders.news(J, col, data, page)
		}
	}
}
