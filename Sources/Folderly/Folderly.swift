import SwiftUI
import AppKit

final class FolderlyAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(
        _ notification: Notification
    ) {
        NSApp.setActivationPolicy(.regular)

        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)
            NSApp.windows.first?.makeKeyAndOrderFront(nil)
        }
    }

    func applicationDidBecomeActive(
        _ notification: Notification
    ) {
        NSApp.windows.first?.makeKeyAndOrderFront(nil)
    }
}

@main
struct FolderlyApp: App {
    @NSApplicationDelegateAdaptor(FolderlyAppDelegate.self)
    private var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowResizability(.contentSize)
    }
}

enum EditorStyle: String, CaseIterable, Identifiable {
    case monogram = "Monogram"
    case symbol = "Symbol"
    case folder = "Folder"

    var id: String { rawValue }
}

enum ApplyState: Equatable {
    case idle
    case applying
    case applied
}

struct IconPalette: Identifiable {
    let id: String
    let name: String
    let background: NSColor
    let foreground: NSColor
}

struct ContentView: View {
    @StateObject private var recentFoldersStore = RecentFoldersStore()
    @StateObject private var presetsStore = PresetsStore()

    @State private var selectedFolder: URL?
    @State private var isDropTargeted = false
    @State private var errorMessage: String?
    @State private var isCustomizing = false

    @State private var editorStyle: EditorStyle = .monogram
    @State private var selectedSymbol = "sparkles"

    @State private var backgroundColor = Color(
        nsColor: NSColor(
            calibratedRed: 0.18,
            green: 0.18,
            blue: 0.19,
            alpha: 1
        )
    )

    @State private var foregroundColor = Color.white

    @State private var selectedPaletteID: String? = "graphite"

    @State private var isShowingPresetSheet = false
    @State private var presetName = ""
    @FocusState private var isPresetNameFocused: Bool

    @State private var isShowingSymbolSheet = false
    @State private var symbolSearch = ""
    @FocusState private var isSymbolSearchFocused: Bool

    @State private var batchResultMessage: String?
    @State private var exportResultMessage: String?

    @State private var applyState: ApplyState = .idle
    @State private var iconRefreshToken = UUID()

    private let symbols = [
        "sparkles",
        "star",
        "bolt",
        "camera",
        "folder",
        "doc",
        "paintbrush",
        "terminal",
        "person",
        "heart"
    ]

    private let searchableSymbols = [
        "archivebox",
        "archivebox.fill",
        "arrow.clockwise",
        "arrow.counterclockwise",
        "arrow.down",
        "arrow.down.circle",
        "arrow.left",
        "arrow.right",
        "arrow.triangle.2.circlepath",
        "arrow.up",
        "arrow.up.circle",
        "bag",
        "bag.fill",
        "bell",
        "bell.fill",
        "bolt",
        "bolt.fill",
        "book",
        "book.fill",
        "bookmark",
        "bookmark.fill",
        "briefcase",
        "briefcase.fill",
        "calendar",
        "camera",
        "camera.fill",
        "cart",
        "cart.fill",
        "checkmark",
        "checkmark.circle",
        "checkmark.circle.fill",
        "circle.grid.2x2",
        "clock",
        "clock.fill",
        "cloud",
        "cloud.fill",
        "command",
        "creditcard",
        "creditcard.fill",
        "cube",
        "cube.fill",
        "desktopcomputer",
        "doc",
        "doc.fill",
        "doc.text",
        "doc.text.fill",
        "envelope",
        "envelope.fill",
        "eye",
        "eye.fill",
        "film",
        "film.fill",
        "flag",
        "flag.fill",
        "folder",
        "folder.fill",
        "gear",
        "gearshape",
        "gearshape.fill",
        "globe",
        "hammer",
        "hammer.fill",
        "heart",
        "heart.fill",
        "house",
        "house.fill",
        "key",
        "key.fill",
        "keyboard",
        "laptopcomputer",
        "leaf",
        "leaf.fill",
        "lightbulb",
        "lightbulb.fill",
        "link",
        "lock",
        "lock.fill",
        "magnifyingglass",
        "map",
        "map.fill",
        "moon",
        "moon.fill",
        "music.note",
        "paintbrush",
        "paintbrush.fill",
        "paperclip",
        "paperplane",
        "paperplane.fill",
        "pencil",
        "pencil.circle",
        "person",
        "person.fill",
        "person.2",
        "person.2.fill",
        "photo",
        "photo.fill",
        "pin",
        "pin.fill",
        "printer",
        "printer.fill",
        "shippingbox",
        "shippingbox.fill",
        "sparkles",
        "star",
        "star.fill",
        "sun.max",
        "sun.max.fill",
        "tag",
        "tag.fill",
        "terminal",
        "terminal.fill",
        "tray",
        "tray.fill",
        "trash",
        "trash.fill",
        "video",
        "video.fill",
        "wand.and.stars",
        "wrench",
        "wrench.fill"
    ]

    private var filteredSearchableSymbols: [String] {
        let available = searchableSymbols.filter {
            NSImage(
                systemSymbolName: $0,
                accessibilityDescription: nil
            ) != nil
        }

        let query = symbolSearch
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            .lowercased()

        guard !query.isEmpty else {
            return available
        }

        return available.filter {
            $0.lowercased().contains(query)
        }
    }

