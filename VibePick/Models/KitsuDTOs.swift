import Foundation

// MARK: - Mapping Protocol

protocol VibeConvertible {
    func toVibeItem(category: VibeCategory) -> VibeItem
}

extension VibeConvertible {
    func parseScore(from ratingString: String?) -> Double? {
        guard let ratingString = ratingString,
              let value = Double(ratingString) else {
            return nil
        }
        return value / 10.0
    }

    func makeSubtitle(startDate: String?, lengthText: String, status: String?) -> String {
        var parts: [String] = []
        if let startDate = startDate, startDate.count >= 4 {
            parts.append(String(startDate.prefix(4)))
        }
        parts.append(lengthText)
        if let status = status, !status.isEmpty {
            parts.append(status.capitalized)
        }
        return parts.joined(separator: " • ")
    }
}

// MARK: - API Responses

struct KitsuAnimeResponse: Codable {
    let data: [KitsuAnimeDTO]
}

struct KitsuMangaResponse: Codable {
    let data: [KitsuMangaDTO]
}

// MARK: - Shared Image DTO

struct KitsuImage: Codable {
    let small: String?
    let medium: String?
    let large: String?
    let original: String?

    var bestURL: String? {
        return large ?? medium ?? small ?? original
    }
}

// MARK: - Anime DTO

struct KitsuAnimeDTO: Codable, VibeConvertible {
    let id: String
    let attributes: KitsuAnimeAttributes

    func toVibeItem(category: VibeCategory) -> VibeItem {
        let lengthText: String
        if let episodes = attributes.episodes {
            lengthText = "\(episodes) eps"
        } else {
            lengthText = category.title
        }

        return VibeItem(
            id: id,
            title: attributes.title,
            subtitle: makeSubtitle(
                startDate: attributes.startDate,
                lengthText: lengthText,
                status: attributes.status
            ),
            imageURLString: attributes.poster?.bestURL,
            score: parseScore(from: attributes.ratingString),
            synopsis: attributes.synopsis ?? "No synopsis available for this title.",
            category: category,
            lengthInfo: lengthText
        )
    }
}

struct KitsuAnimeAttributes: Codable {
    let title: String
    let synopsis: String?
    let ratingString: String?
    let startDate: String?
    let status: String?
    let episodes: Int?
    let poster: KitsuImage?

    enum CodingKeys: String, CodingKey {
        case title = "canonicalTitle"
        case synopsis
        case ratingString = "averageRating"
        case startDate
        case status
        case episodes = "episodeCount"
        case poster = "posterImage"
    }
}

// MARK: - Manga DTO

struct KitsuMangaDTO: Codable, VibeConvertible {
    let id: String
    let attributes: KitsuMangaAttributes

    func toVibeItem(category: VibeCategory) -> VibeItem {
        let lengthText: String
        if let chapters = attributes.chapters {
            lengthText = "\(chapters) ch"
        } else {
            lengthText = "Manga"
        }

        return VibeItem(
            id: id,
            title: attributes.title,
            subtitle: makeSubtitle(
                startDate: attributes.startDate,
                lengthText: lengthText,
                status: attributes.status
            ),
            imageURLString: attributes.poster?.bestURL,
            score: parseScore(from: attributes.ratingString),
            synopsis: attributes.synopsis ?? "No synopsis available for this title.",
            category: category,
            lengthInfo: lengthText
        )
    }
}

struct KitsuMangaAttributes: Codable {
    let title: String
    let synopsis: String?
    let ratingString: String?
    let startDate: String?
    let status: String?
    let chapters: Int?
    let poster: KitsuImage?

    enum CodingKeys: String, CodingKey {
        case title = "canonicalTitle"
        case synopsis
        case ratingString = "averageRating"
        case startDate
        case status
        case chapters = "chapterCount"
        case poster = "posterImage"
    }
}
