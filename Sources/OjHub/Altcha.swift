import Foundation

/**
 * ALTCHA SHA-256 PoW через CommonCrypto.
 * На Xcode 9.4 нужен Bridging Header: OjHub-Bridging-Header.h
 * (#import <CommonCrypto/CommonCrypto.h>)
 */
enum Altcha {
	static func solve(_ challenge: String, _ salt: String, _ max: Int) -> Int {
		let target = challenge.lowercased()
		var n = 0
		while n <= max {
			let input = salt + String(n)
			if sha256Hex(input) == target {
				return n
			}
			n += 1
		}
		return -1
	}

	static func makePayloadB64(_ algo: String, _ challenge: String, _ number: Int,
							   _ salt: String, _ signature: String) -> String {
		let payload: [String: Any] = [
			"algorithm": algo,
			"challenge": challenge,
			"number": number,
			"salt": salt,
			"signature": signature
		]
		guard let data = try? JSONSerialization.data(withJSONObject: payload, options: []) else {
			return ""
		}
		return data.base64EncodedString(options: [])
	}

	private static func sha256Hex(_ string: String) -> String {
		guard let data = string.data(using: String.Encoding.utf8) else { return "" }
		var hash = [UInt8](repeating: 0, count: 32)
		data.withUnsafeBytes { (bytes: UnsafePointer<UInt8>) in
			CC_SHA256(bytes, CC_LONG(data.count), &hash)
		}
		var hex = ""
		for byte in hash {
			hex += String(format: "%02x", byte)
		}
		return hex
	}
}
