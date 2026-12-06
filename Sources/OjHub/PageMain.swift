import UIKit

enum PageMain {
	static func pageMain(_ jId: Int) {
		guard let J = JailRuntime.live(jId) else { return }

		J.link.set("")
		J.clearMain()

		let col = UIStackView()
		col.axis = .vertical
		col.alignment = .center
		col.spacing = 8
		col.translatesAutoresizingMaskIntoConstraints = false

		let icon = UIImageView(image: UIImage(named: "Logo"))
		icon.contentMode = .scaleAspectFit
		icon.translatesAutoresizingMaskIntoConstraints = false
		icon.widthAnchor.constraint(equalToConstant: Dp.dp(48)).isActive = true
		icon.heightAnchor.constraint(equalToConstant: Dp.dp(48)).isActive = true
		col.addArrangedSubview(icon)

		let t = UILabel()
		t.text = "OjHub Darwin: Early Alpha"
		t.font = .systemFont(ofSize: 20, weight: .medium)
		t.textAlignment = .center
		col.addArrangedSubview(t)

		let d = UILabel()
		d.text = "iOS 15+ port of ojhub-dalvik"
		d.font = .systemFont(ofSize: 12)
		d.textAlignment = .center
		d.textColor = Theme.secondaryText
		col.addArrangedSubview(d)

		let hello = UILabel()
		hello.text = "You are \(AppState.username())"
		hello.font = .systemFont(ofSize: 16)
		hello.textAlignment = .center
		hello.numberOfLines = 0
		col.addArrangedSubview(hello)

		let spacer = UIView()
		spacer.heightAnchor.constraint(equalToConstant: Dp.dp(24)).isActive = true
		col.addArrangedSubview(spacer)

		let news = UIButton(type: .system)
		news.setTitle("Открыть новости", for: .normal)
		news.onTap {
			PageNews.pageNews(jId)
		}
		col.addArrangedSubview(news)

		let login = UIButton(type: .system)
		login.setTitle(AppState.isGuest() ? "LOGIN ???" : "Мой профиль", for: .normal)
		login.onTap {
			if AppState.isGuest() {
				PageLogin.pageLogin(jId)
			} else {
				PageMyProfile.pageMyProfile(jId)
			}
		}
		col.addArrangedSubview(login)

		// debug
		let dbg = UILabel()
		dbg.font = Theme.mono(11)
		dbg.numberOfLines = 0
		dbg.textColor = Theme.secondaryText
		dbg.text = debugInfo()
		col.addArrangedSubview(dbg)

		let sv = UIScrollView()
		sv.translatesAutoresizingMaskIntoConstraints = false
		sv.addSubview(col)

		NSLayoutConstraint.activate([
			col.topAnchor.constraint(equalTo: sv.contentLayoutGuide.topAnchor, constant: 16),
			col.leadingAnchor.constraint(equalTo: sv.frameLayoutGuide.leadingAnchor, constant: 16),
			col.trailingAnchor.constraint(equalTo: sv.frameLayoutGuide.trailingAnchor, constant: -16),
			col.bottomAnchor.constraint(equalTo: sv.contentLayoutGuide.bottomAnchor, constant: -16),
			col.widthAnchor.constraint(equalTo: sv.frameLayoutGuide.widthAnchor, constant: -32)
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

	private static func debugInfo() -> String {
		var b = ""
		b += "iOS: \(UIDevice.current.systemVersion)\n"
		b += "device: \(UIDevice.current.model) (\(UIDevice.current.name))\n"
		b += "idiom: \(UIDevice.current.userInterfaceIdiom == .pad ? "pad" : "phone")\n"
		#if targetEnvironment(simulator)
		b += "simulator: yes\n"
		#else
		b += "simulator: no\n"
		#endif
		return b
	}
}
