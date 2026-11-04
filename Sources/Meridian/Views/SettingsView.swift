import SwiftUI

struct SettingsView: View {
    @Environment(ClockStore.self) private var store

    var body: some View {
        TabView {
            Tab("General", systemImage: "gearshape") {
                GeneralSettings()
            }
            Tab("Clocks", systemImage: "globe") {
                ClocksSettings()
            }
            Tab("Menu Bar", systemImage: "menubar.rectangle") {
                MenuBarSettings()
            }
        }
        .frame(width: 520, height: 440)
        .tint(store.theme.color)
    }
}

// MARK: - General

private struct GeneralSettings: View {
    @Environment(ClockStore.self) private var store

    var body: some View {
        @Bindable var store = store

        Form {
            Section("Time") {
                Toggle("Use 24-hour clock", isOn: $store.use24Hour)
                Toggle("Show seconds", isOn: $store.showSeconds)
            }

            Section("Appearance") {
                LabeledContent {
                    HStack(spacing: 8) {
                        ForEach(AccentTheme.allCases) { theme in
                            ThemeSwatch(theme: theme, isSelected: store.theme == theme) {
                                withAnimation(.smooth) { store.theme = theme }
                            }
                        }
                    }
                } label: {
                    Text("Accent colour")
                    Text(store.theme.name)
                        .contentTransition(.opacity)
                }
            }

            Section {
                Toggle("Open Meridian at login", isOn: $store.launchAtLogin)
            }
        }
        .formStyle(.grouped)
    }
}

private struct ThemeSwatch: View {
    let theme: AccentTheme
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(theme.swatch.gradient)
                .frame(width: 20, height: 20)
                .padding(3)
                .overlay {
                    Circle().strokeBorder(theme.swatch, lineWidth: 2).opacity(isSelected ? 1 : 0)
                }
        }
        .buttonStyle(.plain)
        .help("\(theme.name) — \(theme.note)")
        .accessibilityLabel(theme.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Clocks

struct ClocksSettings: View {
    @Environment(ClockStore.self) private var store
    @State private var showingPicker = false

    var body: some View {
        @Bindable var store = store

        Form {
            Section {
                TextField("Name", text: $store.localName, prompt: Text(store.automaticLocalName))
            } header: {
                Text("This Mac")
            } footer: {
                Text("Leave blank to use your time zone's city, \(store.automaticLocalName).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                if store.clocks.isEmpty {
                    Text("No clocks yet.")
                        .foregroundStyle(.secondary)
                }
                ForEach(store.clocks) { clock in
                    ClockEditorRow(clock: store.binding(for: clock.id)) {
                        withAnimation(.smooth) { store.remove(clock.id) }
                    }
                }
                .reorderable()
            } header: {
                Text("Drag to reorder. The code is what appears in the menu bar.")
            } footer: {
                HStack {
                    Spacer()
                    Button("Add Clock…", systemImage: "plus") { showingPicker = true }
                        .buttonStyle(.glass)
                }
            }
        }
        .formStyle(.grouped)
        .reorderContainer(for: Clock.self) { difference in
            store.applyReorder(difference)
        }
        .sheet(isPresented: $showingPicker) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Add a Clock").font(.title3.weight(.semibold))
                TimeZonePicker { entry in
                    store.add(entry)
                    showingPicker = false
                }
                HStack {
                    Spacer()
                    Button("Cancel", role: .cancel) { showingPicker = false }
                        .keyboardShortcut(.cancelAction)
                }
            }
            .padding(20)
            .frame(width: 400, height: 480)
            .tint(store.theme.color)
        }
    }
}

private struct ClockEditorRow: View {
    @Binding var clock: Clock
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "line.3.horizontal")
                .foregroundStyle(.tertiary)

            VStack(alignment: .leading, spacing: 2) {
                TextField("Name", text: $clock.name)
                    .labelsHidden()
                    .textFieldStyle(.plain)
                    .font(.body.weight(.medium))
                Text(clock.timeZoneID.replacingOccurrences(of: "_", with: " "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            TextField("Code", text: $clock.code)
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.center)
                .frame(width: 58)
                .onChange(of: clock.code) { _, new in
                    let cleaned = String(new.uppercased().prefix(5))
                    if cleaned != new { clock.code = cleaned }
                }
                .help("Short code shown in the menu bar")

            Toggle("Show in menu bar", isOn: $clock.showsInMenuBar)
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
                .help("Show in menu bar")

            Button(role: .destructive, action: onDelete) {
                Image(systemName: "minus.circle.fill")
                    .foregroundStyle(.red.opacity(0.85))
            }
            .buttonStyle(.plain)
            .help("Remove")
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Menu bar

struct MenuBarSettings: View {
    @Environment(ClockStore.self) private var store

    var body: some View {
        @Bindable var store = store

        Form {
            Section("Preview") {
                HStack {
                    Spacer()
                    MenuBarPreview(store: store)
                    Spacer()
                }
                .padding(.vertical, 6)
            }

            Section("Label") {
                Picker("Label style", selection: $store.menuBarStyle) {
                    ForEach(MenuBarStyle.allCases) { style in
                        Text(style.title).tag(style)
                    }
                }
                .pickerStyle(.tabs)

                Toggle("Show globe icon", isOn: $store.showMenuBarIcon)
            }

            Section("Shown in the menu bar") {
                ForEach(store.clocks) { clock in
                    Toggle(isOn: store.binding(for: clock.id).showsInMenuBar) {
                        HStack {
                            Text(clock.name)
                            Text(clock.code)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

private struct MenuBarPreview: View {
    let store: ClockStore

    var body: some View {
        let text = store.menuBarText
        HStack(spacing: 6) {
            if store.showMenuBarIcon || text.isEmpty {
                Image(systemName: "globe")
            }
            if !text.isEmpty {
                Text(text).monospacedDigit()
            }
        }
        .font(.system(size: 13, weight: .medium))
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .glassEffect(.regular, in: .capsule)
        .animation(.smooth, value: text)
    }
}
