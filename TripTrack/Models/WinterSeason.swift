import Foundation

/// Seasonal timing rules for the Winter / New Year theme and Rewind 2026.
///
/// Pure functions accepting `date` and `calendar` so unit tests can exercise
/// every boundary (Dec 14 vs Dec 15, Dec 31 vs Jan 1, Jan 15 vs Jan 16)
/// without depending on wall-clock time.
enum WinterSeason {
    /// True during the holiday window: Dec 15 – Jan 15 inclusive.
    static func isActive(
        date: Date = Date(),
        calendar: Calendar = .current,
        arguments: [String] = ProcessInfo.processInfo.arguments
    ) -> Bool {
        #if DEBUG
        if arguments.contains("-debug-winter-theme") { return true }
        if arguments.contains("-disable-winter-theme") { return false }
        #endif
        // Never alter pixel-baseline UI screenshot tests unless explicitly asked.
        if isUITestLaunch(arguments) { return false }
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)
        return (month == 12 && day >= 15) || (month == 1 && day <= 15)
    }

    /// Prominent Rewind 2026 entry card on the «Я» tab:
    /// Dec 15, 2026 through Jan 31, 2027. After that, Rewind 2026 remains
    /// permanently reachable from «Статистика».
    static func showsRewind2026Banner(
        date: Date = Date(),
        calendar: Calendar = .current,
        arguments: [String] = ProcessInfo.processInfo.arguments
    ) -> Bool {
        #if DEBUG
        if arguments.contains("-debug-rewind-2026") { return true }
        #endif
        if isUITestLaunch(arguments) { return false }
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = comps.year, let month = comps.month, let day = comps.day else { return false }
        if year == 2026 { return month == 12 && day >= 15 }
        if year == 2027 { return month == 1 && day <= 31 }
        return false
    }

    /// Rewind 2026 is permanently available in Stats from Dec 15, 2026 onward.
    static func isRewind2026Available(
        date: Date = Date(),
        calendar: Calendar = .current,
        arguments: [String] = ProcessInfo.processInfo.arguments
    ) -> Bool {
        #if DEBUG
        if arguments.contains("-debug-rewind-2026") { return true }
        #endif
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = comps.year, let month = comps.month, let day = comps.day else { return false }
        if year > 2026 { return true }
        return year == 2026 && month == 12 && day >= 15
    }

    /// Before Jan 1, 2027 the year is still in progress ("Your 2026 so far");
    /// from Jan 1, 2027 onward it becomes the finalized "2026 Rewind".
    static func isRewind2026Finalized(
        date: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        calendar.component(.year, from: date) >= 2027
    }

    private static func isUITestLaunch(_ arguments: [String]) -> Bool {
        #if DEBUG
        return arguments.contains("-ui-testing") || arguments.contains(where: { $0.hasPrefix("-seed-") })
        #else
        return false
        #endif
    }
}
