import UIKit

/**
 * Лайк/дизлайк. sendType - type для send/like (новость 2, коммент новости 5),
 * stateCh - индекс в LikesState.chIdToStr (новость 2 -> "n", коммент 5 -> "c").
 * bar() возвращает готовый бар, кладёт его вызывающий.
 */
enum Likes {
	static func bar(_ J: JailContext, _ id: Int, _ likes: Int, _ disls: Int,
					_ sendType: Int, _ stateCh: Int) -> UIStackView {
		let bar = UIStackView()
		bar.axis = .horizontal
		bar.spacing = 8

		let l = UIButton(type: .system)
		let d = UIButton(type: .system)
		paint(l, d, id, likes, disls, stateCh)

		// weak: closure лежит в associated object кнопки, иначе цикл
		l.onTap { [weak l, weak d] in
			guard let l = l, let d = d else { return }
			vote(J, l, d, id, sendType, stateCh, 0)
		}
		d.onTap { [weak l, weak d] in
			guard let l = l, let d = d else { return }
			vote(J, l, d, id, sendType, stateCh, 1)
		}

		bar.addArrangedSubview(l)
		bar.addArrangedSubview(d)
		return bar
	}

	/// Тексты и цвета по счётчикам и по LikesState (-1 лайк, 1 дизлайк).
	private static func paint(_ l: UIButton, _ d: UIButton, _ id: Int,
							  _ likes: Int, _ disls: Int, _ stateCh: Int) {
		let ch = LikesState.chIdToStr[stateCh]
		let mine = ch == nil ? 0 : LikesState.get(ch!, id)

		l.setTitle("+ \(likes)", for: .normal)
		d.setTitle("- \(disls)", for: .normal)
		l.setTitleColor(mine == -1 ? Theme.green : nil, for: .normal)
		d.setTitleColor(mine == 1 ? Theme.red : nil, for: .normal)
	}

	/// POST send/like|dislike. Сервер сам переключает: стоит любая отметка - снимает.
	private static func vote(_ J: JailContext, _ l: UIButton, _ d: UIButton, _ id: Int,
							 _ sendType: Int, _ stateCh: Int, _ dislike: Int) {
		guard J.context != nil else { return }
		guard (AppState.thisUser["isActive"] as? Int) == 1 else { return }
		let mounted = J.context
		let path = dislike == 1 ? "dislike" : "like"
		Http.go("POST", AppState.sData[1] + path + AppState.php,
				"ide=\(id)&type=\(sendType)") { [weak l, weak d] data in
			guard let data = data, data.hasPrefix("[") else { return } // "Access denied" и прочее - молчим
			guard let raw = data.data(using: .utf8),
			      let r = try? JSONSerialization.jsonObject(with: raw) as? [Any] else { return }
			LikesState.checker(stateCh, id, dislike) // состояние глобальное, обновляем всегда
			guard J.context === mounted, let l = l, let d = d else { return }
			paint(l, d, id, (r[safe: 0] as? Int) ?? 0, (r[safe: 1] as? Int) ?? 0, stateCh)
		}
	}
}