    private let palettes: [IconPalette] = [
        IconPalette(
            id: "graphite",
            name: "Graphite",
            background: NSColor(
                calibratedRed: 0.18,
                green: 0.18,
                blue: 0.19,
                alpha: 1
            ),
            foreground: .white
        ),

        IconPalette(
            id: "paper",
            name: "Paper",
            background: NSColor(
                calibratedRed: 0.89,
                green: 0.88,
                blue: 0.84,
                alpha: 1
            ),
            foreground: NSColor(
                calibratedRed: 0.13,
                green: 0.13,
                blue: 0.13,
                alpha: 1
            )
        ),

        IconPalette(
            id: "stone",
            name: "Stone",
            background: NSColor(
                calibratedRed: 0.38,
                green: 0.37,
                blue: 0.35,
                alpha: 1
            ),
            foreground: NSColor(
                calibratedWhite: 0.94,
                alpha: 1
            )
        ),

        IconPalette(
            id: "sage",
            name: "Sage",
            background: NSColor(
                calibratedRed: 0.35,
                green: 0.40,
                blue: 0.34,
                alpha: 1
            ),
            foreground: NSColor(
                calibratedRed: 0.94,
                green: 0.93,
                blue: 0.87,
                alpha: 1
            )
        ),

        IconPalette(
            id: "clay",
            name: "Clay",
            background: NSColor(
                calibratedRed: 0.49,
                green: 0.34,
                blue: 0.28,
                alpha: 1
            ),
            foreground: NSColor(
                calibratedRed: 0.96,
                green: 0.90,
                blue: 0.82,
                alpha: 1
            )
        ),

        IconPalette(
            id: "ink",
            name: "Ink",
            background: NSColor(
                calibratedRed: 0.08,
                green: 0.09,
                blue: 0.11,
                alpha: 1
            ),
            foreground: NSColor(
                calibratedRed: 0.72,
                green: 0.76,
                blue: 0.82,
                alpha: 1
            )
        )
    ]

    private var windowHeight: CGFloat {
        if selectedFolder == nil,
           !recentFoldersStore.folders.isEmpty {
            return 590
        }

        guard isCustomizing else {
            return 470
        }

        switch editorStyle {
        case .monogram:
            return 610

        case .symbol, .folder:
            return 700
        }
    }

