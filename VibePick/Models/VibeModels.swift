import Foundation

// MARK: - MediaSource

enum MediaSource: String, Codable {
    case kitsu = "Kitsu"
    case tvmaze = "TVMaze"
    case itunes = "iTunes"
}

// MARK: - ContentFormat

enum ContentFormat: Int, CaseIterable {
    case all = 0
    case liveAction = 1
    case anime = 2

    var title: String {
        switch self {
        case .all: return "All"
        case .liveAction: return "Live-Action"
        case .anime: return "Anime"
        }
    }
}

// MARK: - VibeSortOption

enum VibeSortOption: CaseIterable {
    case match
    case rating
    case title

    var title: String {
        switch self {
        case .match: return "Best Match"
        case .rating: return "Highest Rated"
        case .title: return "Title (A–Z)"
        }
    }
}

// MARK: - VibeCategory

enum VibeCategory: Int, CaseIterable, Codable {
    case series = 0
    case movies = 1
    case manga = 2

    var title: String {
        switch self {
        case .series: return "Series"
        case .movies: return "Movies"
        case .manga: return "Manga"
        }
    }
}

// MARK: - UserMood

enum UserMood: Int, CaseIterable {
    case chill = 0
    case hype = 1
    case deep = 2
    case warm = 3

    var title: String {
        switch self {
        case .chill: return "Chill"
        case .hype: return "Hype"
        case .deep: return "Deep"
        case .warm: return "Warm"
        }
    }

    var hintText: String {
        switch self {
        case .chill: return "Cozy, light titles to unwind after a long day."
        case .hype: return "High-energy action, adventure, and adrenaline."
        case .deep: return "Mind-bending mystery, drama, and psychological depth."
        case .warm: return "Heartwarming romance, friendship, and uplifting stories."
        }
    }

    var kitsuCategory: String {
        switch self {
        case .chill: return "slice-of-life"
        case .hype: return "action"
        case .deep: return "psychological"
        case .warm: return "romance"
        }
    }

    var tvmazeGenres: [String] {
        switch self {
        case .chill: return ["Comedy", "Adventure", "Family", "Music", "Travel"]
        case .hype: return ["Action", "Science-Fiction", "Adventure", "War", "Espionage"]
        case .deep: return ["Thriller", "Mystery", "Crime", "Drama", "Horror", "Supernatural"]
        case .warm: return ["Romance", "Family", "Comedy", "Drama", "Music"]
        }
    }

    var itunesQuery: String {
        switch self {
        case .chill: return "comedy"
        case .hype: return "action"
        case .deep: return "thriller"
        case .warm: return "romance"
        }
    }

    var matchKeywords: [String] {
        switch self {
        case .chill:
            return ["comedy", "slice", "cozy", "chill", "light", "relax", "fun", "daily", "sitcom", "adventure"]
        case .hype:
            return ["action", "battle", "fight", "adventure", "hero", "war", "sci-fi", "superhero", "fast", "epic"]
        case .deep:
            return ["thriller", "mystery", "psychological", "crime", "drama", "dark", "mind", "detective", "sci-fi"]
        case .warm:
            return ["romance", "love", "family", "friendship", "heart", "dream", "music", "hope", "warm"]
        }
    }
}

// MARK: - VibeProfile

struct VibeProfile {
    let mood: UserMood
    let keyword: String
    let topRatedOnly: Bool
    let format: ContentFormat

    static let defaultProfile = VibeProfile(
        mood: .chill,
        keyword: "",
        topRatedOnly: false,
        format: .all
    )

    static func detectMood(from text: String) -> UserMood? {
        let lower = text.lowercased()
        guard !lower.isEmpty else { return nil }

        let moodMap: [(UserMood, [String])] = [
            (.chill, ["tired", "chill", "relax", "cozy", "calm", "funny", "comedy", "light"]),
            (.hype, ["hype", "action", "fight", "battle", "fast", "epic", "war", "hero", "marvel"]),
            (.deep, ["deep", "dark", "sad", "mystery", "thriller", "crime", "smart", "mind", "space"]),
            (.warm, ["warm", "love", "romance", "cute", "sweet", "family", "friend", "happy"])
        ]

        for (mood, words) in moodMap {
            if words.contains(where: { lower.contains($0) }) {
                return mood
            }
        }
        return nil
    }
}

// MARK: - VibeItem

struct VibeItem: Codable {
    let id: String
    let title: String
    let subtitle: String
    let synopsis: String
    let imageURLString: String?
    let score: Double?
    let matchScore: Int
    let category: VibeCategory
    let source: MediaSource
    let lengthInfo: String

    var formattedScore: String {
        if let score = score {
            return String(format: "★ %.1f", score)
        }
        return source == .itunes ? "HD Film" : "★ N/A"
    }

    var matchBadgeText: String {
        return "\(matchScore)% match"
    }
}

// MARK: - VibeConvertible

protocol VibeConvertible {
    func toVibeItem(category: VibeCategory, profile: VibeProfile) -> VibeItem
}

// MARK: - VibeMatcher

enum VibeMatcher {
    static func calculateScore(
        title: String,
        synopsis: String,
        genres: [String],
        rating: Double?,
        profile: VibeProfile
    ) -> Int {
        var total = 62

        if let rating = rating {
            let ratingBonus = Int((rating - 5.0) * 4.5)
            total += max(0, min(20, ratingBonus))
        } else {
            total += 12
        }

        let searchable = ([title, synopsis] + genres).joined(separator: " ").lowercased()

        let moodHits = profile.mood.matchKeywords.filter { searchable.contains($0) }.count
        total += min(12, moodHits * 4)

        let trimmedKeyword = profile.keyword.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !trimmedKeyword.isEmpty {
            if title.lowercased().contains(trimmedKeyword) {
                total += 12
            } else if searchable.contains(trimmedKeyword) {
                total += 7
            }
        }

        return max(55, min(99, total))
    }
}

// MARK: - ViewState

enum ViewState {
    case loading
    case loaded
    case error(String)
}

// MARK: - NetworkError

enum NetworkError: Error {
    case invalidURL
    case requestFailed
    case invalidResponse
    case decodingFailed
    case noData

    var userMessage: String {
        switch self {
        case .invalidURL:
            return "Invalid request configuration."
        case .requestFailed:
            return "Could not connect to the server. Check your internet connection."
        case .invalidResponse:
            return "The server returned an unexpected response."
        case .decodingFailed:
            return "Could not read recommendations from the server."
        case .noData:
            return "No recommendations were received."
        }
    }
}
