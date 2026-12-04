import UIKit

/**
 * Рендер-логика, вынесенная из PageNews.more().
 * Состояние не держит: всё приходит аргументами.
 */
enum Renders {
	static func news(_ J: JailContext, _ col: UIStackView, _ data: String?, _ page: Int) {
		guard let data = data else {
			col.addArrangedSubview(label("network"))
			return
		}
		if !data.hasPrefix("[") {
			col.addArrangedSubview(label("proto: \(data)"))
			return
		}
		guard let d = data.data(using: .utf8),
		      let a = try? JSONSerialization.jsonObject(with: d) as? [Any] else {
			col.addArrangedSubview(label("json error"))
			return
		}

		let n = min(a.count, 10)
		for i in 0..<n {
			guard let item = a[i] as? [Any] else { continue }

			let row = UIStackView()
			row.axis = .vertical
			row.spacing = 4
			row.isLayoutMarginsRelativeArrangement = true
			row.layoutMargins = UIEdgeInsets(top: 6, left: 8, bottom: 6, right: 8)

			let title = UILabel()
			title.font = .systemFont(ofSize: 18, weight: .medium)
			title.numberOfLines = 0
			title.text = (item[safe: 1] as? String) ?? ""

			let text = UILabel()
			text.numberOfLines = 0
			text.text = (item[safe: 2] as? String) ?? ""

			let line = UIStackView()
			line.axis = .horizontal
			line.spacing = 8
			line.alignment = .top

			let av = UIImageView()
			av.contentMode = .scaleAspectFill
			av.clipsToBounds = true
			av.backgroundColor = Theme.fillGray
			av.translatesAutoresizingMaskIntoConstraints = false
			av.widthAnchor.constraint(equalToConstant: 48).isActive = true
			av.heightAnchor.constraint(equalToConstant: 48).isActive = true
			ImageLoader.load(av, item[safe: 11] as? String, 48)

			let texts = UIStackView()
			texts.axis = .vertical
			texts.spacing = 2
			texts.addArrangedSubview(title)
			texts.addArrangedSubview(text)

			line.addArrangedSubview(av)
			line.addArrangedSubview(texts)
			row.addArrangedSubview(line)
			col.addArrangedSubview(row)

			let newsId = (item[safe: 0] as? Int) ?? 0
			let st = item[safe: 8] as? [Any]
			let commCount = (st?[safe: 2] as? Int) ?? 0

			let cb = UIButton(type: .system)
			cb.setTitle("Комментарии (\(commCount))", for: .normal)
			cb.onTap {
				PageNewsComms.pageNewsComms(J.id, newsId)
		}
			row.addArrangedSubview(cb)

			if let poll = item[safe: 12] as? [Any], poll.count > 1 {
				let pollBox = UIStackView()
				pollBox.axis = .vertical
				pollBox.spacing = 4
				pollBox.isLayoutMarginsRelativeArrangement = true
				pollBox.layoutMargins = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
				Poll.render(J, pollBox, newsId, poll)
				row.addArrangedSubview(pollBox)
			}
		}

		if a.count > 10 {
			let b = UIButton(type: .system)
			b.setTitle("показать больше", for: .normal)
			b.onTap { [weak b] in
				b?.removeFromSuperview()
				PageNews.more(J.id, col, page + 1)
		}
			col.addArrangedSubview(b)
		}
	}

	static func timeAgo(_ ts: Int64) -> String {
		var d = Int64(Date().timeIntervalSince1970) - ts
		if d < 0 { d = 0 }
		if d < 60 { return "\(d) сек. назад" }
		if d < 3600 { return "\(d / 60) мин. \(d % 60) сек. назад" }
		if d < 86400 { return "\(d / 3600) ч. \(d % 3600 / 60) мин. назад" }
		if d < 604800 { return "\(d / 86400) дн. \(d % 86400 / 3600) ч. назад" }
		if d < 2592000 { return "\(d / 604800) нед. \(d % 604800 / 86400) дн. назад" }
		if d < 31536000 { return "\(d / 2592000) мес. \(d % 2592000 / 604800) нед. назад" }
		return "больше года назад"
	}

	static func likeBar(_ J: JailContext, _ box: UIStackView, _ id: Int,
						_ likes: Int, _ disls: Int, _ sendType: Int, _ stateCh: Int) {
		box.arrangedSubviews.forEach { $0.removeFromSuperview() }
		box.axis = .horizontal
		box.spacing = 8

		let ch = LikesState.chIdToStr[stateCh]
		let mine = ch == nil ? 0 : LikesState.get(ch!, id)

		let l = UIButton(type: .system)
		l.setTitle("+ \(likes)", for: .normal)
		if mine == -1 { l.setTitleColor(Theme.green, for: .normal) }
		l.onTap {
			vote(J, box, id, sendType, stateCh, 0)
		}

		let d = UIButton(type: .system)
		d.setTitle("- \(disls)", for: .normal)
		if mine == 1 { d.setTitleColor(Theme.red, for: .normal) }
		d.onTap {
			vote(J, box, id, sendType, stateCh, 1)
		}

		box.addArrangedSubview(l)
		box.addArrangedSubview(d)
	}

