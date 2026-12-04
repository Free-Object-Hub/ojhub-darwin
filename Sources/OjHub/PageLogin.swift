import UIKit

enum PageLogin {
	private static let URL_LOGIN = AppState.sData[5] + "login" + AppState.php
	private static let URL_CHALLENGE = AppState.sData[2] + "challenge" + AppState.php
	private static let FIELD_ALTCHA = "altcha"

	static func pageLogin(_ jId: Int) {
		guard let J = JailRuntime.live(jId) else { return }

		J.link.set("login")
		J.clearMain()

		let mounted = J.helperMain

		let sv = UIScrollView()
		sv.translatesAutoresizingMaskIntoConstraints = false

		let col = UIStackView()
		col.axis = .vertical
		col.spacing = 12
		col.isLayoutMarginsRelativeArrangement = true
		col.layoutMargins = UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
		col.translatesAutoresizingMaskIntoConstraints = false
		sv.addSubview(col)

		NSLayoutConstraint.activate([
			col.topAnchor.constraint(equalTo: sv.contentLayoutGuide.topAnchor),
			col.leadingAnchor.constraint(equalTo: sv.frameLayoutGuide.leadingAnchor),
			col.trailingAnchor.constraint(equalTo: sv.frameLayoutGuide.trailingAnchor),
			col.bottomAnchor.constraint(equalTo: sv.contentLayoutGuide.bottomAnchor),
			col.widthAnchor.constraint(equalTo: sv.frameLayoutGuide.widthAnchor)
		])

		let user = UITextField()
		user.placeholder = "Username"
		user.borderStyle = .roundedRect
		user.autocapitalizationType = .none
		user.autocorrectionType = .no
		col.addArrangedSubview(user)

		let pass = UITextField()
		pass.placeholder = "Password"
		pass.borderStyle = .roundedRect
		pass.isSecureTextEntry = true
		col.addArrangedSubview(pass)

		let status = UILabel()
		status.numberOfLines = 0
		status.textColor = Theme.secondaryText
		col.addArrangedSubview(status)

		let go = UIButton(type: .system)
		go.setTitle("Log in", for: .normal)
		col.addArrangedSubview(go)

		go.onTap {
			let u = user.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
			let pw = pass.text ?? ""
			if u.isEmpty || pw.isEmpty {
				status.text = "Enter username and password"
				return
			}
			go.isEnabled = false
			status.text = "..."
			login(jId, mounted, go, status, u, pw)
		}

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

	private static func login(_ jId: Int, _ mounted: UIView?, _ go: UIButton,
							  _ status: UILabel, _ u: String, _ pw: String) {
		Exec.net {
			var err: String? = nil
			var user: [String: Any]? = nil
			var raw = ""
			do {
				raw = try Http.req("GET", URL_CHALLENGE, nil, nil)
				guard let d = raw.data(using: .utf8),
				      let ch = try JSONSerialization.jsonObject(with: d) as? [String: Any] else {
					throw NSError(domain: "login", code: 1, userInfo: nil)
				}
				let algo = (ch["algorithm"] as? String) ?? "SHA-256"
				let challenge = (ch["challenge"] as? String) ?? ""
				let salt = (ch["salt"] as? String) ?? ""
				let max = (ch["maxnumber"] as? Int) ?? (ch["maxNumber"] as? Int) ?? 100000
				let sig = (ch["signature"] as? String) ?? ""

				let n = Altcha.solve(challenge, salt, max)
				if n < 0 {
					err = "Captcha failed"
				} else {
					let alt = Altcha.makePayloadB64(algo, challenge, n, salt, sig)
					let device = Fingerprint.device()
					let deviceDynamic = Fingerprint.deviceDynamic()

					let body = "username=\(u.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? u)"
						+ "&password=\(pw.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? pw)"
						+ "&\(FIELD_ALTCHA)=\(alt.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? alt)"
						+ (device.isEmpty ? "" : "&device=\(device)")
						+ (deviceDynamic.isEmpty ? "" : "&deviceDynamic=\(deviceDynamic)")

					raw = try Http.req("POST", URL_LOGIN, body, Http.URLENC)
					if let d = raw.data(using: .utf8),
					   let arr = try JSONSerialization.jsonObject(with: d) as? [Any],
					   let uobj = arr.first as? [String: Any] {
						user = uobj
					} else {
						err = "Unexpected response"
					}
				}
			} catch {
				if err == nil {
					err = raw.isEmpty ? "Network error" : "Error: \(raw)"
				}
			}

			let fErr = err
			let fUser = user
			Exec.ui {
				done(jId, mounted, go, status, fUser, fErr)
			}
		}
	}

	private static func done(_ jId: Int, _ mounted: UIView?, _ go: UIButton,
							 _ status: UILabel, _ user: [String: Any]?, _ err: String?) {
		var msg = err
		if msg == nil, let user = user {
			let token = (user["token"] as? String) ?? ""
			if token == "false" {
				msg = "Token rejected (token:false)"
			} else if token.isEmpty {
				msg = "Login failed"
			} else {
				AppState.thisUser = user
				AppState.setToken(token)
				LikesState.initLikes()
				PageMain.pageMain(jId)
				return
			}
		}

		guard let J = JailRuntime.live(jId), J.helperMain === mounted else { return }
		if msg == nil {
			PageMain.pageMain(jId)
			return
		}
		status.text = msg
		go.isEnabled = true
	}
}
