import UIKit

/**
 * Шелл: рут активного джейла и переключатель снизу.
 * Назад: VirtualLink.back(), и только потом dismiss/pop.
 */
final class MainViewController: UIViewController {

	override func viewDidLoad() {
		super.viewDidLoad()
		view.backgroundColor = Theme.background
		title = "OjHub UIKit"

		let shell = Shell.build(in: self)
		view.addSubview(shell)
		NSLayoutConstraint.activate([
			shell.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
			shell.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			shell.trailingAnchor.constraint(equalTo: view.trailingAnchor),
			shell.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
		])

		// navigation bar для prompt (subtitle)
		navigationController?.navigationBar.prefersLargeTitles = false
		let edge = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(onEdgePan(_:)))
		edge.edges = .left
		view.addGestureRecognizer(edge)
	}

	override func viewDidAppear(_ animated: Bool) {
		super.viewDidAppear(animated)
		JailRuntime.onViewControllerAppear(self)
	}

	override func viewWillDisappear(_ animated: Bool) {
		super.viewWillDisappear(animated)
		// Сохраняем состояние
		let b = Prefs.batch()
		AppState.write(b)
		JailRuntime.write(b)
		b.commit()
	}

	override func viewDidDisappear(_ animated: Bool) {
		super.viewDidDisappear(animated)
		JailRuntime.onViewControllerDisappear(self)
	}

	@objc private func onEdgePan(_ g: UIScreenEdgePanGestureRecognizer) {
		if g.state == .ended && g.translation(in: view).x > 60 {
			handleBack()
		}
	}

	// iOS 15+ back button / gesture
	@objc func handleBack() {
		if let J = JailRuntime.active(), J.link.back() {
			return
		}
		// иначе системный pop/dismiss
		if let nav = navigationController, nav.viewControllers.count > 1 {
			nav.popViewController(animated: true)
		} else {
			dismiss(animated: true)
		}
	}
}