	private static func vote(_ J: JailContext, _ box: UIStackView, _ id: Int,
							 _ sendType: Int, _ stateCh: Int, _ dislike: Int) {
		guard J.context != nil else { return }
		guard (AppState.thisUser["isActive"] as? Int) == 1 else { return }
		let mounted = J.context
		let path = dislike == 1 ? "dislike" : "like"
		Http.go("POST", AppState.sData[1] + path + AppState.php,
				"ide=\(id)&type=\(sendType)") { data in
			guard let data = data, data.hasPrefix("[") else { return }
			guard let d = data.data(using: .utf8),
			      let r = try? JSONSerialization.jsonObject(with: d) as? [Any] else { return }
			LikesState.checker(stateCh, id, dislike)
			guard J.context === mounted else { return }
			likeBar(J, box, id, (r[safe: 0] as? Int) ?? 0, (r[safe: 1] as? Int) ?? 0, sendType, stateCh)
		}
	}

	static func newsFull(_ J: JailContext, _ box: UIStackView, _ item: [Any]) {
		let newsId = (item[safe: 0] as? Int) ?? 0

		let title = UILabel()
		title.font = .boldSystemFont(ofSize: 20)
		title.numberOfLines = 0
		title.text = (item[safe: 1] as? String) ?? ""

		let who = UILabel()
		who.font = .systemFont(ofSize: 12)
		who.textColor = Theme.secondaryText
		let author = (item[safe: 6] as? String) ?? ""
		let date = (item[safe: 4] as? String) ?? ""
		let ts = (item[safe: 7] as? Int64) ?? Int64((item[safe: 7] as? Int) ?? 0)
		who.text = "\(author) - \(date), \(timeAgo(ts))"

		let line = UIStackView()
		line.axis = .horizontal
		line.spacing = 8
		line.alignment = .top

		let av = UIImageView()
		av.contentMode = .scaleAspectFill
		av.clipsToBounds = true
		av.backgroundColor = Theme.fillGray
		av.translatesAutoresizingMaskIntoConstraints = false
		av.widthAnchor.constraint(equalToConstant: 48).isActive = true
		av.heightAnchor.constraint(equalToConstant: 48).isActive = true
		ImageLoader.load(av, item[safe: 11] as? String, 48)

		let texts = UIStackView()
		texts.axis = .vertical
		texts.addArrangedSubview(title)
		texts.addArrangedSubview(who)
		line.addArrangedSubview(av)
		line.addArrangedSubview(texts)

		let text = UILabel()
		text.numberOfLines = 0
		text.text = (item[safe: 2] as? String) ?? ""

		box.addArrangedSubview(line)
		box.addArrangedSubview(text)

		if let poll = item[safe: 12] as? [Any], poll.count > 1 {
			let pollBox = UIStackView()
			pollBox.axis = .vertical
			pollBox.spacing = 4
			Poll.render(J, pollBox, newsId, poll)
			box.addArrangedSubview(pollBox)
		}

		let st = item[safe: 8] as? [Any]
		let bar = UIStackView()
		box.addArrangedSubview(bar)
		likeBar(J, bar, newsId, (st?[safe: 0] as? Int) ?? 0, (st?[safe: 1] as? Int) ?? 0, 2, 2)
	}

	static func comms(_ J: JailContext, _ col: UIStackView, _ a: [Any], _ newsId: Int, _ page: Int) {
		let n = min(a.count, 10)
		var shown = 0

		for i in 0..<n {
			guard let item = a[i] as? [Any] else { continue }
			let id = (item[safe: 0] as? Int) ?? 0

			let row = UIStackView()
			row.axis = .vertical
			row.spacing = 4
			row.isLayoutMarginsRelativeArrangement = true
			row.layoutMargins = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
			row.tag = id

			let name = UILabel()
			name.font = .boldSystemFont(ofSize: 16)
			name.text = (item[safe: 1] as? String) ?? ""

			let when = UILabel()
			when.font = .systemFont(ofSize: 12)
			when.textColor = Theme.secondaryText
			let ts = (item[safe: 6] as? Int64) ?? Int64((item[safe: 6] as? Int) ?? 0)
			when.text = timeAgo(ts)

			let text = UILabel()
			text.numberOfLines = 0
			text.text = (item[safe: 2] as? String) ?? ""

			let st = item[safe: 5] as? [Any]
			let bar = UIStackView()
			likeBar(J, bar, id, (st?[safe: 0] as? Int) ?? 0, (st?[safe: 1] as? Int) ?? 0, 5, 5)

			row.addArrangedSubview(name)
			row.addArrangedSubview(when)
			row.addArrangedSubview(text)
			row.addArrangedSubview(bar)
			col.addArrangedSubview(row)

			let sep = UIView()
			sep.backgroundColor = Theme.separator
			sep.heightAnchor.constraint(equalToConstant: 1).isActive = true
			col.addArrangedSubview(sep)
			shown += 1
		}

		if shown == 0 && page == 0 {
			let t = UILabel()
			t.text = "Комментариев пока нет"
			//t.isLayoutMarginsRelativeArrangement = true
			col.addArrangedSubview(t)
			return
		}

		if a.count > 10 {
			let b = UIButton(type: .system)
			b.setTitle("показать больше", for: .normal)
			b.onTap { [weak b] in
				b?.removeFromSuperview()
				PageNewsComms.more(J.id, col, newsId, page + 1)
		}
			col.addArrangedSubview(b)
		}
	}

	private static func label(_ text: String) -> UILabel {
		let t = UILabel()
		t.text = text
		t.numberOfLines = 0
		return t
	}
}
