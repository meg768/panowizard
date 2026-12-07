import AppKit
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

@MainActor
@Observable
final class PanoramaExportController {
    var jpegQuality = 0.98
    var maximumWidth = 0
    var errorMessage: String?
    var isExporting = false
}

enum PanoramaImageFormat: String, CaseIterable, Sendable {
    case jpeg = "JPEG"
    case png = "PNG"
    case psd = "PSD"

    var contentType: UTType {
        switch self {
        case .jpeg: .jpeg
        case .png: .png
        case .psd: UTType(importedAs: "com.adobe.photoshop-image")
        }
    }

    var filenameExtension: String {
        switch self {
        case .jpeg: "jpg"
        case .png: "png"
        case .psd: "psd"
        }
    }
}

struct PanoramaExportView: View {
    @AppStorage("PanoWizard.HTMLExport.size")
    private var htmlSize = HTMLPanoramaSize.original

    @AppStorage("PanoWizard.HTMLExport.jpegQuality")
    private var htmlJPEGQuality = 0.82

    @AppStorage(HTMLNavigationPreferences.invertDragDirection)
    private var invertDragDirection = false
    @AppStorage(HTMLNavigationPreferences.invertScrollZoom)
    private var invertScrollZoom = false

    @State private var showingPublish = false

    @Bindable var model: AppModel
    @Bindable var controller: PanoramaExportController
    let projectName: String?
    let projectDirectoryURL: URL?
    let presentLittlePlanet: () -> Void

