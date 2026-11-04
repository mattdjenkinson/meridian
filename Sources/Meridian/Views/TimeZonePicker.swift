import SwiftUI

struct TimeZonePicker: View {
    var onPick: (TimeZoneCatalog.Entry) -> Void

    @Environment(ClockStore.self) private var store
    @State private var query = ""
    @State private var hovered: String?
    @FocusState private var searchFocused: Bool

    private var results: [TimeZoneCatalog.Entry] { TimeZoneCatalog.search(query) }

    var body: some View {
        let results = results

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search cities or time zones", text: $query)
                    .textFieldStyle(.plain)
                    .focused($searchFocused)
                    .onSubmit { if let first = results.first { onPick(first) } }
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .glassEffect(.regular, in: .capsule)

            Text(query.isEmpty ? "Popular" : results.isEmpty ? "No matches" : "\(results.count) results")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)

            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(results) { entry in
                        row(entry)
                    }
                }
            }
            .scrollIndicators(.automatic)
        }
        .onAppear { searchFocused = true }
    }

    private func row(_ entry: TimeZoneCatalog.Entry) -> some View {
        let tz = TimeZone(identifier: entry.timeZoneID) ?? .gmt
        let time = TimeFormat.compact(store.now, in: tz, use24Hour: store.use24Hour, seconds: false)
        let isHovered = hovered == entry.id

        return Button {
            onPick(entry)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(entry.city)
                        .font(.system(size: 13, weight: .semibold))
                    Text(entry.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Text(time)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                Image(systemName: "plus.circle.fill")
                    .foregroundStyle(.tint)
                    .opacity(isHovered ? 1 : 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .contentShape(.rect)
            .background(Color.primary.opacity(isHovered ? 0.06 : 0), in: .rect(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .onHover { inside in
            if inside { hovered = entry.id } else if hovered == entry.id { hovered = nil }
        }
    }
}
