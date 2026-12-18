import Foundation

// MARK: - Kitsu Response

struct KitsuResponseDTO: Decodable {
    let data: [KitsuMediaDTO]
}

// MARK: - Kitsu Media

struct KitsuMediaDTO: Decodable {
    let id: String
    let attributes: KitsuAttributesDTO
}

struct KitsuAttributesDTO: Decodable {
    let canonicalTitle: String?
    let titles: KitsuTitlesDTO?
    let synopsis: String?
    let averageRating: String?
    let startDate: String?
    let status: String?
    let episodeCount: Int?
    let chapterCount: Int?
    let posterImage: KitsuPosterImageDTO?
}

struct KitsuTitlesDTO: Decodable {
    let en: String?
    let enJp: String?

    enum CodingKeys: String, CodingKey {
        case en
        case enJp = "en_jp"
    }
}

struct KitsuPosterImageDTO: Decodable {
    let small: String?
    let medium: String?
    let original: String?
}

// MARK: - VibeConvertible

extension KitsuMediaDTO: VibeConvertible {
    func toVibeItem(category: VibeCategory, profile: VibeProfile) -> VibeItem {
        let resolvedTitle = attributes.titles?.en
            ?? attributes.canonicalTitle
            ?? attributes.titles?.enJp
            ?? "Untitled"

        let score10: Double? = attributes.averageRating
            .flatMap { Double($0) }
            .map { ($0 / 10.0 * 10).rounded() / 10 }

        let year = attributes.startDate.map { String($0.prefix(4)) }

        let typeBadge: String
        let lengthText: String
        switch category {
        case .series:
            typeBadge = "Anime"
            lengthText = attributes.episodeCount.map { "\($0) eps" } ?? "Series"
        case .movies:
            typeBadge = "Anime Movie"
            lengthText = "Feature Film"
        case .manga:
            typeBadge = "Manga"
            lengthText = attributes.chapterCount.map { "\($0) ch" } ?? "Manga"
        }

        var subtitleParts = [typeBadge]
        if let year = year, !year.isEmpty {
            subtitleParts.append(year)
        }
        subtitleParts.append(lengthText)

        let cleanSynopsis = (attributes.synopsis ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let finalSynopsis = cleanSynopsis.isEmpty ? "No synopsis available." : cleanSynopsis

        let match = VibeMatcher.calculateScore(
            title: resolvedTitle,
            synopsis: finalSynopsis,
            genres: [profile.mood.kitsuCategory, typeBadge],
            rating: score10,
            profile: profile
        )

        return VibeItem(
            id: "kitsu-\(id)",
            title: resolvedTitle,
            subtitle: subtitleParts.joined(separator: " • "),
            synopsis: finalSynopsis,
            imageURLString: attributes.posterImage?.medium ?? attributes.posterImage?.small ?? attributes.posterImage?.original,
            score: score10,
            matchScore: match,
            category: category,
            source: .kitsu,
            lengthInfo: lengthText
        )
    }
}
