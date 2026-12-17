import Foundation

// MARK: - Network Error

enum NetworkError: Error {
    case invalidURL
    case requestFailed
    case invalidResponse
    case decodingFailed

    var userMessage: String {
        switch self {
        case .invalidURL:
            return "Could not build the request URL."
        case .requestFailed:
            return "Could not load recommendations. Check your internet."
        case .invalidResponse:
            return "The server returned an unexpected response."
        case .decodingFailed:
            return "Could not read data from the server."
        }
    }
}

// MARK: - Network Service

final class NetworkService {

    private let baseURL = "https://kitsu.io/api/edge"
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchItems(
        category: VibeCategory,
        profile: VibeProfile,
        completion: @escaping (Result<[VibeItem], NetworkError>) -> Void
    ) {
        guard let url = makeURL(category: category, profile: profile) else {
            DispatchQueue.main.async {
                completion(.failure(.invalidURL))
            }
            return
        }

        var request = URLRequest(url: url)
        request.setValue("application/vnd.api+json", forHTTPHeaderField: "Accept")

        let task = session.dataTask(with: request) { data, response, error in
            if error != nil {
                DispatchQueue.main.async {
                    completion(.failure(.requestFailed))
                }
                return
            }

            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode),
                  let data = data else {
                DispatchQueue.main.async {
                    completion(.failure(.invalidResponse))
                }
                return
            }

            do {
                let decoder = JSONDecoder()
                let items: [VibeItem]

                switch category {
                case .series, .movies:
                    let decoded = try decoder.decode(KitsuAnimeResponse.self, from: data)
                    items = decoded.data.map { $0.toVibeItem(category: category) }
                case .manga:
                    let decoded = try decoder.decode(KitsuMangaResponse.self, from: data)
                    items = decoded.data.map { $0.toVibeItem(category: category) }
                }

                DispatchQueue.main.async {
                    completion(.success(items))
                }
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(.decodingFailed))
                }
            }
        }

        task.resume()
    }

    // MARK: - URL Builder

    private func makeURL(category: VibeCategory, profile: VibeProfile) -> URL? {
        var components = URLComponents(string: "\(baseURL)/\(category.endpointPath)")

        var queryItems: [URLQueryItem] = [
            URLQueryItem(name: "page[limit]", value: "20")
        ]

        if let subtype = category.kitsuSubtype {
            queryItems.append(URLQueryItem(name: "filter[subtype]", value: subtype))
        }

        let trimmedKeyword = profile.keyword.trimmingCharacters(in: .whitespacesAndNewlines)

        if !trimmedKeyword.isEmpty && VibeProfile.detectMood(from: trimmedKeyword) == nil {
            queryItems.append(URLQueryItem(name: "filter[text]", value: trimmedKeyword))
        } else {
            queryItems.append(URLQueryItem(name: "filter[categories]", value: profile.mood.kitsuCategory))
            queryItems.append(URLQueryItem(name: "sort", value: "-userCount"))
        }

        components?.queryItems = queryItems
        return components?.url
    }
}
