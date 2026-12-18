import Foundation

/// Verified 2026 TripTrack community snapshot (read-only production query,
/// Dec 18, 2026, excluding admin/test accounts; zero PII).
///
/// Because cloud sync is optional in TripTrack, these numbers are an honest
/// lower bound of what riders actually shared in 2026 — the real total across
/// offline phones is even bigger.
enum Rewind2026CommunityStats {
    /// Non-admin community accounts on TripTrack in 2026.
    static let communityAccounts: Int = 218

    /// Completed trips synced in 2026.
    static let syncedTrips: Int = 2_040

    /// Total distance synced in 2026, stored in metres so every UI surface
    /// formats it through `Measure` in the reader's preferred unit.
    static let totalDistanceMetres: Double = 103_688_000

    /// Distinct regions visited by the community in 2026.
    static let distinctRegions: Int = 86

    /// Exact country count once verified from production coordinates; nil falls
    /// back cleanly to `distinctRegions` so we never display an unverified guess.
    static let verifiedCountriesCount: Int? = nil

    /// Earth equatorial circumference in metres (40,075 km), used for the
    /// playful "2.6× around the Earth" community comparison.
    static let earthCircumferenceMetres: Double = 40_075_000

    static var earthLaps: Double {
        totalDistanceMetres / earthCircumferenceMetres
    }
}
