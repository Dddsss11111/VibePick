import Foundation

// MARK: - Category

enum VibeCategory: Int, CaseIterable {
    case series = 0
    case movies = 1
    case manga = 2

    var title: String {
        switch self {
        case .series: return "Series"
        case .movies: return "Movies"
        case .manga:  return "Manga"
        }
    }

    var endpointPath: String {
        switch self {
        case .series, .movies: return "anime"
        case .manga:           return "manga"
        }
    }

    var kitsuSubtype: String? {
        switch self {
        case .series: return "TV"
        case .movies: return "movie"
        case .manga:  return nil
        }
    }
}

// MARK: - User Mood

enum UserMood: Int, CaseIterable {
    case chill = 0
    case hype = 1
    case deep = 2
    case warm = 3

    var title: String {
        switch self {
        case .chill: return "Chill"
        case .hype:  return "Hype"
        case .deep:  return "Deep"
        case .warm:  return "Warm"
        }
    }

    var hintText: String {
        switch self {
        case .chill: return "Cozy, light titles to unwind after a long day."
        case .hype:  return "High-energy action and epic battles to wake you up."
        case .deep:  return "Thought-provoking stories with strong drama and mystery."
        case .warm:  return "Heartfelt romance and uplifting emotional journeys."
        }
    }

    var kitsuCategory: String {
        switch self {
        case .chill: return "comedy"
        case .hype:  return "action"
        case .deep:  return "drama"
        case .warm:  return "romance"
        }
    }
}

// MARK: - View State

enum ViewState {
    case loading
    case loaded
    case error(String)
}

// MARK: - Vibe Profile

struct VibeProfile {
    var mood: UserMood
    var keyword: String
    var topRatedOnly: Bool

    static let defaultProfile = VibeProfile(
        mood: .chill,
        keyword: "",
        topRatedOnly: false
    )

    private static let moodKeywords: [String: UserMood] = [
        "tired": .chill,
        "cozy": .chill,
        "relax": .chill,
        "funny": .chill,
        "light": .chill,
        "action": .hype,
        "fight": .hype,
        "epic": .hype,
        "battle": .hype,
        "sad": .deep,
        "dark": .deep,
        "think": .deep,
        "mystery": .deep,
        "love": .warm,
        "romance": .warm,
        "cute": .warm
    ]

    static func detectMood(from text: String) -> UserMood? {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return moodKeywords[cleaned]
    }
}

// MARK: - Domain Model

struct VibeItem {
    let id: String
    let title: String
    let subtitle: String
    let imageURLString: String?
    let score: Double?
    let synopsis: String
    let category: VibeCategory
    let lengthInfo: String

    var formattedScore: String {
        guard let score = score else { return "★ N/A" }
        return String(format: "★ %.1f", score)
    }

    var matchPercent: Int {
        guard let score = score else { return 82 }
        let raw = Int((score / 10.0) * 100.0) + 4
        return min(max(raw, 70), 99)
    }

    var matchBadgeText: String {
        return "\(matchPercent)% match"
    }
}
