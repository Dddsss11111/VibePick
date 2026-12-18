import Foundation

final class NetworkService {

    // MARK: - Properties

    private let session: URLSession
    private let decoder = JSONDecoder()
    private var cachedTVMazeCatalog: [TVMazeShowDTO]?

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - Public API

    func fetchItems(
        category: VibeCategory,
        profile: VibeProfile,
        completion: @escaping (Result<[VibeItem], NetworkError>) -> Void
    ) {
        switch category {
        case .series:
            switch profile.format {
            case .all:
                fetchCombined(
                    first: { self.fetchTVMazeShows(profile: profile, completion: $0) },
                    second: { self.fetchKitsuItems(category: .series, profile: profile, completion: $0) },
                    completion: completion
                )
            case .liveAction:
                fetchTVMazeShows(profile: profile) { result in
                    DispatchQueue.main.async {
                        completion(result.map { self.sortByMatch($0) })
                    }
                }
            case .anime:
                fetchKitsuItems(category: .series, profile: profile) { result in
                    DispatchQueue.main.async {
                        completion(result.map { self.sortByMatch($0) })
                    }
                }
            }

        case .movies:
            switch profile.format {
            case .all:
                fetchCombined(
                    first: { self.fetchITunesMovies(profile: profile, completion: $0) },
                    second: { self.fetchKitsuItems(category: .movies, profile: profile, completion: $0) },
                    completion: completion
                )
            case .liveAction:
                fetchITunesMovies(profile: profile) { result in
                    DispatchQueue.main.async {
                        completion(result.map { self.sortByMatch($0) })
                    }
                }
            case .anime:
                fetchKitsuItems(category: .movies, profile: profile) { result in
                    DispatchQueue.main.async {
                        completion(result.map { self.sortByMatch($0) })
                    }
                }
            }

        case .manga:
            fetchKitsuItems(category: .manga, profile: profile) { result in
                DispatchQueue.main.async {
                    completion(result.map { self.sortByMatch($0) })
                }
            }
        }
    }

    // MARK: - Concurrent Merge

    private func fetchCombined(
        first: (@escaping (Result<[VibeItem], NetworkError>) -> Void) -> Void,
        second: (@escaping (Result<[VibeItem], NetworkError>) -> Void) -> Void,
        completion: @escaping (Result<[VibeItem], NetworkError>) -> Void
    ) {
        let group = DispatchGroup()
        let syncQueue = DispatchQueue(label: "com.vibepick.network.merge")

        var collected: [VibeItem] = []
        var lastError: NetworkError?

        group.enter()
        first { result in
            syncQueue.async {
                switch result {
                case .success(let items): collected.append(contentsOf: items)
                case .failure(let error): lastError = error
                }
                group.leave()
            }
        }

        group.enter()
        second { result in
            syncQueue.async {
                switch result {
                case .success(let items): collected.append(contentsOf: items)
                case .failure(let error): lastError = error
                }
                group.leave()
            }
        }

        group.notify(queue: .main) {
            if !collected.isEmpty {
                completion(.success(self.sortByMatch(collected)))
            } else {
                completion(.failure(lastError ?? .noData))
            }
        }
    }

    private func sortByMatch(_ items: [VibeItem]) -> [VibeItem] {
        return items.sorted { lhs, rhs in
            if lhs.matchScore != rhs.matchScore {
                return lhs.matchScore > rhs.matchScore
            }
            return (lhs.score ?? 0) > (rhs.score ?? 0)
        }
    }

    // MARK: - Kitsu API

    private func fetchKitsuItems(
        category: VibeCategory,
        profile: VibeProfile,
        completion: @escaping (Result<[VibeItem], NetworkError>) -> Void
    ) {
        let endpoint = category == .manga ? "manga" : "anime"
        var components = URLComponents(string: "https://kitsu.io/api/edge/\(endpoint)")

        var queryItems: [URLQueryItem] = [
            URLQueryItem(name: "page[limit]", value: "20")
        ]

        if category == .series {
            queryItems.append(URLQueryItem(name: "filter[subtype]", value: "TV"))
        } else if category == .movies {
            queryItems.append(URLQueryItem(name: "filter[subtype]", value: "movie"))
        }

        let trimmedKeyword = profile.keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedKeyword.isEmpty {
            queryItems.append(URLQueryItem(name: "filter[text]", value: trimmedKeyword))
        } else {
            queryItems.append(URLQueryItem(name: "filter[categories]", value: profile.mood.kitsuCategory))
            queryItems.append(URLQueryItem(name: "sort", value: "-averageRating"))
        }

        components?.queryItems = queryItems

        guard let url = components?.url else {
            completion(.failure(.invalidURL))
            return
        }

        var request = URLRequest(url: url)
        request.setValue("application/vnd.api+json", forHTTPHeaderField: "Accept")

        performRequest(request, responseType: KitsuResponseDTO.self) { result in
            completion(result.map { dto in
                dto.data.map { $0.toVibeItem(category: category, profile: profile) }
            })
        }
    }

