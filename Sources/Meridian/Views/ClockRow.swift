import SwiftUI

/// One line in the popover: a small caption, the city, and its time.
/// Pass `nil` for the local clock.
struct ClockRow: View {
    @Environment(ClockStore.self) private var store
    let clock: Clock?
    @State private var isHovered = false

    var body: some View {
        let date = store.displayDate
        let local = store.localTimeZone
        let tz = clock?.timeZone ?? local
        let parts = TimeFormat.parts(date, in: tz, use24Hour: store.use24Hour, seconds: store.showSeconds)
        let isPlanning = store.timeOffset != 0

        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    glyph(date: date, tz: tz)
                    Text(caption(date: date, tz: tz, local: local))
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)

                Text(clock?.name ?? store.localDisplayName)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(parts.time)
                    .font(.system(size: 28, weight: .regular, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(isPlanning ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                if let period = parts.period {
                    Text(period)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
            .animation(.smooth, value: parts)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.primary.opacity(isHovered ? 0.06 : 0), in: .rect(cornerRadius: 12))
        .contentShape(.rect)
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .contextMenu {
            if let clock {
                Toggle("Show in Menu Bar", isOn: store.binding(for: clock.id).showsInMenuBar)
                Divider()
                Button("Remove", systemImage: "trash", role: .destructive) {
                    withAnimation(.smooth) { store.remove(clock.id) }
                }
            }
        }
    }

    @ViewBuilder
    private func glyph(date: Date, tz: TimeZone) -> some View {
        Group {
            if clock == nil {
                Image(systemName: "location.fill").foregroundStyle(.tint)
            } else if TimeFormat.isDaytime(date, in: tz) {
                Image(systemName: "sun.max.fill").foregroundStyle(Palette.sun)
            } else {
                Image(systemName: "moon.fill").foregroundStyle(Palette.moon)
            }
        }
        .font(.system(size: 9, weight: .semibold))
    }

    private func caption(date: Date, tz: TimeZone, local: TimeZone) -> String {
        guard clock != nil else { return TimeFormat.shortDate(date, in: local) }
        let day = TimeFormat.dayLabel(TimeFormat.dayDelta(date, tz: tz, local: local)) ?? "Today"
        return "\(day) · \(TimeFormat.offset(of: tz, from: local, at: date))"
    }
}
