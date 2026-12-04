import UIKit

enum Dp {
	/// Аналог Android `dp(v)`. На iOS points уже density-independent.
	/// Для точного соответствия Android используем scale.
	static func dp(_ v: Int) -> CGFloat {
		return CGFloat(v)
	}

	static func dp(_ v: CGFloat) -> CGFloat {
		return v
	}
}
