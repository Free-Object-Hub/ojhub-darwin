import UIKit

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {
	var window: UIWindow?

	func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
		AppState.load()
		LikesState.setup()
		LikesState.initLikes()

		let window = UIWindow(frame: UIScreen.main.bounds)
		let nav = UINavigationController(rootViewController: MainViewController())
		window.rootViewController = nav
		window.makeKeyAndVisible()
		self.window = window
		return true
	}

	func applicationDidEnterBackground(_ application: UIApplication) {
		let b = Prefs.batch()
		AppState.write(b)
		JailRuntime.write(b)
		b.commit()
	}
}
