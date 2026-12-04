import UIKit

/// Картинки: загрузка в фоне, результат в UI. Кеш только в памяти.
enum ImageLoader {
	private static var cache: [String: UIImage] = [:]
	private static let lock = NSLock()
	private static let imgQueue = DispatchQueue(label: "ojhub.img", qos: .utility)

	static func load(_ iv: UIImageView, _ url: String?, _ sizePx: CGFloat) {
		iv.image = nil
		iv.accessibilityIdentifier = url
		guard let url = url, !url.isEmpty else { return }

		lock.lock()
		let hit = cache[url]
		lock.unlock()
		if let hit = hit {
			iv.image = hit
			return
		}

		imgQueue.async {
			let img = fetch(url, sizePx)
			guard let img = img else { return }
			Exec.ui {
				lock.lock()
				cache[url] = img
				// primitive size limit
				if cache.count > 64 {
					cache.removeValue(forKey: cache.keys.first!)
				}
				lock.unlock()
				if iv.accessibilityIdentifier == url {
					iv.image = img
				}
			}
		}
	}

	private static func fetch(_ urlStr: String, _ sizePx: CGFloat) -> UIImage? {
		guard let url = URL(string: urlStr) else { return nil }
		var request = URLRequest(url: url, timeoutInterval: Http.CONNECT_MS)
		request.timeoutInterval = Http.READ_MS
		let sem = DispatchSemaphore(value: 0)
		var data: Data?
		URLSession.shared.dataTask(with: request) { d, _, _ in
			data = d
			sem.signal()
		}.resume()
		_ = sem.wait(timeout: .now() + Http.READ_MS + 5)
		guard let data = data, let img = UIImage(data: data) else { return nil }
		// downsample roughly
		let maxSide = max(img.size.width, img.size.height)
		if maxSide > sizePx * 2 {
			let scale = (sizePx * 2) / maxSide
			let newSize = CGSize(width: img.size.width * scale, height: img.size.height * scale)
			UIGraphicsBeginImageContextWithOptions(newSize, false, 0)
			img.draw(in: CGRect(origin: .zero, size: newSize))
			let scaled = UIGraphicsGetImageFromCurrentImageContext()
			UIGraphicsEndImageContext()
			return scaled
		}
		return img
	}
}
