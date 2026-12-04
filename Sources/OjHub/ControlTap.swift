import UIKit
import ObjectiveC

/**
 * Замена UIAction (iOS 14+) на target-action.
 * Работает с iOS 13 и со старыми компиляторами.
 * Closure держится через associated object.
 */
final class ControlTap: NSObject {
	private let block: () -> Void

	init(_ block: @escaping () -> Void) {
		self.block = block
		super.init()
	}

	@objc func fire() {
		block()
	}
}

private var controlTapKey: UInt8 = 0

extension UIControl {
	/// Аналог addAction(UIAction...) для iOS 13 / Swift 4-friendly.
	func onTap(_ block: @escaping () -> Void) {
		let tap = ControlTap(block)
		// держим strong ref на button
		objc_setAssociatedObject(self, &controlTapKey, tap, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
		addTarget(tap, action: #selector(ControlTap.fire), for: .touchUpInside)
	}
}
