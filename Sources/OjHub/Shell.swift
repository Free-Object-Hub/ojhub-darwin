import UIKit

/**
 * Шелл кодом, без storyboard: сверху jail_host (рут активного джейла),
 * снизу прокручиваемый ряд переключателя.
 */
enum Shell {
	static func build(in vc: UIViewController) -> UIView {
		let shell = UIStackView()
		shell.axis = .vertical
		shell.translatesAutoresizingMaskIntoConstraints = false

		let host = UIView()
		host.tag = Ids.JAIL_HOST
		host.translatesAutoresizingMaskIntoConstraints = false
		shell.addArrangedSubview(host)
		host.setContentHuggingPriority(.defaultLow, for: .vertical)

		let scroll = UIScrollView()
		scroll.tag = Ids.SWITCHER_SCROLL
		scroll.showsHorizontalScrollIndicator = false
		scroll.alwaysBounceHorizontal = true
		scroll.translatesAutoresizingMaskIntoConstraints = false

		let switcher = UIStackView()
		switcher.tag = Ids.SWITCHER
		switcher.axis = .horizontal
		switcher.alignment = .center
		switcher.spacing = 4
		switcher.translatesAutoresizingMaskIntoConstraints = false
		scroll.addSubview(switcher)

		NSLayoutConstraint.activate([
			switcher.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
			switcher.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 8),
			switcher.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -8),
			switcher.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
			switcher.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor)
		])

		shell.addArrangedSubview(scroll)
		scroll.heightAnchor.constraint(equalToConstant: 44).isActive = true

		return shell
	}
}
