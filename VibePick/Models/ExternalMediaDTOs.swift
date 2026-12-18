import Foundation

// MARK: - TVMaze DTOs

struct TVMazeSearchResultDTO: Decodable {
    let show: TVMazeShowDTO
}

struct TVMazeShowDTO: Decodable {
    let id: Int
    let name: String
    let genres: [String]?
    let status: String?
    let averageRuntime: Int?
    let premiered: String?
    let rating: TVMazeRatingDTO?
    let image: TVMazeImageDTO?
    let summary: String?
}

struct TVMazeRatingDTO: Decodable {
    let average: Double?
}

struct TVMazeImageDTO: Decodable {
    let medium: String?
    let original: String?
}

extension TVMazeShowDTO: VibeConvertible {
    func toVibeItem(category: VibeCategory, profile: VibeProfile) -> VibeItem {
        let year = premiered.map { String($0.prefix(4)) }
        let primaryGenre = genres?.first

        var subtitleParts = ["TV Series"]
        if let year = year, !year.isEmpty {
            subtitleParts.append(year)
        }
        if let primaryGenre = primaryGenre {
            subtitleParts.append(primaryGenre)
        }

        let lengthText = averageRuntime.map { "\($0) min/ep" } ?? (status ?? "TV Series")

        let strippedSummary = (summary ?? "")
            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let finalSynopsis = strippedSummary.isEmpty ? "No synopsis available." : strippedSummary

        let match = VibeMatcher.calculateScore(
            title: name,
            synopsis: finalSynopsis,
            genres: genres ?? [],
            rating: rating?.average,
            profile: profile
        )

        return VibeItem(
            id: "tvmaze-\(id)",
            title: name,
            subtitle: subtitleParts.joined(separator: " • "),
            synopsis: finalSynopsis,
            imageURLString: image?.medium ?? image?.original,
            score: rating?.average,
            matchScore: match,
            category: category,
            source: .tvmaze,
            lengthInfo: lengthText
        )
    }
}

// MARK: - iTunes Search DTOs

struct ITunesSearchResponseDTO: Decodable {
    let results: [ITunesMovieDTO]
}

struct ITunesMovieDTO: Decodable {
    let trackId: Int?
    let trackName: String?
    let primaryGenreName: String?
    let releaseDate: String?
    let trackTimeMillis: Int?
    let artworkUrl100: String?
    let longDescription: String?
    let shortDescription: String?
}

extension ITunesMovieDTO: VibeConvertible {
    func toVibeItem(category: VibeCategory, profile: VibeProfile) -> VibeItem {
        let resolvedTitle = trackName ?? "Untitled Movie"
        let year = releaseDate.map { String($0.prefix(4)) }

        var subtitleParts = ["Film"]
        if let year = year, !year.isEmpty {
            subtitleParts.append(year)
        }
        if let genre = primaryGenreName, !genre.isEmpty {
            subtitleParts.append(genre)
        }

        let lengthText: String
        if let millis = trackTimeMillis, millis > 0 {
            lengthText = "\(millis / 60_000) min"
        } else {
            lengthText = "Feature Film"
        }

        let rawDescription = longDescription ?? shortDescription ?? ""
        let cleanSynopsis = rawDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalSynopsis = cleanSynopsis.isEmpty ? "No synopsis available." : cleanSynopsis

        let highResPoster = artworkUrl100?.replacingOccurrences(of: "100x100bb", with: "600x600bb")

        let match = VibeMatcher.calculateScore(
            title: resolvedTitle,
            synopsis: finalSynopsis,
            genres: primaryGenreName.map { [$0] } ?? [],
            rating: nil,
            profile: profile
        )

        return VibeItem(
            id: "itunes-\(trackId ?? resolvedTitle.hashValue)",
            title: resolvedTitle,
            subtitle: subtitleParts.joined(separator: " • "),
            synopsis: finalSynopsis,
            imageURLString: highResPoster,
            score: nil,
            matchScore: match,
            category: category,
            source: .itunes,
            lengthInfo: lengthText
        )
    }
}
