import UIKit

/**
 * Нижние рабочие столы. Кнопки системные.
 * Джейлов мало, removeAllViews здесь нормален.
 */
enum DesktopSwitcher {
	static func rebuild(_ bar: UIStackView, activeId: Int) {
		bar.arrangedSubviews.forEach { $0.removeFromSuperview() }

		let all = JailRuntime.list()
		for J in all {
			let jId = J.id
			let chip = button(String(jId), active: jId == activeId)
			chip.onTap {
				JailRuntime.activate(jId)
			}
			bar.addArrangedSubview(chip)
		}

		let plus = button("+", active: false)
		plus.onTap {
			let id = JailRuntime.createJail()
			JailRuntime.activate(id)
		}
		bar.addArrangedSubview(plus)

		if all.count > 1 {
			let close = button("×", active: false)
			close.onTap {
				JailRuntime.destroyJail(activeId)
			}
			bar.addArrangedSubview(close)
		}
	}

	private static func button(_ text: String, active: Bool) -> UIButton {
		let t = UIButton(type: .system)
		t.setTitle(text, for: .normal)
		t.titleLabel?.font = active ? .boldSystemFont(ofSize: 15) : .systemFont(ofSize: 15)
		t.contentEdgeInsets = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
		return t
	}
}
