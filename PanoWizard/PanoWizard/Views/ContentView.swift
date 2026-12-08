import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @Bindable var model: AppModel
    let projectName: String?
    let projectDirectoryURL: URL?
    @State private var columnVisibility = NavigationSplitViewVisibility.all
    @State private var confirmsRemoveAllImages = false
    @State private var exportController = PanoramaExportController()
    @State private var retouchPatchPresentation: RetouchPatchPresentation?
    @State private var isLittlePlanetPresented = false
    @State private var showsAdjustmentInspectorInPreview = false
    @State private var showsOriginalAdjustments = false
    @AppStorage("PanoWizard.ProjectWindow.sidebarWidth")
    private var savedSidebarWidth = 300.0

    var body: some View {
        ZStack {
            Group {
                    NavigationSplitView(columnVisibility: $columnVisibility) {
                        PanoramaSidebar(model: model)
                            .onGeometryChange(for: CGFloat.self) { geometry in
                                geometry.size.width
                            } action: { width in
                                persistSidebarWidth(width)
                            }
                            .navigationSplitViewColumnWidth(
                                min: 220,
                                ideal: min(max(savedSidebarWidth, 220), 520),
                                max: 520
                            )
                    } detail: {
                        detailWorkspace
                    }
                    .navigationSplitViewStyle(.balanced)
            }
            .disabled(
                retouchPatchPresentation != nil || isLittlePlanetPresented
            )

            if let presentation = retouchPatchPresentation {
                Color.black.opacity(0.48)
                    .ignoresSafeArea()
                retouchPatchDialog(presentation)
                    .panoWizardDialogSurface()
                    .padding(18)
            } else if isLittlePlanetPresented,
                      let panoramaURL = model.currentPanoramaURL {
                Color.black.opacity(0.48)
                    .ignoresSafeArea()
                LittlePlanetExportSheet(
                    panoramaURL: panoramaURL,
                    adjustments: model.panoramaAdjustments,
                    projectDirectoryURL: projectDirectoryURL,
                    lastExportSettings: model.project.littlePlanetSettings,
                    onExport: { model.project.setLittlePlanetSettings($0) },
                    onDismiss: { isLittlePlanetPresented = false }
                )
                .panoWizardDialogSurface()
                .padding(18)
            }
        }
        .frame(
            minWidth: minimumContentWidth,
            minHeight: 600,
            alignment: .topLeading
        )
        .focusedSceneValue(
            \.panoramaCommandActions,
            PanoramaCommandActions(
                canOpenProjectViews: !model.project.images.isEmpty,
                canShowPanorama: model.stitchedResultURL != nil,
                canStitch: model.canStitch,
                createPanorama: model.stitch,
                showPreview: { model.selection = .panorama },
                showRetouch: { model.selection = .retouch },
                showExport: { model.selection = .export }
            )
        )
        .focusedSceneValue(
            \.imagesCommandActions,
            ImagesCommandActions(
                canNavigateImage: model.selection == .retouch
                    ? model.currentPanoramaURL != nil
                    : model.selectedPreviewURL != nil,
                canAddImages: model.canAddSourceImages,
                hasImages: model.canAddSourceImages && !model.project.images.isEmpty,
                addImages: {
                    model.importsEquirectangularImage = false
                    model.isImporterPresented = true
                },
                removeAllImages: { confirmsRemoveAllImages = true }
            )
        )
        .focusedSceneValue(
            \.sourceMaskCommandActions,
            SourceMaskCommandActions(
                canUndo: model.canUndoMask,
                undo: model.undoMask
            )
        )
        .alert("Create Panorama?", isPresented: $model.confirmsDiscardRetouchForStitch) {
            Button("Cancel", role: .cancel) {}
            Button("Create Panorama", role: .destructive) {
                model.stitchDiscardingRetouch()
            }
        } message: {
            Text("Creating a new panorama will remove all retouch patches, including disabled patches. This cannot be undone.")
        }
        .alert("Remove All Images?", isPresented: $confirmsRemoveAllImages) {
            Button("Cancel", role: .cancel) {}
            Button("Remove All", role: .destructive) { model.removeAllSourceImages() }
        } message: {
            Text("Remove all source images and the generated panorama from this project? Original files will remain on disk.")
        }
        .fileImporter(
            isPresented: $model.isImporterPresented,
            allowedContentTypes: model.importsEquirectangularImage ? [.png, .jpeg] : [.image],
            allowsMultipleSelection: !model.importsEquirectangularImage
        ) { result in
            if case .success(let urls) = result {
                if model.importsEquirectangularImage, let url = urls.first {
                    model.importEquirectangularImage(from: url)
                } else {
                    model.importURLs(urls)
                }
            }
        }
        .fileDialogDefaultDirectory(projectDirectoryURL ?? model.sourceDirectoryURL)
        .alert("Could Not Import Equirectangular Image", isPresented: Binding(
            get: { model.panoramaImportError != nil },
            set: { if !$0 { model.panoramaImportError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.panoramaImportError ?? "Unknown error")
        }
        .sheet(isPresented: stitchPresentation) {
            PanoramaStitchProgressSheet(model: model)
        }
        .onChange(of: model.selection) {
            showsOriginalAdjustments = false
        }
        .onChange(of: model.currentPanoramaURL) {
            guard model.currentPanoramaURL == nil else { return }
            showsAdjustmentInspectorInPreview = false
            showsOriginalAdjustments = false
        }
    }

    private var stitchPresentation: Binding<Bool> {
        Binding(
            get: { model.phase == .stitching },
            set: { isPresented in
                if !isPresented, model.phase == .stitching {
                    model.cancelStitch()
                }
            }
        )
    }

    private var detailWorkspace: some View {
        DetailWorkspace(showsControls: showsWorkspaceToolRow) {
            workspaceToolRow
        } content: {
            ZStack {
                if model.canAddSourceImages, model.project.images.isEmpty,
                   model.currentPanoramaURL == nil {
                    EmptyProjectWelcomeView(
                        addImages: {
                            model.importsEquirectangularImage = false
                            model.isImporterPresented = true
                        },
                        addEquirectangularImage: {
                            model.importsEquirectangularImage = true
                            model.isImporterPresented = true
                        }
                    )
                    .disabled(model.phase != .ready)
                } else if model.selection == .export {
                    PanoramaExportView(
                        model: model,
                        controller: exportController,
                        projectName: projectName,
                        projectDirectoryURL: projectDirectoryURL,
                        presentLittlePlanet: {
                            isLittlePlanetPresented = true
                        }
                    )
                } else if model.selection == .retouch {
                    PanoramaRetouchView(
                        model: model,
                        projectDirectoryURL: projectDirectoryURL,
                        presentPatch: { retouchPatchPresentation = $0 }
                    )
                } else {
                    previewWorkspace
                }
            }
        } status: {
            StatusBar(model: model)
        }
        .alert("Panorama Could Not Be Created", isPresented: stitchFailureAlertIsPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.phase.failureDetails ?? "An unknown error occurred.")
        }
        .alert("Panorama Created with Skipped Images", isPresented: stitchWarningAlertIsPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.lastStitchWarning ?? "Some supplemental images were skipped.")
        }
    }

    private var stitchFailureAlertIsPresented: Binding<Bool> {
        Binding(
            get: { model.isStitchFailure },
            set: { isPresented in
                if !isPresented, model.isStitchFailure {
                    model.phase = .ready
                }
            }
        )
    }

    private var stitchWarningAlertIsPresented: Binding<Bool> {
        Binding(
            get: { model.lastStitchWarning != nil },
            set: { isPresented in
                if !isPresented {
                    model.lastStitchWarning = nil
                }
            }
        )
    }

    @ViewBuilder
    private func retouchPatchDialog(
        _ presentation: RetouchPatchPresentation
    ) -> some View {
        switch presentation.kind {
        case .ai:
            AIRetouchSheet(
                model: model,
                viewpoint: presentation.viewpoint,
                replacingPatch: presentation.replacingPatch,
                onDismiss: { retouchPatchPresentation = nil }
            )
        case .manual:
            ManualRetouchSheet(
                model: model,
                viewpoint: presentation.viewpoint,
                replacingPatch: presentation.replacingPatch,
                projectDirectoryURL: projectDirectoryURL,
                onDismiss: { retouchPatchPresentation = nil }
            )
        }
    }

    private var previewWorkspace: some View {
        HStack(spacing: 0) {
            PanoramaPreview(
                panorama: model.panorama,
                imageURL: model.selectedPreviewURL,
                isStitched: model.isShowingStitchedPanorama,
                adjustments: previewAdjustments,
                selectedSource: model.selectedSourceImage,
                maskData: model.selectedSourceImage.flatMap {
                    model.maskDataByImageID[$0.id]
                },
                protectedMaskData: model.selectedSourceImage.flatMap {
                    model.protectedMaskDataByImageID[$0.id]
                },
                maskTool: model.sourceMaskTool,
                maskIntent: model.sourceMaskIntent,
                initialViewpoint: model.panoramaViewpoint,
                onViewpointChange: model.setPanoramaViewpoint,
                canCreate: model.canStitch,
                createPanorama: model.stitch,
                onMasksChange: { red, green in
                    guard let image = model.selectedSourceImage else { return }
                    model.setSourceMasks(red: red, green: green, for: image.id)
                }
            )
            .frame(minWidth: 400, maxWidth: .infinity, maxHeight: .infinity)

            if model.isShowingStitchedPanorama
                && showsAdjustmentInspectorInPreview {
                Divider()

                PanoramaAdjustPanel(
                    model: model,
                    showsOriginal: $showsOriginalAdjustments
                )
                .frame(width: 260)
                .frame(maxHeight: .infinity)
                .background(Color(nsColor: .windowBackgroundColor))
            }
        }
        .frame(
            minWidth: isAdjustmentInspectorVisible ? 680 : 400,
            alignment: .leading
        )
    }

    private var isAdjustmentInspectorVisible: Bool {
        model.isShowingStitchedPanorama && showsAdjustmentInspectorInPreview
    }

    private var minimumContentWidth: CGFloat {
        isAdjustmentInspectorVisible ? 940 : 900
    }

    private func persistSidebarWidth(_ width: CGFloat) {
        let clampedWidth = min(max(Double(width), 220), 520)
        guard abs(savedSidebarWidth - clampedWidth) >= 1 else {
            return
        }
        savedSidebarWidth = clampedWidth
    }

    private var workspaceToolRow: some View {
        HStack(spacing: 6) {
            toolbarCenter
            Spacer(minLength: 0)
            if model.isShowingStitchedPanorama {
                Button {
                    toggleAdjustmentInspector()
                } label: {
                    Label("Adjustments", systemImage: "slider.horizontal.3")
                }
                .buttonStyle(MaskToolbarButtonStyle(
                    isSelected: showsAdjustmentInspectorInPreview,
                    showsTitle: true
                ))
                .help("Show or hide panorama adjustments")
            }
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var toolbarCenter: some View {
        HStack(spacing: 6) {
            if model.selectedSourceImage != nil {
                sourceMaskToolbarCenter
            }
        }
    }

    @ViewBuilder
    private var sourceMaskToolbarCenter: some View {
        HStack(spacing: 5) {
            HStack(spacing: 8) {
                Button {
                    model.sourceMaskTool = .brush
                } label: {
                    Label("Paint", systemImage: "paintbrush.pointed")
                }
                .buttonStyle(MaskToolbarButtonStyle(
                    isSelected: model.sourceMaskTool == .brush,
                    showsTitle: true
                ))
                .help("Option-drag to paint; Command-Option-drag to erase")

                Button {
                    model.sourceMaskTool = .lasso
                } label: {
                    Label("Lasso", systemImage: "point.3.connected.trianglepath.dotted")
                }
                .buttonStyle(MaskToolbarButtonStyle(
                    isSelected: model.sourceMaskTool == .lasso,
                    showsTitle: true
                ))
                .help("Option-click or drag to outline; Return, double-click or click the first point to fill; Backspace removes the last step; Esc cancels")
            }

            maskToolbarDivider

            HStack(spacing: 8) {
                Button {
                    model.sourceMaskIntent = .exclude
                } label: {
                    Label {
                        Text("Exclude")
                    } icon: {
                        Image(systemName: "circle.fill")
                            .foregroundStyle(.red)
                    }
                }
                .buttonStyle(MaskToolbarButtonStyle(
                    isSelected: model.sourceMaskIntent == .exclude,
                    showsTitle: true
                ))
                .help("Exclude")

                Button {
                    model.sourceMaskIntent = .protect
                } label: {
                    Label {
                        Text("Include")
                    } icon: {
                        Image(systemName: "circle.fill")
                            .foregroundStyle(.green)
                    }
                }
                .buttonStyle(MaskToolbarButtonStyle(
                    isSelected: model.sourceMaskIntent == .protect,
                    showsTitle: true
                ))
                .help("Include")
            }

            maskToolbarDivider

            HStack(spacing: 2) {
                Button {
                    model.invertSelectedMask()
                } label: {
                    Label("Invert", systemImage: "circle.lefthalf.filled")
                }
                .buttonStyle(MaskToolbarButtonStyle(showsTitle: true))
                .help("Invert the current mask")

                Button(role: .destructive) {
                    model.clearSelectedMask()
                } label: {
                    Label("Clear", systemImage: "trash")
                }
                .buttonStyle(MaskToolbarButtonStyle(showsTitle: true))
                .disabled(selectedMaskData == nil)
                .help("Clear current mask")
            }

            maskToolbarDivider

            Button {
                guard let image = model.selectedSourceImage else { return }
                model.rotateSourceImageLeft(image.id)
            } label: {
                Label("Rotate", systemImage: "rotate.left")
            }
            .buttonStyle(MaskToolbarButtonStyle(showsTitle: true))
            .help("Rotate the image 90° counterclockwise")
        }
    }

    private var maskToolbarDivider: some View {
        Divider()
            .frame(height: 18)
            .padding(.horizontal, 3)
    }

    private var selectedMaskData: Data? {
        guard let image = model.selectedSourceImage else { return nil }
        return model.maskData(for: image.id)
    }

    private var showsWorkspaceToolRow: Bool {
        model.isShowingStitchedPanorama
            || model.selectedSourceImage != nil
    }

    private var previewAdjustments: PanoramaAdjustments {
        showsOriginalAdjustments && showsAdjustmentInspectorInPreview
            ? .neutral
            : model.panoramaAdjustments
    }

    private func toggleAdjustmentInspector() {
        guard model.currentPanoramaURL != nil else { return }
        showsAdjustmentInspectorInPreview.toggle()
        if !showsAdjustmentInspectorInPreview {
            showsOriginalAdjustments = false
        }
    }

}

private struct PanoramaStitchProgressSheet: View {
    @Bindable var model: AppModel

    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.small)

            VStack(spacing: 4) {
                Text(model.stitchStage.isEmpty
                    ? "Creating panorama…"
                    : model.stitchStage)
                    .font(.headline)
                Text("This may take a few minutes.")
                    .foregroundStyle(.secondary)
            }

            Button("Cancel", role: .cancel) {
                model.cancelStitch()
            }
            .keyboardShortcut(.cancelAction)
        }
        .padding(24)
        .frame(width: 320)
        .interactiveDismissDisabled()
    }
}

