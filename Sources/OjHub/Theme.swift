import UIKit

/**
 * Цвета и шрифты без iOS 13 semantic API.
 * Цель: Xcode 9.4 / iOS 11.
 */
enum Theme {
	static let background = UIColor.white
	static let secondaryText = UIColor(white: 0.45, alpha: 1)
	static let separator = UIColor(white: 0.75, alpha: 1)
	static let fillGray = UIColor(white: 0.92, alpha: 1)
	static let indigo = UIColor(red: 0.35, green: 0.34, blue: 0.84, alpha: 1)
	static let green = UIColor(red: 0.20, green: 0.55, blue: 0.25, alpha: 1)
	static let red = UIColor(red: 0.80, green: 0.20, blue: 0.20, alpha: 1)
	static let purple = UIColor(red: 0.55, green: 0.30, blue: 0.70, alpha: 1)
	static let label = UIColor.black

	static func mono(_ size: CGFloat) -> UIFont {
		return UIFont(name: "Menlo", size: size) ?? UIFont.systemFont(ofSize: size)
	}
}
