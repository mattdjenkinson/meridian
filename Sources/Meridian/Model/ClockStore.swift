import AppKit
import Foundation
import Observation
import ServiceManagement
import SwiftUI

@MainActor
@Observable
final class ClockStore {
    // MARK: Persisted settings

    var clocks: [Clock] { didSet { saveClocks() } }
    var use24Hour: Bool { didSet { defaults.set(use24Hour, forKey: Keys.use24Hour) } }
    var showSeconds: Bool {
        didSet {
            defaults.set(showSeconds, forKey: Keys.showSeconds)
            restartTicker()
        }
    }
    var menuBarStyle: MenuBarStyle { didSet { defaults.set(menuBarStyle.rawValue, forKey: Keys.menuBarStyle) } }
    var showMenuBarIcon: Bool { didSet { defaults.set(showMenuBarIcon, forKey: Keys.showMenuBarIcon) } }
    var theme: AccentTheme { didSet { defaults.set(theme.rawValue, forKey: Keys.theme) } }
    /// Custom name for the local clock. Empty means "use the time zone's city".
    var localName: String { didSet { defaults.set(localName, forKey: Keys.localName) } }

    // MARK: Live state

    /// Updates every second while the popover is open or seconds are shown,
    /// otherwise once a minute.
    private(set) var now = Date()
    /// Only changes on minute boundaries, so the menu bar doesn't redraw every second.
    private(set) var currentMinute = Date()
    /// "Plan ahead" offset applied to the popover, in seconds.
    var timeOffset: TimeInterval = 0

    /// Set by the popover. While it's closed the app only wakes once a minute.
    @ObservationIgnored var isPopoverVisible = false {
        didSet {
            guard isPopoverVisible != oldValue else { return }
            tick()
            restartTicker()
        }
    }

    var displayDate: Date { now.addingTimeInterval(timeOffset) }
    var localTimeZone: TimeZone { .autoupdatingCurrent }

    /// The city macOS's time zone is named after, e.g. "London" for Europe/London.
    var automaticLocalName: String { TimeZoneCatalog.cityName(for: localTimeZone.identifier) }

    var localDisplayName: String {
        let trimmed = localName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? automaticLocalName : trimmed
    }

    private let defaults = UserDefaults.standard
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var systemObservers: [NSObjectProtocol] = []

    init() {
        let d = UserDefaults.standard
        if let data = d.data(forKey: Keys.clocks),
           let saved = try? JSONDecoder().decode([Clock].self, from: data) {
            clocks = saved
        } else {
            clocks = Clock.defaults
        }
        use24Hour = d.object(forKey: Keys.use24Hour) as? Bool ?? TimeFormat.localePrefers24Hour
        showSeconds = d.bool(forKey: Keys.showSeconds)
        menuBarStyle = d.string(forKey: Keys.menuBarStyle).flatMap(MenuBarStyle.init) ?? .code
        showMenuBarIcon = d.object(forKey: Keys.showMenuBarIcon) as? Bool ?? false
        theme = d.string(forKey: Keys.theme).flatMap { AccentTheme(stored: $0) } ?? .default
        localName = d.string(forKey: Keys.localName) ?? ""
        tick()
        restartTicker()
        observeSystemChanges()
    }

    // MARK: Menu bar

    var menuBarText: String {
        let date = showSeconds ? now : currentMinute
        return clocks.filter(\.showsInMenuBar).map { clock in
            let time = TimeFormat.compact(date, in: clock.timeZone, use24Hour: use24Hour, seconds: showSeconds)
            switch menuBarStyle {
            case .code: return "\(clock.code) \(time)"
            case .city: return "\(clock.name) \(time)"
            case .timeOnly: return time
            }
        }
        .joined(separator: "   ")
    }

    // MARK: Editing

    func add(_ entry: TimeZoneCatalog.Entry) {
        clocks.append(Clock(timeZoneID: entry.timeZoneID, name: entry.city))
    }

    func remove(_ id: Clock.ID) {
        clocks.removeAll { $0.id == id }
    }

    func binding(for id: Clock.ID) -> Binding<Clock> {
        Binding(
            get: { [weak self] in
                self?.clocks.first { $0.id == id } ?? Clock(timeZoneID: "UTC")
            },
            set: { [weak self] newValue in
                guard let self, let i = clocks.firstIndex(where: { $0.id == id }) else { return }
                clocks[i] = newValue
            }
        )
    }

    func applyReorder(_ difference: ReorderDifference<Clock.ID, ReorderableSingleCollectionIdentifier>) {
        let sources = Set(difference.sources)
        let moving = clocks.filter { sources.contains($0.id) }
        var remaining = clocks.filter { !sources.contains($0.id) }
        switch difference.destination.position {
        case .before(let target):
            let index = remaining.firstIndex { $0.id == target } ?? remaining.endIndex
            remaining.insert(contentsOf: moving, at: index)
        case .end:
            remaining.append(contentsOf: moving)
        }
        withAnimation(.smooth) { clocks = remaining }
    }

    // MARK: Launch at login

    var launchAtLogin: Bool {
        get {
            access(keyPath: \.launchAtLogin)
            return SMAppService.mainApp.status == .enabled
        }
        set {
            withMutation(keyPath: \.launchAtLogin) {
                do {
                    if newValue { try SMAppService.mainApp.register() }
                    else { try SMAppService.mainApp.unregister() }
                } catch {
                    NSLog("Meridian: launch at login change failed: \(error)")
                }
            }
        }
    }

    // MARK: Private

    private func tick() {
        let date = Date()
        now = date
        let minute = Date(timeIntervalSinceReferenceDate: (date.timeIntervalSinceReferenceDate / 60).rounded(.down) * 60)
        if minute != currentMinute { currentMinute = minute }
    }

    private var needsSecondTicks: Bool { isPopoverVisible || showSeconds }

    /// Sleeps until just after the next whole second or minute, depending on what's visible.
    private func restartTicker() {
        ticker?.cancel()
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                let unit: TimeInterval = self?.needsSecondTicks == true ? 1 : 60
                let t = Date().timeIntervalSinceReferenceDate
                let wait = (t / unit).rounded(.down) * unit + unit + 0.02 - t
                try? await Task.sleep(for: .seconds(wait))
                guard !Task.isCancelled else { return }
                self?.tick()
            }
        }
    }

    /// A once-a-minute timer can drift after sleep or a clock change, so resync then.
    private func observeSystemChanges() {
        let resync: @Sendable (Notification) -> Void = { [weak self] _ in
            MainActor.assumeIsolated {
                self?.tick()
                self?.restartTicker()
            }
        }
        let center = NotificationCenter.default
        systemObservers = [
            NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.didWakeNotification, object: nil, queue: .main, using: resync),
            center.addObserver(forName: .NSSystemClockDidChange, object: nil, queue: .main, using: resync),
            center.addObserver(forName: .NSSystemTimeZoneDidChange, object: nil, queue: .main, using: resync),
        ]
    }

    private func saveClocks() {
        if let data = try? JSONEncoder().encode(clocks) {
            defaults.set(data, forKey: Keys.clocks)
        }
    }

    private enum Keys {
        static let clocks = "clocks"
        static let use24Hour = "use24Hour"
        static let showSeconds = "showSeconds"
        static let menuBarStyle = "menuBarStyle"
        static let showMenuBarIcon = "showMenuBarIcon"
        static let theme = "theme"
        static let localName = "localName"
    }
}
