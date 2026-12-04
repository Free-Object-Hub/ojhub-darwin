import Foundation

/**
 * Глобалы, которые джейл не виртуализирует: thisUser, token, sData, язык.
 * После убийства процесса пустые — load() читает Prefs.
 * Токен лежит отдельно в ключе User, как Slocal.get('User'),
 * и уходит заголовком user-token.
 */
enum AppState {
	static var thisUser: [String: Any] = defaultUser()
	static var token: String = ""
	static var lang: String = ""
	static var langVer: Int = 0

	// sData как в ojhub.js. Индексы не переставлять и не «улучшать».
	// 0 content, 1 send, 2 корень, 3 search, 4 delete, 5 user, 6 forum,
	// 7 wiki, 8 vacans (опечатка сервера), 9 comms, 10 gdps, 11 news, 12 profile.
	// Протокол V133.
	private static let API = "https://objecthub.xyz/server/133"
	static var sData: [String] = [
		API + "/content/",
		API + "/send/",
		API + "/",
		API + "/search/",
		API + "/delete/",
		API + "/user/",
		API + "/forum/",
		API + "/wiki/",
		API + "/vacans/",
		API + "/comms/",
		API + "/gdps/",
		API + "/news/",
		API + "/profile/",
	]

	static var php = ".php"

	private static var loaded = false

	static func load() {
		if loaded { return }

		if let rawUser = Prefs.get("StaticUserData"),
		   !rawUser.isEmpty,
		   rawUser != "undefined",
		   let data = rawUser.data(using: .utf8),
		   let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
			thisUser = obj
		} else {
			thisUser = defaultUser()
		}

		token = Prefs.get("User") ?? ""
		applyTokenHeader()

		lang = Prefs.get("Lang") ?? ""
		langVer = 0
		if let lv = Prefs.get("LangVer"), let v = Int(lv) {
			langVer = v
		}
		loaded = true
	}

	/// Одиночная запись. При уходе в фон зови App.saveAll(): там одна пачка на всё.
	static func save() {
		let b = Prefs.batch()
		write(b)
		b.commit()
	}

	/// Кладёт состояние в пачку, commit делает вызывающий.
	static func write(_ b: Prefs.Batch) {
		if !loaded { load() }
		if let data = try? JSONSerialization.data(withJSONObject: thisUser),
		   let str = String(data: data, encoding: .utf8) {
			b.set("StaticUserData", str)
		}
		b.set("User", token)
		if !lang.isEmpty {
			b.set("Lang", lang)
		}
		b.set("LangVer", String(langVer))
	}

	static func setToken(_ t: String?) {
		token = t ?? ""
		applyTokenHeader()
		Prefs.set("User", token)
		Http.dropCache() // ответы были под другим пользователем
	}

	private static func applyTokenHeader() {
		if token.isEmpty {
			Http.defaultHeaders.removeValue(forKey: "user-token")
		} else {
			Http.defaultHeaders["user-token"] = token
		}
	}

	/// Форма гостя из nhConfig.js, пока loginT не пришёл.
	static func defaultUser() -> [String: Any] {
		return [
			"username": "Object Hub",
			"ID": 0,
			"role": 0,
			"isActive": 0,
			"hasAlarms": 0,
			"resume": "",
			"socials": "",
			"token": "",
			"cityData": false
		]
	}

	static func isGuest() -> Bool {
		return (thisUser["ID"] as? Int) == 0
	}

	static func username() -> String {
		return (thisUser["username"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
	}
}