    var body: some View {
        if model.currentPanoramaURL != nil {
            Form {
                Section("Panorama Image") {
                    LabeledContent("Format", value: "Equirectangular · 2:1")
                    Picker("Size", selection: $controller.maximumWidth) {
                        Text("Original").tag(0)
                        Text("4096 px").tag(4_096)
                        Text("2048 px").tag(2_048)
                    }
                    Picker("JPEG Quality", selection: $controller.jpegQuality) {
                        Text("Normal").tag(0.82)
                        Text("High").tag(0.92)
                        Text("Maximum").tag(0.98)
                    }

                    HStack(spacing: 8) {
                        ForEach(
                            PanoramaImageFormat.allCases,
                            id: \.self
                        ) { format in
                            Button {
                                controller.exportImage(
                                    format: format,
                                    model: model,
                                    projectName: projectName,
                                    projectDirectoryURL: projectDirectoryURL
                                )
                            } label: {
                                Label(
                                    "Save \(format.rawValue)…",
                                    systemImage: "square.and.arrow.down"
                                )
                            }
                        }
                    }
                    .buttonStyle(WorkspaceToolbarPillStyle())
                    .disabled(model.phase != .ready || controller.isExporting)
                }

                Section("Interactive Panorama") {
                    Text(
                        "A self-contained HTML file that opens in a modern "
                            + "web browser without any additional files."
                    )
                    .foregroundStyle(.secondary)

                    Picker("Size", selection: $htmlSize) {
                        ForEach(HTMLPanoramaSize.allCases, id: \.self) { size in
                            Text(size.rawValue).tag(size)
                        }
                    }
                    .help("Small: 4096 px · Medium: 8192 px · Large: 12288 px · Original: saved panorama size")

                    Picker("JPEG Quality", selection: $htmlJPEGQuality) {
                        Text("Normal").tag(0.82)
                        Text("High").tag(0.92)
                        Text("Maximum").tag(0.98)
                    }

                    Toggle("Drag to turn the camera", isOn: $invertDragDirection)
                        .toggleStyle(.switch)
                    Toggle("Scroll down to zoom in", isOn: $invertScrollZoom)
                        .toggleStyle(.switch)

                    Toggle("Save panorama with project", isOn: Binding(
                        get: { model.project.savePanoramaWithProject == true },
                        set: { model.project.savePanoramaWithProject = $0 }
                    ))
                    .toggleStyle(.switch)
                    .help("Save an HTML copy next to the project, replacing any existing copy.")

                    HStack(spacing: 8) {
                        Button {
                            controller.exportHTML(
                                model: model,
                                projectName: projectName,
                                projectDirectoryURL: projectDirectoryURL,
                                viewpoint: model.panoramaViewpoint,
                                size: htmlSize,
                                jpegQuality: htmlJPEGQuality
                            )
                        } label: {
                            Label(
                                "Save…",
                                systemImage: "square.and.arrow.down"
                            )
                        }
                        .buttonStyle(WorkspaceToolbarPillStyle())
                        .disabled(!model.canExportHTML)

                        Button { showingPublish = true } label: {
                            Label("Publish…", systemImage: "square.and.arrow.up")
                        }
                        .buttonStyle(WorkspaceToolbarPillStyle())
                        .disabled(!model.canExportHTML || controller.isExporting)
                        .sheet(isPresented: $showingPublish) {
                            PanoramaPublishView(model: model, projectName: projectName,
                                                size: htmlSize, jpegQuality: htmlJPEGQuality)
                        }
                    }
                }

                Section("Little Planet") {
                    Text("Create a Little Planet image from your panorama.")
                        .foregroundStyle(.secondary)

                    Button {
                        presentLittlePlanet()
                    } label: {
                        Label(
                            "Create Little Planet…",
                            systemImage: "square.and.arrow.down"
                        )
                    }
                    .buttonStyle(WorkspaceToolbarPillStyle())
                }

            }
            .formStyle(.grouped)
            .alert("Export Failed", isPresented: Binding(
                get: { controller.errorMessage != nil },
                set: { if !$0 { controller.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(controller.errorMessage ?? "Unknown error")
            }
        } else {
            ContentUnavailableView {
                Label(
                    "No Panorama to Export",
                    systemImage: "square.and.arrow.up"
                )
            } description: {
                Text(model.project.images.isEmpty
                    ? "To export, first add source images and create a panorama."
                    : "Create the panorama to continue.")
            } actions: {
                if model.project.images.isEmpty {
                    Button("Add") { model.isImporterPresented = true }
                        .buttonStyle(WorkspaceToolbarPillStyle())
                } else {
                    Button {
                        model.stitch()
                    } label: {
                        Label("Create", systemImage: "pano")
                    }
                    .buttonStyle(WorkspaceToolbarPillStyle())
                    .disabled(!model.canStitch)
                    .help("Create a panorama with the current images and masks")
                }
            }
            .opticalEmptyState()
        }
    }

}

extension PanoramaExportController {
    private func defaultName(
        projectName: String?,
        projectTitle: String
    ) -> String {
        let candidate = projectName?.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        return candidate.flatMap { $0.isEmpty ? nil : $0 }
            ?? projectTitle
    }

    func exportHTML(
        model: AppModel,
        projectName: String?,
        projectDirectoryURL: URL?,
        viewpoint: PanoramaViewpoint,
        size: HTMLPanoramaSize,
        jpegQuality: Double
    ) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.html]
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.directoryURL = projectDirectoryURL
        let name = defaultName(
            projectName: projectName,
            projectTitle: model.project.title
        )
        panel.nameFieldStringValue = "\(name).html"
        panel.title = "Export Interactive Panorama"
        panel.prompt = "Export"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        model.exportHTML(
            to: url,
            initialViewpoint: viewpoint,
            size: size,
            jpegQuality: jpegQuality
        )
    }

    func exportImage(
        format: PanoramaImageFormat,
        model: AppModel,
        projectName: String?,
        projectDirectoryURL: URL?
    ) {
        guard !isExporting else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [format.contentType]
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.directoryURL = projectDirectoryURL
        let name = defaultName(
            projectName: projectName,
            projectTitle: model.project.title
        )
        panel.nameFieldStringValue = "\(name).\(format.filenameExtension)"
        panel.title = "Save Panorama as \(format.rawValue)"
        panel.prompt = "Save"
        guard panel.runModal() == .OK, let destinationURL = panel.url else {
            return
        }
        guard let sourceURL = model.currentPanoramaURL, model.phase == .ready else { return }
        let adjustments = model.panoramaAdjustments
        let maximumWidth = maximumWidth
        let quality = jpegQuality
        isExporting = true
        Task {
            defer { isExporting = false }
            do {
                if format == .psd {
                    guard let baseURL = model.stitchedResultURL else {
                        throw CocoaError(.fileNoSuchFile)
                    }
                    let patches = try model.retouchPatches.map { patch in
                        guard let url = model.retouchPatchURLs[patch.id] else {
                            throw RetouchPatchError.patchUnavailable
                        }
                        return (patch, url)
                    }
                    try await Task.detached(priority: .userInitiated) {
                        try LayeredPSDExporter.write(
                            baseURL: baseURL, compositeURL: sourceURL, patches: patches,
                            adjustments: adjustments, maximumWidth: maximumWidth, to: destinationURL
                        )
                    }.value
                    return
                }
                let exportSourceURL = FileManager.default.temporaryDirectory
                    .appending(path: "\(UUID().uuidString)-rendered-panorama.png")
                defer {
                    try? FileManager.default.removeItem(at: exportSourceURL)
                }
                try await Task.detached(priority: .userInitiated) {
                    try PanoramaAdjustmentProcessor.writeRenderedPanorama(
                        panoramaURL: sourceURL,
                        adjustments: adjustments,
                        to: exportSourceURL
                    )
                    try Self.writeImage(
                        from: exportSourceURL,
                        to: destinationURL,
                        format: format,
                        maximumWidth: maximumWidth,
                        quality: quality
                    )
                }.value
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private nonisolated static func writeImage(
        from sourceURL: URL,
        to destinationURL: URL,
        format: PanoramaImageFormat,
        maximumWidth: Int,
        quality: Double
    ) throws {
        guard let source = CGImageSourceCreateWithURL(sourceURL as CFURL, nil)
        else { throw CocoaError(.fileReadCorruptFile) }
        let image: CGImage?
        if maximumWidth > 0 {
            image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: maximumWidth,
                kCGImageSourceCreateThumbnailWithTransform: true
            ] as CFDictionary)
        } else {
            image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        }
        guard let image,
              let destination = CGImageDestinationCreateWithURL(
                  destinationURL as CFURL,
                  format.contentType.identifier as CFString,
                  1,
                  nil
              ) else { throw CocoaError(.fileWriteUnknown) }
        let properties: CFDictionary?
        if format == .jpeg {
            properties = [
                kCGImageDestinationLossyCompressionQuality: quality
            ] as CFDictionary
        } else {
            properties = nil
        }
        CGImageDestinationAddImage(destination, image, properties)
        guard CGImageDestinationFinalize(destination) else {
            throw CocoaError(.fileWriteUnknown)
        }
    }
}