    var body: some View {
        Group {
            if let selectedFolder {
                if isCustomizing {
                    editorView(for: selectedFolder)
                } else {
                    selectedFolderView(selectedFolder)
                }
            } else {
                emptyStateView
            }
        }
        .frame(
            minWidth: 450,
            idealWidth: 450,
            maxWidth: 450,
            minHeight: windowHeight,
            idealHeight: windowHeight,
            maxHeight: windowHeight
        )
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            recentFoldersStore.pruneMissingFolders()
        }
        .dropDestination(for: URL.self) { urls, _ in
            guard let url = urls.first else {
                return false
            }

            return selectFolder(url)
        } isTargeted: { targeted in
            isDropTargeted = targeted
        }
        .sheet(isPresented: $isShowingPresetSheet) {
            savePresetSheet
        }
        .sheet(isPresented: $isShowingSymbolSheet) {
            symbolSearchSheet
        }
        .alert(
            "Folderly",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { newValue in
                    if !newValue {
                        errorMessage = nil
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "")
        }
        .alert(
            "Batch Apply",
            isPresented: Binding(
                get: { batchResultMessage != nil },
                set: { newValue in
                    if !newValue {
                        batchResultMessage = nil
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {
                batchResultMessage = nil
            }
        } message: {
            Text(batchResultMessage ?? "")
        }
        .alert(
            "PNG Export",
            isPresented: Binding(
                get: { exportResultMessage != nil },
                set: { newValue in
                    if !newValue {
                        exportResultMessage = nil
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {
                exportResultMessage = nil
            }
        } message: {
            Text(exportResultMessage ?? "")
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 18) {
            Spacer()

            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(
                        isDropTargeted
                        ? Color.accentColor.opacity(0.12)
                        : Color.primary.opacity(0.045)
                    )
                    .frame(width: 116, height: 116)

                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(
                        isDropTargeted
                        ? Color.accentColor.opacity(0.65)
                        : Color.primary.opacity(0.10),
                        style: StrokeStyle(
                            lineWidth: 1,
                            dash: isDropTargeted ? [] : [6, 5]
                        )
                    )
                    .frame(width: 116, height: 116)

                Image(systemName: isDropTargeted ? "folder.badge.plus" : "folder")
                    .font(.system(size: 42, weight: .regular))
                    .foregroundStyle(
                        isDropTargeted
                        ? Color.accentColor
                        : Color.secondary
                    )
                    .symbolRenderingMode(.hierarchical)
            }

            VStack(spacing: 5) {
                Text(isDropTargeted ? "Drop it here" : "Drop a folder")
                    .font(.system(size: 18, weight: .semibold))

                Text("or choose one from Finder")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Button("Choose Folder") {
                chooseFolder()
            }
            .buttonStyle(.borderedProminent)

            if !recentFoldersStore.folders.isEmpty {
                recentFoldersSection
                    .padding(.top, 10)
            }

            Spacer()
        }
        .padding(26)
    }

    // MARK: - Recent Folders

    private var recentFoldersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("RECENT")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .tracking(0.55)

                Spacer()

                Button("Clear") {
                    recentFoldersStore.clear()
                }
                .buttonStyle(.plain)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
            }

            VStack(spacing: 0) {
                ForEach(
                    Array(recentFoldersStore.folders.enumerated()),
                    id: \.element.id
                ) { index, recentFolder in
                    recentFolderRow(recentFolder)

                    if index < recentFoldersStore.folders.count - 1 {
                        Divider()
                            .padding(.leading, 36)
                    }
                }
            }
            .background(
                RoundedRectangle(
                    cornerRadius: 11,
                    style: .continuous
                )
                .fill(Color.primary.opacity(0.03))
            )
        }
        .frame(maxWidth: 360)
    }

    private func recentFolderRow(
        _ recentFolder: RecentFolder
    ) -> some View {
        Button {
            if !selectFolder(recentFolder.url) {
                recentFoldersStore.remove(recentFolder)
            }
        } label: {
            HStack(spacing: 10) {
                Image(nsImage: folderIcon(for: recentFolder.url))
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 24, height: 24)

                VStack(alignment: .leading, spacing: 1) {
                    Text(recentFolder.name)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    Text(displayPath(for: recentFolder.url))
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 11)
            .frame(height: 42)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Selected Folder

    private func selectedFolderView(_ folder: URL) -> some View {
        VStack(spacing: 0) {
            topBar(
                title: "Folderly",
                leadingAction: {
                    selectedFolder = nil
                    isCustomizing = false
                },
                trailingAction: {
                    chooseFolder()
                }
            )

            Spacer()

            VStack(spacing: 14) {
                Image(nsImage: folderIcon(for: folder))
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 98, height: 98)
                    .id(iconRefreshToken)

                VStack(spacing: 4) {
                    Text(folder.lastPathComponent)
                        .font(.system(size: 20, weight: .semibold))
                        .lineLimit(1)
                        .truncationMode(.middle)

                    Text(displayPath(for: folder))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Label(
                    "Ready to customize",
                    systemImage: "checkmark.circle.fill"
                )
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
            }
            .frame(maxWidth: 320)

            Spacer()

            Divider()

            HStack {
                Button("Choose Another") {
                    chooseFolder()
                }

                Spacer()

                Button("Customize") {
                    applyState = .idle
                    isCustomizing = true
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
        }
    }

    // MARK: - Editor

    private func editorView(for folder: URL) -> some View {
        VStack(spacing: 0) {
            topBar(
                title: "Customize",
                leadingAction: {
                    isCustomizing = false
                    applyState = .idle
                },
                trailingAction: nil
            )

            VStack(spacing: 12) {
                editorPreview(for: folder)

                Picker("", selection: $editorStyle) {
                    ForEach(EditorStyle.allCases) { style in
                        Text(style.rawValue)
                            .tag(style)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 330)
                .onChange(of: editorStyle) {
                    applyState = .idle
                }

                if editorStyle == .symbol || editorStyle == .folder {
                    symbolPicker
                }

                presetPicker

                palettePicker

                appearanceControls

                folderRow(for: folder)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 22)
            .padding(.top, 4)
            .padding(.bottom, 12)

            Divider()

            bottomBar(for: folder)
        }
    }

    // MARK: - Preview

    private func editorPreview(for folder: URL) -> some View {
        VStack(spacing: 7) {
            ZStack {
                if editorStyle == .folder {
                    FolderPreviewShape()
                        .fill(backgroundColor)
                        .frame(width: 110, height: 88)

                    Image(systemName: selectedSymbol)
                        .font(.system(size: 21, weight: .regular))
                        .foregroundStyle(foregroundColor)
                        .offset(y: 7)
                } else {
                    RoundedRectangle(
                        cornerRadius: 18,
                        style: .continuous
                    )
                    .fill(backgroundColor)
                    .frame(width: 112, height: 112)

                    previewContent(for: folder)
                        .foregroundStyle(foregroundColor)
                }
            }
            .shadow(
                color: Color.black.opacity(0.10),
                radius: 10,
                y: 5
            )

            Text(folder.lastPathComponent)
                .font(.system(size: 14, weight: .semibold))
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: 280)
        }
    }

    @ViewBuilder
    private func previewContent(for folder: URL) -> some View {
        switch editorStyle {
        case .monogram:
            Text(monogram(for: folder))
                .font(
                    .system(
                        size: previewMonogramSize(for: folder),
                        weight: .medium,
                        design: .default
                    )
                )
                .tracking(
                    monogram(for: folder).count > 1
                    ? -1.2
                    : 0
                )

        case .symbol:
            Image(systemName: selectedSymbol)
                .font(.system(size: 36, weight: .regular))

        case .folder:
            EmptyView()
        }
    }

    private func previewMonogramSize(for folder: URL) -> CGFloat {
        monogram(for: folder).count > 1 ? 39 : 44
    }

    // MARK: - Symbol Picker

    private var symbolPicker: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                sectionTitle("Symbol")

                Spacer()

                Button {
                    symbolSearch = ""
                    isShowingSymbolSheet = true
                } label: {
                    Label(
                        "More Symbols…",
                        systemImage: "magnifyingglass"
                    )
                    .font(.system(size: 10, weight: .medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }

            HStack(spacing: 7) {
                ForEach(symbols.prefix(5), id: \.self) { symbol in
                    symbolButton(symbol)
                }
            }

            HStack(spacing: 7) {
                ForEach(symbols.suffix(5), id: \.self) { symbol in
                    symbolButton(symbol)
                }
            }
        }
    }

    private func symbolButton(_ symbol: String) -> some View {
        Button {
            selectedSymbol = symbol
            applyState = .idle
        } label: {
            ZStack {
                RoundedRectangle(
                    cornerRadius: 8,
                    style: .continuous
                )
                .fill(
                    selectedSymbol == symbol
                    ? Color.accentColor.opacity(0.13)
                    : Color.primary.opacity(0.025)
                )

                RoundedRectangle(
                    cornerRadius: 8,
                    style: .continuous
                )
                .strokeBorder(
                    selectedSymbol == symbol
                    ? Color.accentColor.opacity(0.65)
                    : Color.primary.opacity(0.06),
                    lineWidth: 1
                )

                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .regular))
            }
            .frame(height: 34)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Presets

    private var presetPicker: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                sectionTitle("Presets")

                Spacer()

                Button {
                    presetName = ""
                    isShowingPresetSheet = true
                } label: {
                    Label(
                        "Save",
                        systemImage: "plus"
                    )
                    .font(.system(size: 10, weight: .medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(
                    presetsStore.canAddPreset
                    ? Color.secondary
                    : Color.secondary.opacity(0.4)
                )
                .disabled(!presetsStore.canAddPreset)
                .help(
                    presetsStore.canAddPreset
                    ? "Save Current Style as Preset"
                    : "Maximum 8 presets"
                )
            }

            if presetsStore.presets.isEmpty {
                HStack {
                    Image(systemName: "square.stack")
                        .font(.system(size: 12))
                        .foregroundStyle(.tertiary)

                    Text("Save a style to reuse it on other folders.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)

                    Spacer()
                }
                .padding(.horizontal, 11)
                .frame(height: 38)
                .background(
                    RoundedRectangle(
                        cornerRadius: 9,
                        style: .continuous
                    )
                    .fill(Color.primary.opacity(0.025))
                )
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(presetsStore.presets) { preset in
                            presetButton(preset)
                        }
                    }
                }
            }
        }
    }

    private func presetButton(
        _ preset: IconPreset
    ) -> some View {
        Button {
            applyPreset(preset)
        } label: {
            HStack(spacing: 7) {
                ZStack {
                    RoundedRectangle(
                        cornerRadius: 6,
                        style: .continuous
                    )
                    .fill(
                        Color(
                            nsColor: preset.backgroundColor
                        )
                    )
                    .frame(width: 24, height: 24)

                    if preset.styleRawValue == EditorStyle.monogram.rawValue {
                        Text("Aa")
                            .font(.system(size: 8, weight: .medium))
                            .foregroundStyle(
                                Color(
                                    nsColor: preset.foregroundColor
                                )
                            )
                    } else {
                        Image(systemName: preset.symbol)
                            .font(.system(size: 9, weight: .regular))
                            .foregroundStyle(
                                Color(
                                    nsColor: preset.foregroundColor
                                )
                            )
                    }
                }

                Text(preset.name)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Button {
                    presetsStore.remove(preset)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
                .help("Delete Preset")
            }
            .padding(.horizontal, 8)
            .frame(height: 34)
            .background(
                RoundedRectangle(
                    cornerRadius: 8,
                    style: .continuous
                )
                .fill(Color.primary.opacity(0.03))
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: 8,
                    style: .continuous
                )
                .strokeBorder(
                    Color.primary.opacity(0.06),
                    lineWidth: 1
                )
            }
        }
        .buttonStyle(.plain)
    }

    private var savePresetSheet: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Save Preset")
                    .font(.system(size: 18, weight: .semibold))

                Text("Save the current style, symbol and colors for reuse.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            TextField(
                "Preset name",
                text: $presetName
            )
            .textFieldStyle(.roundedBorder)
            .focused($isPresetNameFocused)
            .onSubmit {
                saveCurrentPreset()
            }

            HStack {
                Button("Cancel") {
                    isPresetNameFocused = false
                    isShowingPresetSheet = false
                    presetName = ""
                }

                Spacer()

                Button("Save") {
                    saveCurrentPreset()
                }
                .buttonStyle(.borderedProminent)
                .disabled(
                    presetName
                        .trimmingCharacters(
                            in: .whitespacesAndNewlines
                        )
                        .isEmpty
                )
            }
        }
        .padding(22)
        .frame(width: 330)
        .onAppear {
            NSApp.activate(ignoringOtherApps: true)

            DispatchQueue.main.async {
                NSApp.keyWindow?.makeKey()
                NSApp.keyWindow?.makeFirstResponder(nil)

                DispatchQueue.main.async {
                    isPresetNameFocused = true
                }
            }
        }
    }

    private func saveCurrentPreset() {
        let cleanName = presetName
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        guard !cleanName.isEmpty else {
            return
        }

        let preset = IconPreset(
            name: cleanName,
            styleRawValue: editorStyle.rawValue,
            symbol: selectedSymbol,
            background: resolvedNSColor(backgroundColor),
            foreground: resolvedNSColor(foregroundColor)
        )

        guard presetsStore.add(preset) else {
            errorMessage = "Folderly supports up to 8 presets."
            return
        }

        presetName = ""
        isShowingPresetSheet = false
    }

    private func applyPreset(
        _ preset: IconPreset
    ) {
        guard let style = EditorStyle(
            rawValue: preset.styleRawValue
        ) else {
            return
        }

        editorStyle = style
        selectedSymbol = preset.symbol

        backgroundColor = Color(
            nsColor: preset.backgroundColor
        )

        foregroundColor = Color(
            nsColor: preset.foregroundColor
        )

        selectedPaletteID = nil
        applyState = .idle
    }

    // MARK: - Symbol Search

    private var symbolSearchSheet: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Choose Symbol")
                        .font(
                            .system(
                                size: 17,
                                weight: .semibold
                            )
                        )

                    Text("Search SF Symbols")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button("Done") {
                    isSymbolSearchFocused = false
                    isShowingSymbolSheet = false
                    symbolSearch = ""
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 18)
            .padding(.bottom, 12)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)

                TextField(
                    "Search symbols",
                    text: $symbolSearch
                )
                .textFieldStyle(.plain)
                .focused($isSymbolSearchFocused)

                if !symbolSearch.isEmpty {
                    Button {
                        symbolSearch = ""
                    } label: {
                        Image(
                            systemName: "xmark.circle.fill"
                        )
                        .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 11)
            .frame(height: 34)
            .background(
                RoundedRectangle(
                    cornerRadius: 9,
                    style: .continuous
                )
                .fill(Color.primary.opacity(0.045))
            )
            .padding(.horizontal, 18)
            .padding(.bottom, 12)

            Divider()

            if filteredSearchableSymbols.isEmpty {
                VStack(spacing: 8) {
                    Spacer()

                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 26))
                        .foregroundStyle(.tertiary)

                    Text("No symbols found")
                        .font(.system(size: 12, weight: .medium))

                    Text("Try another search.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)

                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(
                        columns: Array(
                            repeating: GridItem(
                                .flexible(),
                                spacing: 8
                            ),
                            count: 6
                        ),
                        spacing: 8
                    ) {
                        ForEach(
                            filteredSearchableSymbols,
                            id: \.self
                        ) { symbol in
                            searchableSymbolButton(symbol)
                        }
                    }
                    .padding(16)
                }
            }
        }
        .frame(
            width: 410,
            height: 440
        )
        .onAppear {
            NSApp.activate(
                ignoringOtherApps: true
            )

            DispatchQueue.main.async {
                isSymbolSearchFocused = true
            }
        }
    }

    private func searchableSymbolButton(
        _ symbol: String
    ) -> some View {
        Button {
            selectedSymbol = symbol
            applyState = .idle

            isSymbolSearchFocused = false
            isShowingSymbolSheet = false
            symbolSearch = ""
        } label: {
            ZStack {
                RoundedRectangle(
                    cornerRadius: 9,
                    style: .continuous
                )
                .fill(
                    selectedSymbol == symbol
                    ? Color.accentColor.opacity(0.14)
                    : Color.primary.opacity(0.025)
                )

                RoundedRectangle(
                    cornerRadius: 9,
                    style: .continuous
                )
                .strokeBorder(
                    selectedSymbol == symbol
                    ? Color.accentColor.opacity(0.70)
                    : Color.primary.opacity(0.06),
                    lineWidth: 1
                )

                Image(systemName: symbol)
                    .font(
                        .system(
                            size: 17,
                            weight: .regular
                        )
                    )
            }
            .frame(height: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(symbol)
    }

    // MARK: - Palette

    private var palettePicker: some View {
        VStack(alignment: .leading, spacing: 7) {
            sectionTitle("Palette")

            HStack(spacing: 10) {
                ForEach(palettes) { palette in
                    Button {
                        applyPalette(palette)
                    } label: {
                        ZStack {
                            Circle()
                                .fill(Color(nsColor: palette.background))
                                .frame(width: 28, height: 28)

                            Circle()
                                .strokeBorder(
                                    selectedPaletteID == palette.id
                                    ? Color.accentColor
                                    : Color.primary.opacity(0.10),
                                    lineWidth: selectedPaletteID == palette.id
                                    ? 2
                                    : 1
                                )
                                .frame(width: 34, height: 34)

                            Circle()
                                .fill(Color(nsColor: palette.foreground))
                                .frame(width: 8, height: 8)
                        }
                    }
                    .buttonStyle(.plain)
                    .help(palette.name)
                }

                Spacer()
            }
        }
    }

    private func applyPalette(_ palette: IconPalette) {
        backgroundColor = Color(nsColor: palette.background)
        foregroundColor = Color(nsColor: palette.foreground)
        selectedPaletteID = palette.id
        applyState = .idle
    }

    // MARK: - Appearance

    private var appearanceControls: some View {
        VStack(alignment: .leading, spacing: 7) {
            sectionTitle("Custom Colors")

            HStack(spacing: 8) {
                compactColorControl(
                    title: "Background",
                    color: $backgroundColor
                )

                compactColorControl(
                    title: "Foreground",
                    color: $foregroundColor
                )
            }
        }
    }

    private func compactColorControl(
        title: String,
        color: Binding<Color>
    ) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)

            Spacer()

            ColorPicker(
                "",
                selection: color,
                supportsOpacity: false
            )
            .labelsHidden()
            .onChange(of: color.wrappedValue) {
                selectedPaletteID = nil
                applyState = .idle
            }
        }
        .padding(.horizontal, 11)
        .frame(height: 36)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color.primary.opacity(0.03))
        )
    }

    // MARK: - Folder Row

    private func folderRow(for folder: URL) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            sectionTitle("Folder")

            HStack(spacing: 10) {
                Image(systemName: "folder")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 1) {
                    Text(folder.lastPathComponent)
                        .font(.system(size: 11, weight: .medium))
                        .lineLimit(1)
                        .truncationMode(.middle)

                    Text(displayPath(for: folder))
                        .font(.system(size: 9.5))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer()

                Button {
                    restoreDefaultIcon(for: folder)
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 11, weight: .medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Restore Default Icon")
            }
            .padding(.horizontal, 11)
            .frame(height: 46)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Color.primary.opacity(0.03))
            )
        }
    }

    // MARK: - Bottom Bar

    private func bottomBar(for folder: URL) -> some View {
        HStack {
            Button("Back") {
                isCustomizing = false
                applyState = .idle
            }

            Spacer()

            Button {
                exportPNG(for: folder)
            } label: {
                Label(
                    "Export PNG…",
                    systemImage: "square.and.arrow.up"
                )
            }
            .buttonStyle(.bordered)
            .help("Export the current icon as a PNG file")

            Button {
                chooseFoldersForBatchApply()
            } label: {
                Label(
                    "Apply to Multiple…",
                    systemImage: "square.stack.3d.up"
                )
            }
            .buttonStyle(.bordered)
            .help("Apply the current style to multiple folders")

            if applyState == .applied {
                Label(
                    "Applied",
                    systemImage: "checkmark.circle.fill"
                )
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.green)
            }

            Button {
                applyIcon(to: folder)
            } label: {
                switch applyState {
                case .idle:
                    Text("Apply Icon")

                case .applying:
                    ProgressView()
                        .controlSize(.small)

                case .applied:
                    Text("Apply Again")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(applyState == .applying)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }

    // MARK: - PNG Export

    private func exportPNG(
        for folder: URL
    ) {
        guard let image = renderIconImage(for: folder) else {
            errorMessage = "Folderly could not render this icon."
            return
        }

        guard let pngData = pngData(from: image) else {
            errorMessage = "Folderly could not create the PNG file."
            return
        }

        let panel = NSSavePanel()

        panel.title = "Export Folderly Icon"
        panel.prompt = "Export"
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.nameFieldStringValue =
            sanitizedExportFilename(
                for: folder
            ) + "-icon.png"

        if #available(macOS 12.0, *) {
            panel.allowedContentTypes = [.png]
        }

        guard panel.runModal() == .OK,
              let destination = panel.url else {
            return
        }

        do {
            try pngData.write(
                to: destination,
                options: .atomic
            )

            exportResultMessage =
                "Exported \(destination.lastPathComponent)."
        } catch {
            errorMessage =
                "Folderly could not save the PNG file."
        }
    }

    private func pngData(
        from image: NSImage
    ) -> Data? {
        let targetSize = NSSize(
            width: 1024,
            height: 1024
        )

        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: 1024,
            pixelsHigh: 1024,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            return nil
        }

        bitmap.size = targetSize

        NSGraphicsContext.saveGraphicsState()

        guard let context = NSGraphicsContext(
            bitmapImageRep: bitmap
        ) else {
            NSGraphicsContext.restoreGraphicsState()
            return nil
        }

        NSGraphicsContext.current = context

        context.imageInterpolation = .high

        NSColor.clear.setFill()

        NSBezierPath(
            rect: NSRect(
                origin: .zero,
                size: targetSize
            )
        )
        .fill()

        image.draw(
            in: NSRect(
                origin: .zero,
                size: targetSize
            ),
            from: NSRect(
                origin: .zero,
                size: image.size
            ),
            operation: .sourceOver,
            fraction: 1.0
        )

        context.flushGraphics()

        NSGraphicsContext.restoreGraphicsState()

        return bitmap.representation(
            using: .png,
            properties: [:]
        )
    }

    private func sanitizedExportFilename(
        for folder: URL
    ) -> String {
        let original = folder.lastPathComponent
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        let invalidCharacters = CharacterSet(
            charactersIn: "/:"
        )

        let components = original.components(
            separatedBy: invalidCharacters
        )

        let cleaned = components
            .joined(separator: "-")
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        return cleaned.isEmpty
            ? "Folderly"
            : cleaned
    }

    // MARK: - Batch Apply

    private func chooseFoldersForBatchApply() {
        let panel = NSOpenPanel()

        panel.title = "Apply to Multiple Folders"
        panel.prompt = "Apply"
        panel.message =
            "Choose the folders that should receive the current Folderly style."

        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.canCreateDirectories = false
        panel.resolvesAliases = true

        guard panel.runModal() == .OK else {
            return
        }

        let folders = panel.urls.map {
            $0.standardizedFileURL
        }

        guard !folders.isEmpty else {
            return
        }

        applyCurrentStyle(to: folders)
    }

    private func applyCurrentStyle(
        to folders: [URL]
    ) {
        var successCount = 0
        var failedFolders: [String] = []

        for folder in folders {
            guard isValidFolderForBatchApply(folder) else {
                failedFolders.append(folder.lastPathComponent)
                continue
            }

            guard let image = renderIconImage(for: folder) else {
                failedFolders.append(folder.lastPathComponent)
                continue
            }

            let success = NSWorkspace.shared.setIcon(
                image,
                forFile: folder.path,
                options: []
            )

            guard success else {
                failedFolders.append(folder.lastPathComponent)
                continue
            }

            NSWorkspace.shared.noteFileSystemChanged(
                folder.path
            )

            recentFoldersStore.add(folder)
            successCount += 1
        }

        iconRefreshToken = UUID()

        if successCount > 0 {
            applyState = .applied
        }

        if failedFolders.isEmpty {
            let noun =
                successCount == 1
                ? "folder"
                : "folders"

            batchResultMessage =
                "Applied the current style to \(successCount) \(noun)."
        } else {
            let failedNames = failedFolders.joined(
                separator: ", "
            )

            batchResultMessage =
                "Applied to \(successCount) folder(s). " +
                "Could not update: \(failedNames)."
        }
    }

    private func isValidFolderForBatchApply(
        _ folder: URL
    ) -> Bool {
        var isDirectory: ObjCBool = false

        let exists = FileManager.default.fileExists(
            atPath: folder.path,
            isDirectory: &isDirectory
        )

        guard exists,
              isDirectory.boolValue else {
            return false
        }

        return FileManager.default.isWritableFile(
            atPath: folder.path
        )
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 9.5, weight: .semibold))
            .foregroundStyle(.secondary)
            .tracking(0.55)
    }

    // MARK: - Icon Application

    private func applyIcon(to folder: URL) {
        applyState = .applying
        errorMessage = nil

        guard FileManager.default.fileExists(atPath: folder.path) else {
            applyState = .idle
            errorMessage = "The selected folder no longer exists."
            return
        }

        guard FileManager.default.isWritableFile(atPath: folder.path) else {
            applyState = .idle
            errorMessage =
                "Folderly does not have permission to modify this folder."
            return
        }

        guard let image = renderIconImage(for: folder) else {
            applyState = .idle
            errorMessage = "Folderly could not render this icon."
            return
        }

        let success = NSWorkspace.shared.setIcon(
            image,
            forFile: folder.path,
            options: []
        )

        guard success else {
            applyState = .idle
            errorMessage =
                "macOS could not apply the custom icon to this folder."
            return
        }

        NSWorkspace.shared.noteFileSystemChanged(folder.path)

        iconRefreshToken = UUID()
        applyState = .applied
    }

    private func restoreDefaultIcon(for folder: URL) {
        errorMessage = nil

        guard FileManager.default.fileExists(atPath: folder.path) else {
            errorMessage = "The selected folder no longer exists."
            return
        }

        guard FileManager.default.isWritableFile(atPath: folder.path) else {
            errorMessage =
                "Folderly does not have permission to modify this folder."
            return
        }

        let success = NSWorkspace.shared.setIcon(
            nil,
            forFile: folder.path,
            options: []
        )

        guard success else {
            errorMessage =
                "macOS could not restore the default folder icon."
            return
        }

        NSWorkspace.shared.noteFileSystemChanged(folder.path)

        iconRefreshToken = UUID()
        applyState = .idle
    }

    // MARK: - Icon Renderer

    private func renderIconImage(for folder: URL) -> NSImage? {
        let size = NSSize(width: 512, height: 512)
        let image = NSImage(size: size)

        image.lockFocus()

        defer {
            image.unlockFocus()
        }

        guard let context = NSGraphicsContext.current?.cgContext else {
            return nil
        }

        context.setAllowsAntialiasing(true)
        context.setShouldAntialias(true)

        let bounds = CGRect(
            x: 0,
            y: 0,
            width: 512,
            height: 512
        )

        context.clear(bounds)

        switch editorStyle {
        case .monogram:
            drawTileBackground(in: bounds)
            drawMonogram(
                monogram(for: folder),
                in: bounds
            )

        case .symbol:
            drawTileBackground(in: bounds)
            drawSymbol(
                selectedSymbol,
                in: bounds,
                symbolSize: 150
            )

        case .folder:
            drawFolderIcon(in: bounds)

            drawSymbol(
                selectedSymbol,
                in: CGRect(
                    x: 166,
                    y: 122,
                    width: 180,
                    height: 180
                ),
                symbolSize: 76
            )
        }

        image.isTemplate = false

        return image
    }

    private func drawTileBackground(in bounds: CGRect) {
        let rect = bounds.insetBy(
            dx: 62,
            dy: 62
        )

        let path = NSBezierPath(
            roundedRect: rect,
            xRadius: 66,
            yRadius: 66
        )

        resolvedNSColor(backgroundColor).setFill()
        path.fill()
    }

    private func drawFolderIcon(in bounds: CGRect) {
        let folderColor = resolvedNSColor(backgroundColor)

        let bodyRect = CGRect(
            x: 58,
            y: 82,
            width: 396,
            height: 302
        )

        let tabRect = CGRect(
            x: 82,
            y: 366,
            width: 156,
            height: 70
        )

        let tabPath = NSBezierPath()

        tabPath.move(
            to: CGPoint(
                x: tabRect.minX + 24,
                y: tabRect.minY
            )
        )

        tabPath.line(
            to: CGPoint(
                x: tabRect.minX + 24,
                y: tabRect.maxY - 22
            )
        )

        tabPath.curve(
            to: CGPoint(
                x: tabRect.minX + 46,
                y: tabRect.maxY
            ),
            controlPoint1: CGPoint(
                x: tabRect.minX + 24,
                y: tabRect.maxY - 8
            ),
            controlPoint2: CGPoint(
                x: tabRect.minX + 32,
                y: tabRect.maxY
            )
        )

        tabPath.line(
            to: CGPoint(
                x: tabRect.maxX - 26,
                y: tabRect.maxY
            )
        )

        tabPath.curve(
            to: CGPoint(
                x: tabRect.maxX,
                y: tabRect.maxY - 26
            ),
            controlPoint1: CGPoint(
                x: tabRect.maxX - 10,
                y: tabRect.maxY
            ),
            controlPoint2: CGPoint(
                x: tabRect.maxX,
                y: tabRect.maxY - 10
            )
        )

        tabPath.line(
            to: CGPoint(
                x: tabRect.maxX,
                y: tabRect.minY
            )
        )

        tabPath.close()

        let tabColor =
            folderColor.blended(
                withFraction: 0.08,
                of: .white
            ) ?? folderColor

        tabColor.setFill()
        tabPath.fill()

        let bodyPath = NSBezierPath(
            roundedRect: bodyRect,
            xRadius: 54,
            yRadius: 54
        )

        folderColor.setFill()
        bodyPath.fill()

        let highlightRect = CGRect(
            x: bodyRect.minX + 18,
            y: bodyRect.maxY - 42,
            width: bodyRect.width - 36,
            height: 18
        )

        let highlightPath = NSBezierPath(
            roundedRect: highlightRect,
            xRadius: 9,
            yRadius: 9
        )

        NSColor.white
            .withAlphaComponent(0.07)
            .setFill()

        highlightPath.fill()
    }

    private func drawMonogram(
        _ text: String,
        in bounds: CGRect
    ) {
        let fontSize: CGFloat =
            text.count > 1
            ? 150
            : 172

        let font = NSFont.systemFont(
            ofSize: fontSize,
            weight: .medium
        )

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center

        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: resolvedNSColor(foregroundColor),
            .kern: text.count > 1 ? -5.0 : 0,
            .paragraphStyle: paragraphStyle
        ]

        let attributedString = NSAttributedString(
            string: text,
            attributes: attributes
        )

        let textSize = attributedString.size()

        let textRect = CGRect(
            x: bounds.midX - textSize.width / 2,
            y: bounds.midY - textSize.height / 2 - 6,
            width: textSize.width,
            height: textSize.height
        )

        attributedString.draw(in: textRect)
    }

    private func drawSymbol(
        _ symbol: String,
        in bounds: CGRect,
        symbolSize: CGFloat
    ) {
        guard let baseImage = NSImage(
            systemSymbolName: symbol,
            accessibilityDescription: nil
        ) else {
            return
        }

        let configuration = NSImage.SymbolConfiguration(
            pointSize: symbolSize,
            weight: .regular
        )

        let configured =
            baseImage.withSymbolConfiguration(configuration)
            ?? baseImage

        let tinted = configured.tinted(
            with: resolvedNSColor(foregroundColor)
        )

        let symbolBounds = tinted.size

        guard symbolBounds.width > 0,
              symbolBounds.height > 0 else {
            return
        }

        let maxWidth = bounds.width * 0.56
        let maxHeight = bounds.height * 0.56

        let scale = min(
            maxWidth / symbolBounds.width,
            maxHeight / symbolBounds.height
        )

        let width = symbolBounds.width * scale
        let height = symbolBounds.height * scale

        let target = CGRect(
            x: bounds.midX - width / 2,
            y: bounds.midY - height / 2 - 2,
            width: width,
            height: height
        )

        tinted.draw(
            in: target,
            from: .zero,
            operation: .sourceOver,
            fraction: 1
        )
    }

    // MARK: - Top Bar

    private func topBar(
        title: String,
        leadingAction: @escaping () -> Void,
        trailingAction: (() -> Void)?
    ) -> some View {
        HStack {
            Button(action: leadingAction) {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)

            Spacer()

            Text(title)
                .font(.system(size: 13, weight: .semibold))

            Spacer()

            if let trailingAction {
                Button(action: trailingAction) {
                    Image(systemName: "folder.badge.plus")
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            } else {
                Color.clear
                    .frame(width: 14, height: 14)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 8)
    }

    // MARK: - Folder Selection

    private func chooseFolder() {
        let panel = NSOpenPanel()

        panel.title = "Choose a Folder"
        panel.prompt = "Choose"
        panel.message =
            "Select the folder you want to customize."

        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        panel.resolvesAliases = true

        if panel.runModal() == .OK,
           let url = panel.url {
            _ = selectFolder(url)
        }
    }

    @discardableResult
    private func selectFolder(_ url: URL) -> Bool {
        let normalizedURL = url.standardizedFileURL

        do {
            let values = try normalizedURL.resourceValues(
                forKeys: [.isDirectoryKey]
            )

            guard values.isDirectory == true else {
                errorMessage =
                    "Please choose a folder, not a file."
                return false
            }

            selectedFolder = normalizedURL
            recentFoldersStore.add(normalizedURL)

            isCustomizing = false
            applyState = .idle
            errorMessage = nil

            return true
        } catch {
            errorMessage =
                "Folderly could not open that folder."
            return false
        }
    }

    // MARK: - Helpers

    private func folderIcon(for folder: URL) -> NSImage {
        let icon = NSWorkspace.shared.icon(
            forFile: folder.path
        )

        icon.size = NSSize(
            width: 256,
            height: 256
        )

        return icon
    }

    private func displayPath(for folder: URL) -> String {
        let homePath =
            FileManager.default
                .homeDirectoryForCurrentUser
                .path

        let folderPath = folder.path

        if folderPath == homePath {
            return "~"
        }

        if folderPath.hasPrefix(homePath + "/") {
            return "~" + folderPath.dropFirst(homePath.count)
        }

        return folderPath
    }

    private func monogram(for folder: URL) -> String {
        let name = folder
            .lastPathComponent
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        guard !name.isEmpty else {
            return "F"
        }

        let words = name.split {
            $0 == " " || $0 == "-" || $0 == "_"
        }

        if words.count >= 2 {
            let first = words[0].prefix(1)
            let second = words[1].prefix(1)

            return (first + second).uppercased()
        }

        return String(name.prefix(1)).uppercased()
    }

    private func resolvedNSColor(
        _ color: Color
    ) -> NSColor {
        NSColor(color)
    }
}

// MARK: - Folder Preview Shape

struct FolderPreviewShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()

        let tabWidth = rect.width * 0.43
        let tabHeight = rect.height * 0.25
        let bodyTop =
            rect.minY + tabHeight * 0.72

        path.move(
            to: CGPoint(
                x: rect.minX + rect.width * 0.08,
                y: bodyTop
            )
        )

        path.addLine(
            to: CGPoint(
                x: rect.minX + rect.width * 0.08,
                y: rect.minY + tabHeight * 0.35
            )
        )

        path.addQuadCurve(
            to: CGPoint(
                x: rect.minX + rect.width * 0.15,
                y: rect.minY
            ),
            control: CGPoint(
                x: rect.minX + rect.width * 0.08,
                y: rect.minY
            )
        )

        path.addLine(
            to: CGPoint(
                x: rect.minX + tabWidth,
                y: rect.minY
            )
        )

        path.addQuadCurve(
            to: CGPoint(
                x: rect.minX + tabWidth + rect.width * 0.08,
                y: bodyTop
            ),
            control: CGPoint(
                x: rect.minX + tabWidth + rect.width * 0.04,
                y: rect.minY
            )
        )

        path.addLine(
            to: CGPoint(
                x: rect.maxX - rect.width * 0.08,
                y: bodyTop
            )
        )

        path.addQuadCurve(
            to: CGPoint(
                x: rect.maxX,
                y: bodyTop + rect.height * 0.12
            ),
            control: CGPoint(
                x: rect.maxX,
                y: bodyTop
            )
        )

        path.addLine(
            to: CGPoint(
                x: rect.maxX,
                y: rect.maxY - rect.height * 0.14
            )
        )

        path.addQuadCurve(
            to: CGPoint(
                x: rect.maxX - rect.width * 0.10,
                y: rect.maxY
            ),
            control: CGPoint(
                x: rect.maxX,
                y: rect.maxY
            )
        )

        path.addLine(
            to: CGPoint(
                x: rect.minX + rect.width * 0.10,
                y: rect.maxY
            )
        )

        path.addQuadCurve(
            to: CGPoint(
                x: rect.minX,
                y: rect.maxY - rect.height * 0.14
            ),
            control: CGPoint(
                x: rect.minX,
                y: rect.maxY
            )
        )

        path.addLine(
            to: CGPoint(
                x: rect.minX,
                y: bodyTop + rect.height * 0.12
            )
        )

        path.addQuadCurve(
            to: CGPoint(
                x: rect.minX + rect.width * 0.08,
                y: bodyTop
            ),
            control: CGPoint(
                x: rect.minX,
                y: bodyTop
            )
        )

        path.closeSubpath()

        return path
    }
}

// MARK: - NSImage Tinting

private extension NSImage {
    func tinted(with color: NSColor) -> NSImage {
        let image =
            self.copy() as? NSImage
            ?? self

        image.lockFocus()

        color.set()

        let rect = NSRect(
            origin: .zero,
            size: image.size
        )

        rect.fill(using: .sourceAtop)

        image.unlockFocus()

        return image
    }
}
