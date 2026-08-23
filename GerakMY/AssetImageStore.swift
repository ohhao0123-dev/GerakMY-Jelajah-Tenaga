import Foundation
import UIKit

enum AssetImageStore {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(named name: String, extension fileExtension: String = "png", folder: String? = nil) -> UIImage? {
        let key = [folder, name, fileExtension].compactMap { $0 }.joined(separator: "/") as NSString
        if let cached = cache.object(forKey: key) { return cached }

        let path = Bundle.main.path(
            forResource: name,
            ofType: fileExtension,
            inDirectory: folder
        )
        guard let path, let image = UIImage(contentsOfFile: path) else {
            return UIImage(named: name)
        }
        cache.setObject(image, forKey: key)
        return image
    }
}
