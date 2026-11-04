import Foundation

struct Clock: Identifiable, Codable, Hashable, Sendable {
    var id = UUID()
    var timeZoneID: String
    var name: String
    var code: String
    var showsInMenuBar: Bool

    init(timeZoneID: String, name: String? = nil, code: String? = nil, showsInMenuBar: Bool = false) {
        let city = name ?? TimeZoneCatalog.cityName(for: timeZoneID)
        self.timeZoneID = timeZoneID
        self.name = city
        self.code = code ?? TimeZoneCatalog.shortCode(for: city)
        self.showsInMenuBar = showsInMenuBar
    }

    var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .autoupdatingCurrent }

    static let defaults: [Clock] = [
        Clock(timeZoneID: "America/New_York", name: "New York", code: "NYC", showsInMenuBar: true),
        Clock(timeZoneID: "America/Los_Angeles", name: "San Francisco", code: "SF", showsInMenuBar: true),
        Clock(timeZoneID: "Asia/Tokyo", name: "Tokyo", code: "TYO"),
        Clock(timeZoneID: "Australia/Sydney", name: "Sydney", code: "SYD"),
    ]
}

/// Searchable list of cities / time zones.
enum TimeZoneCatalog {
    struct Entry: Identifiable, Hashable, Sendable {
        let city: String
        let timeZoneID: String
        let detail: String

        var id: String { "\(city)|\(timeZoneID)" }
    }

    static func cityName(for identifier: String) -> String {
        guard let last = identifier.split(separator: "/").last else { return identifier }
        return last.replacingOccurrences(of: "_", with: " ")
    }

    static func shortCode(for city: String) -> String {
        if let known = knownCodes[city] { return known }
        let letters = city.filter(\.isLetter)
        return String(letters.prefix(3)).uppercased()
    }

    /// Every IANA zone plus some well-known cities that share a zone.
    static let all: [Entry] = {
        var entries = TimeZone.knownTimeZoneIdentifiers.compactMap { id -> Entry? in
            let parts = id.split(separator: "/")
            guard parts.count >= 2, !id.hasPrefix("Etc/") else { return nil }
            return entry(city: cityName(for: id), timeZoneID: id)
        }
        entries.append(entry(city: "UTC", timeZoneID: "UTC"))
        entries += aliases.map { entry(city: $0.city, timeZoneID: $0.zone) }
        return entries.sorted { $0.city.localizedStandardCompare($1.city) == .orderedAscending }
    }()

    static let popular: [Entry] = [
        ("London", "Europe/London"), ("New York", "America/New_York"),
        ("San Francisco", "America/Los_Angeles"), ("Chicago", "America/Chicago"),
        ("Paris", "Europe/Paris"), ("Berlin", "Europe/Berlin"), ("Dubai", "Asia/Dubai"),
        ("Mumbai", "Asia/Kolkata"), ("Singapore", "Asia/Singapore"), ("Tokyo", "Asia/Tokyo"),
        ("Sydney", "Australia/Sydney"), ("UTC", "UTC"),
    ].map { entry(city: $0.0, timeZoneID: $0.1) }

    static func search(_ query: String) -> [Entry] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return popular }
        let matches = all.filter {
            $0.city.localizedCaseInsensitiveContains(q)
                || $0.detail.localizedCaseInsensitiveContains(q)
                || $0.timeZoneID.localizedCaseInsensitiveContains(q)
        }
        // Prefix matches on the city name first.
        return matches.sorted { a, b in
            let pa = a.city.lowercased().hasPrefix(q.lowercased())
            let pb = b.city.lowercased().hasPrefix(q.lowercased())
            if pa != pb { return pa }
            return a.city.localizedStandardCompare(b.city) == .orderedAscending
        }
    }

    private static func entry(city: String, timeZoneID: String) -> Entry {
        let tz = TimeZone(identifier: timeZoneID)
        let generic = tz?.localizedName(for: .generic, locale: .current) ?? timeZoneID
        let region = timeZoneID.split(separator: "/").first.map(String.init) ?? ""
        let detail = region.isEmpty || region == timeZoneID ? generic : "\(generic) · \(region)"
        return Entry(city: city, timeZoneID: timeZoneID, detail: detail)
    }

    private static let aliases: [(city: String, zone: String)] = [
        ("San Francisco", "America/Los_Angeles"), ("Seattle", "America/Los_Angeles"),
        ("Boston", "America/New_York"), ("Washington DC", "America/New_York"),
        ("Miami", "America/New_York"), ("Atlanta", "America/New_York"),
        ("Austin", "America/Chicago"), ("Dallas", "America/Chicago"),
        ("Montreal", "America/Toronto"), ("Beijing", "Asia/Shanghai"),
        ("Mumbai", "Asia/Kolkata"), ("Delhi", "Asia/Kolkata"), ("Bangalore", "Asia/Kolkata"),
        ("Edinburgh", "Europe/London"), ("Manchester", "Europe/London"),
        ("Bristol", "Europe/London"), ("Barcelona", "Europe/Madrid"),
        ("Munich", "Europe/Berlin"), ("Milan", "Europe/Rome"), ("Osaka", "Asia/Tokyo"),
        ("Abu Dhabi", "Asia/Dubai"), ("Cape Town", "Africa/Johannesburg"),
        ("Wellington", "Pacific/Auckland"),
    ]

    private static let knownCodes: [String: String] = [
        "New York": "NYC", "Los Angeles": "LA", "San Francisco": "SF", "London": "LDN",
        "Tokyo": "TYO", "Paris": "PAR", "Berlin": "BER", "Sydney": "SYD",
        "Singapore": "SIN", "Hong Kong": "HKG", "Dubai": "DXB", "Chicago": "CHI",
        "Toronto": "YYZ", "Mumbai": "BOM", "Washington DC": "DC", "Seattle": "SEA",
        "Boston": "BOS", "Amsterdam": "AMS", "Auckland": "AKL", "Sao Paulo": "GRU",
        "Mexico City": "MEX", "Shanghai": "SHA", "Beijing": "PEK", "Seoul": "SEL",
    ]
}
