import UIKit

/**
 * Опрос под новостью. Порт pollRender/pollSubmit.
 * Маска голоса в LikesState.polls.
 * Отправка: POST sData[0]+"polls/vote"+php, тело newsId=..&mask=..
 */
enum Poll {
	static func render(_ J: JailContext, _ box: UIStackView, _ newsId: Int, _ poll: [Any]) {
		box.arrangedSubviews.forEach { $0.removeFromSuperview() }
		guard poll.count >= 2,
		      let cfg = poll[0] as? [String: Any] else { return }

		let multi: Bool = {
			if let b = cfg["m"] as? Bool { return b }
			if let i = cfg["m"] as? Int { return i == 1 }
			return false
		}()
		let closed: Bool = {
			if let b = cfg["c"] as? Bool { return b }
			if let i = cfg["c"] as? Int { return i == 1 }
			return false
		}()
		let res = cfg["r"] as? [Any]
		let mask = LikesState.pollMine(newsId)
		let isActive = (AppState.thisUser["isActive"] as? Int) == 1
		let canVote = !closed && isActive
		let showRes = res != nil && (mask != 0 || closed)

		var total = 0
		if showRes, let res = res {
			for v in res {
				total += (v as? Int) ?? 0
			}
		}

		let title = UILabel()
		title.text = "Опрос"
		title.font = .boldSystemFont(ofSize: 16)
		box.addArrangedSubview(title)

		// multi: collect toggles
		var checks: [UIButton?] = multi ? Array(repeating: nil, count: poll.count - 1) : []
		// single: selected index
		var selectedSingle: Int? = nil
		let radioStack = UIStackView()
		radioStack.axis = .vertical
		radioStack.spacing = 4

		for i in 1..<poll.count {
			let optIdx = i - 1
			let opt = (poll[i] as? String) ?? ""
			let mine = ((mask >> optIdx) & 1) != 0

			if canVote && multi {
				let cb = makeToggle(opt, selected: mine)
				cb.tag = optIdx
				checks[optIdx] = cb
				box.addArrangedSubview(cb)
			} else if canVote && !multi {
				let rb = makeToggle(opt, selected: mine)
				rb.tag = optIdx
				if mine { selectedSingle = optIdx }
				rb.onTap { [weak rb] in
					guard let rb = rb else { return }
					for v in radioStack.arrangedSubviews {
						if let b = v as? UIButton, b !== rb {
							b.isSelected = false
						}
					}
					rb.isSelected = true
					submit(J, box, newsId, poll, 1 << rb.tag)
				}
				radioStack.addArrangedSubview(rb)
			} else {
				let t = UILabel()
				t.text = (mine ? "✓ " : "") + opt
				t.numberOfLines = 0
				box.addArrangedSubview(t)
			}

			if showRes, let res = res {
				let cnt = (res[safe: optIdx] as? Int) ?? 0
				let pct = total > 0 ? Int(round(Double(cnt) * 100.0 / Double(total))) : 0
				let num = UILabel()
				num.text = "\(cnt) (\(pct)%)"
				num.font = .systemFont(ofSize: 12)
				num.textColor = Theme.secondaryText
				box.addArrangedSubview(num)

				let bar = UIView()
				bar.backgroundColor = Theme.fillGray
				bar.heightAnchor.constraint(equalToConstant: 6).isActive = true
				let fill = UIView()
				fill.backgroundColor = Theme.indigo
				fill.translatesAutoresizingMaskIntoConstraints = false
				bar.addSubview(fill)
				NSLayoutConstraint.activate([
					fill.topAnchor.constraint(equalTo: bar.topAnchor),
					fill.leadingAnchor.constraint(equalTo: bar.leadingAnchor),
					fill.bottomAnchor.constraint(equalTo: bar.bottomAnchor),
					fill.widthAnchor.constraint(equalTo: bar.widthAnchor, multiplier: CGFloat(pct) / 100.0)
				])
				box.addArrangedSubview(bar)
			}
		}

		if canVote && !multi {
			box.addArrangedSubview(radioStack)
		}

		if canVote && multi {
			let b = UIButton(type: .system)
			b.setTitle("Отправить", for: .normal)
			b.onTap {
				var m = 0
				for (k, cb) in checks.enumerated() {
					if let cb = cb, cb.isSelected {
						m |= 1 << k
					}
				}
				submit(J, box, newsId, poll, m)
			}
			box.addArrangedSubview(b)
		}

		if canVote && mask != 0 {
			let b = UIButton(type: .system)
			b.setTitle("Отменить голос", for: .normal)
			b.onTap {
				submit(J, box, newsId, poll, 0)
			}
			box.addArrangedSubview(b)
		}

		if closed {
			box.addArrangedSubview(note("Опрос завершён"))
		} else if !isActive {
			box.addArrangedSubview(note("Войдите, чтобы голосовать"))
		} else if res == nil && mask != 0 {
			box.addArrangedSubview(note("Результаты скрыты"))
		}
		if showRes {
			box.addArrangedSubview(note("Всего: \(total)"))
		}
	}

	private static func makeToggle(_ title: String, selected: Bool) -> UIButton {
		let b = UIButton(type: .system)
		b.setTitle((selected ? "● " : "○ ") + title, for: .normal)
		b.setTitle((selected ? "● " : "○ ") + title, for: .selected)
		b.isSelected = selected
		b.contentHorizontalAlignment = .left
		b.titleLabel?.numberOfLines = 0
		b.onTap { [weak b] in
			guard let b = b else { return }
			b.isSelected = !b.isSelected
			let prefix = b.isSelected ? "● " : "○ "
			let text = title
			b.setTitle(prefix + text, for: .normal)
			b.setTitle(prefix + text, for: .selected)
		}
		return b
	}

	private static func note(_ text: String) -> UILabel {
		let t = UILabel()
		t.text = text
		t.font = .systemFont(ofSize: 12)
		t.textColor = Theme.secondaryText
		return t
	}

	private static func submit(_ J: JailContext, _ box: UIStackView, _ newsId: Int, _ poll: [Any], _ mask: Int) {
		let mounted = J.context
		guard mounted != nil else { return }
		let body = "newsId=\(newsId)&mask=\(mask)"
		Http.go("POST", AppState.sData[0] + "polls/vote" + AppState.php, body) { data in
			guard J.context === mounted else { return }
			guard let data = data else { return }

			if data.first == "-" {
				if data == "-3" {
					// closed while viewing
					var newPoll = poll
					if var cfg = newPoll[0] as? [String: Any] {
						cfg["c"] = 1
						newPoll[0] = cfg
					}
					render(J, box, newsId, newPoll)
				}
				return
			}

			LikesState.pollSetMine(newsId, mask)
			var newPoll = poll
			if data.first == "[",
			   let d = data.data(using: .utf8),
			   let arr = try? JSONSerialization.jsonObject(with: d) as? [Any] {
				if var cfg = newPoll[0] as? [String: Any] {
					cfg["r"] = arr
					newPoll[0] = cfg
				}
			}
			render(J, box, newsId, newPoll)
		}
	}
}

private extension Array {
	subscript(safe index: Int) -> Element? {
		return indices.contains(index) ? self[index] : nil
	}
}
