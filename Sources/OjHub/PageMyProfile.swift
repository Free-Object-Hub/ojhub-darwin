import UIKit

enum PageMyProfile {
	static func pageMyProfile(_ jId: Int) {
		guard let J = JailRuntime.live(jId) else { return }

		J.link.set("profile")
		J.clearMain()

		let u = AppState.thisUser

		let col = UIStackView()
		col.axis = .vertical
		col.spacing = 8
		col.isLayoutMarginsRelativeArrangement = true
		col.layoutMargins = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
		col.translatesAutoresizingMaskIntoConstraints = false

		let h1 = UILabel()
		h1.text = "yourProf"
		h1.font = .boldSystemFont(ofSize: 24)
		col.addArrangedSubview(h1)

		col.addArrangedSubview(row("profName", (u["username"] as? String) ?? ""))
		col.addArrangedSubview(row("profSocials", ""))
		let socials = (u["socials"] as? String) ?? ""
		if !socials.isEmpty {
			let s = UILabel()
			s.text = socials.replacingOccurrences(of: "\\n", with: "\n")
			s.numberOfLines = 0
			s.layer.borderColor = UIColor.gray.cgColor
			s.layer.borderWidth = 1
			col.addArrangedSubview(s)
		}

		col.addArrangedSubview(row("profId", String((u["ID"] as? Int) ?? 0)))
		col.addArrangedSubview(row("profRole", role((u["role"] as? Int) ?? 0)))

		let active = (u["isActive"] as? Int) ?? 1
		col.addArrangedSubview(row("profAccs", active != 0 ? "isActive" : "isNotact"))

		if active == 0 {
			let warn = UILabel()
			warn.text = "needEmailVerify"
			warn.font = .boldSystemFont(ofSize: 20)
			col.addArrangedSubview(warn)
		}

		let logout = UIButton(type: .system)
		logout.setTitle("Выйти", for: .normal)
		logout.onTap {
			doLogout()
			PageMain.pageMain(jId)
		}
		col.addArrangedSubview(logout)

		let debugLikes = UIButton(type: .system)
		debugLikes.setTitle("Debug likes", for: .normal)
		debugLikes.onTap {
			showLikesDebug(jId)
		}
		col.addArrangedSubview(debugLikes)

		let sv = UIScrollView()
		sv.translatesAutoresizingMaskIntoConstraints = false
		sv.addSubview(col)

		NSLayoutConstraint.activate([
			col.topAnchor.constraint(equalTo: sv.contentLayoutGuide.topAnchor),
			col.leadingAnchor.constraint(equalTo: sv.frameLayoutGuide.leadingAnchor),
			col.trailingAnchor.constraint(equalTo: sv.frameLayoutGuide.trailingAnchor),
			col.bottomAnchor.constraint(equalTo: sv.contentLayoutGuide.bottomAnchor),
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
	}

	private static func doLogout() {
		AppState.setToken("")
		AppState.thisUser = AppState.defaultUser()
		LikesState.clearAll()
		Fingerprint.reset()
		let b = Prefs.batch()
		AppState.write(b)
		JailRuntime.write(b)
		b.commit()
	}

	static func showLikesDebug(_ jId: Int) {
		guard let J = JailRuntime.live(jId), let vc = J.context else { return }
		var b = "-- likes data --\n"
		for (ch, set) in LikesState.data {
			b += "\(ch):"
			if set.isEmpty {
				b += " empty\n"
			} else {
				for id in set { b += " \(id)" }
				b += "\n"
			}
		}
		b += "-- polls --\n"
		if LikesState.polls.isEmpty {
			b += "empty\n"
		} else {
			for (k, m) in LikesState.polls {
				b += "\(k) -> \(m)\n"
			}
		}
		let alert = UIAlertController(title: "debug likes", message: b, preferredStyle: .alert)
		alert.addAction(UIAlertAction(title: "OK", style: .default))
		vc.present(alert, animated: true)
	}

	private static func row(_ label: String, _ value: String) -> UILabel {
		let t = UILabel()
		t.text = value.isEmpty ? "\(label):" : "\(label): \(value)"
		t.font = .systemFont(ofSize: 16)
		t.numberOfLines = 0
		return t
	}

	private static func role(_ r: Int) -> String {
		return String(r)
	}
}
