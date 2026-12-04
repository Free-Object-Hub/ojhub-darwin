import UIKit

enum PageNewsComms {
	static func pageNewsComms(_ jId: Int, _ newsId: Int) {
		guard let J = JailRuntime.live(jId) else { return }
		J.link.set("newscomms=\(newsId)")
		J.clearMain()

		let sv = UIScrollView()
		sv.translatesAutoresizingMaskIntoConstraints = false

		let col = UIStackView()
		col.axis = .vertical
		col.spacing = 8
		col.isLayoutMarginsRelativeArrangement = true
		col.layoutMargins = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
		col.translatesAutoresizingMaskIntoConstraints = false
		sv.addSubview(col)

		NSLayoutConstraint.activate([
			col.topAnchor.constraint(equalTo: sv.contentLayoutGuide.topAnchor),
			col.leadingAnchor.constraint(equalTo: sv.frameLayoutGuide.leadingAnchor),
			col.trailingAnchor.constraint(equalTo: sv.frameLayoutGuide.trailingAnchor),
			col.bottomAnchor.constraint(equalTo: sv.contentLayoutGuide.bottomAnchor),
			col.widthAnchor.constraint(equalTo: sv.frameLayoutGuide.widthAnchor)
		])

		let head = UIStackView()
		head.axis = .vertical
		head.spacing = 4

		let composeBox = UIStackView()
		composeBox.axis = .vertical
		composeBox.spacing = 4

		let list = UIStackView()
		list.axis = .vertical
		list.spacing = 0

		let line = UIView()
		line.backgroundColor = Theme.separator
		line.heightAnchor.constraint(equalToConstant: 2).isActive = true
		line.isHidden = true

		let hdr = UILabel()
		hdr.text = "Комментарии"
		hdr.font = .boldSystemFont(ofSize: 18)
		hdr.isHidden = true

		col.addArrangedSubview(head)
		col.addArrangedSubview(line)
		col.addArrangedSubview(hdr)
		col.addArrangedSubview(composeBox)
		col.addArrangedSubview(list)

		guard let helper = J.helperMain else { return }
		helper.addSubview(sv)
		NSLayoutConstraint.activate([
			sv.topAnchor.constraint(equalTo: helper.topAnchor),
			sv.leadingAnchor.constraint(equalTo: helper.leadingAnchor),
			sv.trailingAnchor.constraint(equalTo: helper.trailingAnchor),
			sv.bottomAnchor.constraint(equalTo: helper.bottomAnchor)
		])
		J.setScroller(sv)

		Http.cached(AppState.sData[0] + "newsC" + AppState.php + "?id=\(newsId)") { data in
			guard let live = JailRuntime.live(jId) else { return }
			if !live.link.search().hasPrefix("?newscomms") { return }

			guard let data = data else {
				head.addArrangedSubview(note("network"))
				return
			}
			if data == "[\"NONE\"]" {
				head.addArrangedSubview(note("Новость не найдена"))
				return
			}
			if !data.hasPrefix("{") {
				head.addArrangedSubview(note("proto: \(data)"))
				return
			}
			guard let d = data.data(using: .utf8),
			      let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else {
				head.addArrangedSubview(note("json error"))
				return
			}
			let g = o["gdps"] as? [String: Any]
			let item = g?["n\(newsId)"] as? [Any]
			guard let item = item else {
				head.addArrangedSubview(note("Новость не найдена"))
				return
			}
			Renders.newsFull(live, head, item)
			line.isHidden = false
			hdr.isHidden = false
			compose(live, composeBox, list, newsId)
			let comms = (o["comments"] as? [Any]) ?? []
			Renders.comms(live, list, comms, newsId, 0)
		}
	}

	static func more(_ jId: Int, _ col: UIStackView, _ newsId: Int, _ page: Int) {
		Http.cached(AppState.sData[0] + "fetchComms" + AppState.php + "?id=\(newsId)&type=3&page=\(page)") { data in
			guard let J = JailRuntime.live(jId) else { return }
			if !J.link.search().hasPrefix("?newscomms") { return }

			guard let data = data, data.hasPrefix("[") else {
				col.addArrangedSubview(note(data == nil ? "network" : "proto: \(data!)"))
				return
			}
			guard let d = data.data(using: .utf8),
			      let a = try? JSONSerialization.jsonObject(with: d) as? [Any] else {
				col.addArrangedSubview(note("json error"))
				return
			}
			Renders.comms(J, col, a, newsId, page)
		}
	}

	private static func compose(_ J: JailContext, _ box: UIStackView, _ list: UIStackView, _ newsId: Int) {
		if (AppState.thisUser["isActive"] as? Int) != 1 {
			box.addArrangedSubview(note("Войдите, чтобы комментировать"))
			return
		}
		let et = UITextView()
		et.isScrollEnabled = false
		et.font = .systemFont(ofSize: 16)
		et.layer.borderColor = Theme.separator.cgColor
		et.layer.borderWidth = 1
		et.layer.cornerRadius = 6
		et.heightAnchor.constraint(greaterThanOrEqualToConstant: 60).isActive = true

		let send = UIButton(type: .system)
		send.setTitle("Отправить", for: .normal)

		box.addArrangedSubview(et)
		box.addArrangedSubview(send)

		send.onTap {
			let text = et.text.trimmingCharacters(in: .whitespacesAndNewlines)
			let bytes = text.utf8.count
			guard bytes >= 10 else {
				et.textColor = Theme.red
				return
			}
			et.textColor = Theme.label
			let enc = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? text

			var topId = 0
			if let first = list.arrangedSubviews.first {
				topId = first.tag
			}

			send.isEnabled = false
			Http.go("POST", AppState.sData[1] + "comment" + AppState.php,
					"ide=\(newsId)&type=3&text=\(enc)") { data in
				send.isEnabled = true
				guard let data = data else { return }
				if !data.hasPrefix("[") { return }
				guard let d = data.data(using: .utf8),
				      let a = try? JSONSerialization.jsonObject(with: d) as? [Any] else { return }

				let first = a.first as? [Any]
				let posted = first != nil
					&& ((first?[safe: 3] as? Int) == (AppState.thisUser["ID"] as? Int))
					&& ((first?[safe: 0] as? Int) ?? 0) > topId

				list.arrangedSubviews.forEach { $0.removeFromSuperview() }
				Renders.comms(J, list, a, newsId, 0)
				if posted { et.text = "" }
			}
		}
	}

	private static func note(_ text: String) -> UILabel {
		let t = UILabel()
		t.text = text
		t.numberOfLines = 0
		t.textColor = Theme.secondaryText
		return t
	}
}