    // MARK: - TVMaze API

    private func fetchTVMazeShows(
        profile: VibeProfile,
        completion: @escaping (Result<[VibeItem], NetworkError>) -> Void
    ) {
        let trimmedKeyword = profile.keyword.trimmingCharacters(in: .whitespacesAndNewlines)

        if !trimmedKeyword.isEmpty {
            var components = URLComponents(string: "https://api.tvmaze.com/search/shows")
            components?.queryItems = [URLQueryItem(name: "q", value: trimmedKeyword)]

            guard let url = components?.url else {
                completion(.failure(.invalidURL))
                return
            }

            performRequest(URLRequest(url: url), responseType: [TVMazeSearchResultDTO].self) { result in
                completion(result.map { results in
                    results.prefix(20).map { $0.show.toVibeItem(category: .series, profile: profile) }
                })
            }
            return
        }

        if let cached = cachedTVMazeCatalog {
            let filtered = filterTVMazeCatalog(cached, profile: profile)
            completion(.success(filtered))
            return
        }

        guard let url = URL(string: "https://api.tvmaze.com/shows?page=0") else {
            completion(.failure(.invalidURL))
            return
        }

        performRequest(URLRequest(url: url), responseType: [TVMazeShowDTO].self) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let shows):
                self.cachedTVMazeCatalog = shows
                completion(.success(self.filterTVMazeCatalog(shows, profile: profile)))
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }

    private func filterTVMazeCatalog(_ shows: [TVMazeShowDTO], profile: VibeProfile) -> [VibeItem] {
        let targetGenres = Set(profile.mood.tvmazeGenres.map { $0.lowercased() })

        let matched = shows.filter { show in
            let showGenres = (show.genres ?? []).map { $0.lowercased() }
            return showGenres.contains(where: { targetGenres.contains($0) })
        }

        let pool = matched.isEmpty ? shows : matched
        return pool
            .sorted { ($0.rating?.average ?? 0) > ($1.rating?.average ?? 0) }
            .prefix(25)
            .map { $0.toVibeItem(category: .series, profile: profile) }
    }

    // MARK: - iTunes Search API

        private func fetchITunesMovies(
            profile: VibeProfile,
            completion: @escaping (Result<[VibeItem], NetworkError>) -> Void
        ) {
            let trimmedKeyword = profile.keyword.trimmingCharacters(in: .whitespacesAndNewlines)
            let term = trimmedKeyword.isEmpty ? profile.mood.itunesQuery : trimmedKeyword

            var components = URLComponents(string: "https://itunes.apple.com/search")
            components?.queryItems = [
                URLQueryItem(name: "term", value: term),
                URLQueryItem(name: "country", value: "US"),
                URLQueryItem(name: "lang", value: "en_us"),
                URLQueryItem(name: "media", value: "movie"),
                URLQueryItem(name: "limit", value: "35")
            ]

            guard let url = components?.url else {
                completion(.failure(.invalidURL))
                return
            }

            performRequest(URLRequest(url: url), responseType: ITunesSearchResponseDTO.self) { result in
                completion(result.map { response in
                    response.results.map { $0.toVibeItem(category: .movies, profile: profile) }
                })
            }
        }
    
    // MARK: - Generic Request Runner

    private func performRequest<T: Decodable>(
        _ request: URLRequest,
        responseType: T.Type,
        completion: @escaping (Result<T, NetworkError>) -> Void
    ) {
        session.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }

            if error != nil {
                completion(.failure(.requestFailed))
                return
            }

            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                completion(.failure(.invalidResponse))
                return
            }

            guard let data = data else {
                completion(.failure(.noData))
                return
            }

            do {
                let decoded = try self.decoder.decode(T.self, from: data)
                completion(.success(decoded))
            } catch {
                completion(.failure(.decodingFailed))
            }
        }.resume()
    }
}
