
import SwiftUI
import Combine

final class ImageLoader: ObservableObject {
    @Published var image: UIImage?
    private var cancellable: AnyCancellable?
    private static let cache = NSCache<NSURL, UIImage>()

    func load(from url: URL) {
        if let cached = Self.cache.object(forKey: url as NSURL) {
            self.image = cached
            return
        }

        cancellable = URLSession.shared.dataTaskPublisher(for: url)
            .map { UIImage(data: $0.data) }
            .replaceError(with: nil)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] img in
                if let img = img {
                    Self.cache.setObject(img, forKey: url as NSURL)
                }
                self?.image = img
            }
    }

    func cancel() { cancellable?.cancel() }
}

struct URLImageView: View {
    @StateObject private var loader = ImageLoader()
    let url: URL?
    let placeholder: Image

    init(url: URL?, placeholder: Image = Image(systemName: "flag")) {
        self.url = url
        self.placeholder = placeholder
    }

    var body: some View {
        Group {
            if let ui = loader.image {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFit()
            } else {
                placeholder
                    .resizable()
                    .scaledToFit()
            }
        }
        .onAppear {
            if let u = url { loader.load(from: u) }
        }
        .onDisappear {
            loader.cancel()
        }
    }
}