private struct MaskToolbarButtonStyle: ButtonStyle {
    var isSelected = false
    var showsTitle = false

    func makeBody(configuration: Configuration) -> some View {
        MaskToolbarButtonBody(
            configuration: configuration,
            isSelected: isSelected,
            showsTitle: showsTitle
        )
    }
}

private struct MaskToolbarButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let isSelected: Bool
    let showsTitle: Bool

    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovering = false

    var body: some View {
        styledLabel
            .foregroundStyle(.primary)
            .background(
                backgroundColor,
                in: RoundedRectangle(cornerRadius: cornerRadius)
            )
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(borderColor, lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius))
            .opacity(isEnabled ? 1 : 0.42)
            .onHover { hovering in
                guard isEnabled else { return }
                isHovering = hovering
            }
            .animation(.easeOut(duration: 0.12), value: isHovering)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }

    @ViewBuilder
    private var styledLabel: some View {
        if showsTitle {
            configuration.label
                .labelStyle(.titleAndIcon)
                .font(.system(size: 13, weight: .medium))
                .lineLimit(1)
                .padding(.horizontal, 11)
                .frame(height: 32)
        } else {
            configuration.label
                .labelStyle(.iconOnly)
                .font(.system(size: 14, weight: .medium))
                .frame(width: 32, height: 32)
        }
    }

    private var cornerRadius: CGFloat {
        showsTitle ? 16 : 6
    }

    private var backgroundColor: Color {
        if configuration.isPressed {
            return Color.primary.opacity(0.18)
        }
        if isSelected {
            return Color.primary.opacity(0.14)
        }
        return Color.primary.opacity(isHovering ? 0.1 : 0.055)
    }

    private var borderColor: Color {
        if isSelected {
            return Color.primary.opacity(0.3)
        }
        return Color.primary.opacity(isHovering ? 0.24 : 0.12)
    }
}
