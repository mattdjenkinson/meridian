import AppKit
import SwiftUI

struct PopoverView: View {
    @Environment(ClockStore.self) private var store
    @Environment(\.openSettings) private var openSettings
    @State private var isAdding = false
    @State private var listHeight: CGFloat = 0

    var body: some View {
        VStack(spacing: 10) {
            if isAdding {
                TimeZonePicker { entry in
                    store.add(entry)
                    withAnimation(.smooth) { isAdding = false }
                }
                .frame(height: 380)
                .transition(.blurReplace)
            } else {
                clockList
                    .transition(.blurReplace)
            }
            toolbar
        }
        .padding(10)
        .frame(width: 320)
        .tint(store.theme.color)
        .onAppear { store.isPopoverVisible = true }
        .onDisappear {
            store.isPopoverVisible = false
            store.timeOffset = 0
            isAdding = false
        }
    }

    // MARK: List

    private var clockList: some View {
        ScrollView {
            VStack(spacing: 2) {
                ClockRow(clock: nil)
                ForEach(store.clocks) { clock in
                    ClockRow(clock: clock)
                }
                if store.clocks.isEmpty {
                    Text("Add a city with +")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 14)
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { listHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.never)
        .frame(height: min(max(listHeight, 1), 440))
    }

    // MARK: Toolbar

    private var toolbar: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                GlassIconButton(systemName: isAdding ? "xmark" : "plus",
                                help: isAdding ? "Cancel" : "Add a clock") {
                    withAnimation(.smooth) { isAdding.toggle() }
                }
                .keyboardShortcut("n")

                if isAdding {
                    Spacer()
                } else {
                    PlannerBar()
                }

                moreMenu
            }
        }
        .background {
            // Keyboard shortcuts for actions that live in the menu.
            Group {
                Button("Settings", action: showSettings).keyboardShortcut(",")
                Button("Quit") { NSApp.terminate(nil) }.keyboardShortcut("q")
            }
            .opacity(0)
            .allowsHitTesting(false)
        }
    }

    private var moreMenu: some View {
        Menu {
            Button("Settings…", systemImage: "gearshape", action: showSettings)
            Divider()
            Button("Quit Meridian", systemImage: "power") { NSApp.terminate(nil) }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 13, weight: .semibold))
                .frame(width: 34, height: 34)
                .contentShape(.circle)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .glassEffect(.regular.interactive(), in: .circle)
        .help("More")
    }

    private func showSettings() {
        NSApp.activate()
        openSettings()
    }
}

/// A round, untinted Liquid Glass button.
private struct GlassIconButton: View {
    let systemName: String
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 34, height: 34)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .help(help)
    }
}

/// "Plan ahead": shifts every clock up to 12 hours either way.
private struct PlannerBar: View {
    @Environment(ClockStore.self) private var store

    var body: some View {
        let hours = Binding(
            get: { store.timeOffset / 3600 },
            // Snap to 15-minute steps without drawing tick marks.
            set: { store.timeOffset = ($0 * 4).rounded() / 4 * 3600 }
        )
        let isPlanning = store.timeOffset != 0

        HStack(spacing: 8) {
            Slider(value: hours, in: -12...12)
                .controlSize(.mini)
            Button {
                withAnimation(.smooth) { store.timeOffset = 0 }
            } label: {
                Text(isPlanning ? TimeFormat.signedDuration(store.timeOffset) : "Now")
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(isPlanning ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                    .frame(minWidth: 46, alignment: .trailing)
                    .contentTransition(.numericText())
            }
            .buttonStyle(.plain)
            .disabled(!isPlanning)
        }
        .padding(.leading, 14)
        .padding(.trailing, 12)
        .frame(height: 34)
        .glassEffect(.regular, in: .capsule)
        .help("Slide to see the times later or earlier today")
    }
}
