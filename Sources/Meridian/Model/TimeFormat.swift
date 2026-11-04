import Foundation

@MainActor
enum TimeFormat {
    struct Parts: Equatable {
        var time: String
        var period: String?
    }

    static func parts(_ date: Date, in tz: TimeZone, use24Hour: Bool, seconds: Bool) -> Parts {
        let pattern = (use24Hour ? "HH:mm" : "h:mm") + (seconds ? ":ss" : "")
        let time = formatter(pattern, tz).string(from: date)
        let period = use24Hour ? nil : formatter("a", tz).string(from: date)
        return Parts(time: time, period: period)
    }

    /// Compact form for the menu bar, e.g. "14:32" or "2:32pm".
    static func compact(_ date: Date, in tz: TimeZone, use24Hour: Bool, seconds: Bool) -> String {
        let p = parts(date, in: tz, use24Hour: use24Hour, seconds: seconds)
        return p.time + (p.period?.lowercased() ?? "")
    }

    static func shortDate(_ date: Date, in tz: TimeZone) -> String {
        formatter("EEEE d MMM", tz).string(from: date)
    }

    /// "+5h", "−3h 30m" or "Same time" relative to the local zone.
    static func offset(of tz: TimeZone, from local: TimeZone, at date: Date) -> String {
        let diff = tz.secondsFromGMT(for: date) - local.secondsFromGMT(for: date)
        guard diff != 0 else { return "Same time" }
        return signedDuration(TimeInterval(diff))
    }

    static func signedDuration(_ interval: TimeInterval) -> String {
        let total = Int(interval.rounded())
        let sign = total > 0 ? "+" : "−"
        let h = abs(total) / 3600
        let m = (abs(total) % 3600) / 60
        switch (h, m) {
        case (0, _): return "\(sign)\(m)m"
        case (_, 0): return "\(sign)\(h)h"
        default: return "\(sign)\(h)h \(m)m"
        }
    }

    /// Calendar-day difference between `tz` and `local` at `date` (−1, 0, +1).
    static func dayDelta(_ date: Date, tz: TimeZone, local: TimeZone) -> Int {
        func dayStamp(_ zone: TimeZone) -> Date? {
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = zone
            var utc = Calendar(identifier: .gregorian)
            utc.timeZone = .gmt
            return utc.date(from: cal.dateComponents([.year, .month, .day], from: date))
        }
        guard let a = dayStamp(tz), let b = dayStamp(local) else { return 0 }
        return Int((a.timeIntervalSince(b) / 86_400).rounded())
    }

    static func dayLabel(_ delta: Int) -> String? {
        switch delta {
        case 0: nil
        case 1: "Tomorrow"
        case -1: "Yesterday"
        default: delta > 0 ? "+\(delta) days" : "\(delta) days"
        }
    }

    /// Fraction of the day elapsed in `tz`, 0...1.
    static func dayFraction(_ date: Date, in tz: TimeZone) -> Double {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let c = cal.dateComponents([.hour, .minute, .second], from: date)
        let seconds = (c.hour ?? 0) * 3600 + (c.minute ?? 0) * 60 + (c.second ?? 0)
        return Double(seconds) / 86_400
    }

    static func isDaytime(_ date: Date, in tz: TimeZone) -> Bool {
        let f = dayFraction(date, in: tz)
        return f >= 0.25 && f < 0.75
    }

    static var localePrefers24Hour: Bool {
        let format = DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .current) ?? ""
        return !format.contains("a")
    }

    private static var cache: [String: DateFormatter] = [:]

    private static func formatter(_ pattern: String, _ tz: TimeZone) -> DateFormatter {
        let key = "\(pattern)|\(tz.identifier)"
        if let cached = cache[key] { return cached }
        let f = DateFormatter()
        f.locale = .current
        f.timeZone = TimeZone(identifier: tz.identifier) ?? tz
        f.dateFormat = pattern
        cache[key] = f
        return f
    }
}
