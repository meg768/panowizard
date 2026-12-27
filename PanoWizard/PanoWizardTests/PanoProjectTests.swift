import Foundation
import ImageIO
import Testing
@testable import PanoWizard

@Suite("Project format 10")
struct PanoProjectTests {
    @Test("Round-trip keeps sources, metadata, and adjustments")
    func roundTrip() throws {
        let image = sourceImage()
        let adjustments = PanoramaAdjustments(
            exposure: 0.75,
            contrast: 18,
            temperature: -12
        )
        let project = PanoProject(
            images: [image],
            panoramaAdjustments: adjustments
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let decoded = try decoder.decode(
            PanoProject.self,
            from: encoder.encode(project)
        )

        #expect(decoded == project)
        #expect(decoded.formatVersion == 10)
        #expect(decoded.panoramaAdjustments == adjustments)
    }

    @Test("Publish destination travels with a saved project without connection credentials")
    func publishDestinationRoundTrip() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "publish-project-\(UUID())")
        defer { try? FileManager.default.removeItem(at: root) }
        let originalURL = root.appending(path: "Original.pw")
        let copiedURL = root.appending(path: "Copied.pw")
        var project = PanoProject(modifiedAt: Date(timeIntervalSince1970: 0))
        let before = project
        project.setPublishDestination(path: "2004/Öland", filename: "tunaparken.html")
        #expect(project != before)
        #expect(project.modifiedAt > before.modifiedAt)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try PanoProjectDocument(project: project).writeAtomically(to: originalURL)
        try FileManager.default.copyItem(at: originalURL, to: copiedURL)
        let restored = try PanoProjectDocument(contentsOf: copiedURL)
        #expect(restored.project.publishPath == "2004/Öland")
        #expect(restored.project.publishFilename == "tunaparken.html")
        #expect(restored.project == project)
        let data = try Data(contentsOf: copiedURL.appending(path: "project.json"))
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(json["password"] == nil)
        #expect(json["hostname"] == nil)

        var cleared = restored.project
        cleared.setPublishDestination(path: "", filename: "panorama.html")
        #expect(cleared.publishPath == "")
    }

    @Test("Little Planet export settings travel with the project and Save As")
    func littlePlanetExportRoundTrip() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "planet-project-\(UUID())")
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        var project = PanoProject(modifiedAt: Date(timeIntervalSince1970: 0))
        let before = project
        let settings = LittlePlanetSettings(
            rotationDegrees: 163, horizonPercent: 19,
            centerLongitudeDegrees: 111, centerLatitudeDegrees: -50
        )
        project.setLittlePlanetSettings(settings)
        #expect(project != before)
        #expect(project.modifiedAt > before.modifiedAt)
        let original = root.appending(path: "Original.pw")
        let copied = root.appending(path: "Copied.pw")
        try PanoProjectDocument(project: project).writeAtomically(to: original)
        try FileManager.default.copyItem(at: original, to: copied)
        let restored = try PanoProjectDocument(contentsOf: copied)
        #expect(restored.project.littlePlanetSettings == settings)
        #expect(restored.project == project)
        #expect(PanoProject().littlePlanetSettings == nil)
        let json = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: copied.appending(path: "project.json"))) as? [String: Any])
        #expect(json["littlePlanetSettings"] != nil)
    }

    @Test("Existing format-10 projects need no Little Planet field")
    func legacyLittlePlanetSettings() throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        var json = try #require(JSONSerialization.jsonObject(with: encoder.encode(PanoProject())) as? [String: Any])
        json.removeValue(forKey: "littlePlanetSettings")
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let restored = try decoder.decode(PanoProject.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(restored.littlePlanetSettings == nil)
        #expect(restored.formatVersion == 10)
    }

    @Test("Older projects without publishing fields remain readable")
    func legacyPublishDestination() throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let original = PanoProject()
        var json = try #require(JSONSerialization.jsonObject(with: encoder.encode(original)) as? [String: Any])
        json.removeValue(forKey: "publishPath")
        json.removeValue(forKey: "publishFilename")
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let restored = try decoder.decode(PanoProject.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(restored == original)
        #expect(restored.publishPath == nil)
        #expect(restored.publishFilename == nil)
    }

    @Test("Project reader rejects noncurrent formats")
    func rejectsNoncurrentFormat() throws {
        let directory = FileManager.default.temporaryDirectory.appending(
            path: "PanoWizard-Version-Test-\(UUID())",
            directoryHint: .isDirectory
        )
        let projectURL = directory.appending(
            path: "Unsupported.pw",
            directoryHint: .isDirectory
        )
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(
            at: projectURL,
            withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let project = PanoProject(
            formatVersion: 8,
            title: "Unsupported Project"
        )
        try encoder.encode(project).write(
            to: projectURL.appending(path: "project.json")
        )

        #expect(throws: (any Error).self) {
            try PanoProjectDocument(contentsOf: projectURL)
        }
    }

    @Test("Relative source paths remain stable when macOS saves the package")
    func relativeSourcePathsRemainStable() throws {
        var image = sourceImage()
        image.url = URL(string: "source.jpg")!
        let document = PanoProjectDocument(
            project: PanoProject(images: [image])
        )

        let wrapper = try document.packageFileWrapper()
        let projectData = try #require(
            wrapper.fileWrappers?["project.json"]?.regularFileContents
        )
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let storedProject = try decoder.decode(PanoProject.self, from: projectData)

        #expect(storedProject.images.first?.url.relativeString == "source.jpg")
    }

    @Test("Reader recovers a same-directory source with an extra parent component")
    func recoversSameDirectorySourcePath() throws {
        let directory = FileManager.default.temporaryDirectory.appending(
            path: "PanoWizard-Source-Path-Test-\(UUID())",
            directoryHint: .isDirectory
        )
        let projectURL = directory.appending(
            path: "panowizard.pw",
            directoryHint: .isDirectory
        )
        let sourceURL = directory.appending(path: "source.jpg")
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(
            at: projectURL,
            withIntermediateDirectories: true
        )
        try Data().write(to: sourceURL)

        var image = sourceImage()
        image.url = URL(string: "../source.jpg")!
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(PanoProject(images: [image])).write(
            to: projectURL.appending(path: "project.json")
        )

        let restored = try PanoProjectDocument(contentsOf: projectURL)

        #expect(restored.project.images.count == 1)
        #expect(restored.project.images[0].url == sourceURL)
    }

    @Test("Optional source access metadata preserves the complete project package")
    func sourceAccessMetadataRoundTrip() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "bookmark-package-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let sourceURL = root.appending(path: "source.jpg")
        try Data([1, 2]).write(to: sourceURL)
        var image = sourceImage()
        image.url = sourceURL
        let patchID = UUID()
        let original = PanoProjectDocument(
            project: PanoProject(images: [image], retouchPatches: [
                RetouchPatch(id: patchID, kind: .manual, viewpoint: PanoramaViewpoint())
            ]),
            masks: [image.id: Data([3])],
            protectedMasks: [image.id: Data([4])],
            panoramaData: Data([5]),
            retouchPatchData: [patchID: Data([6])],
            aiRetouchMaskData: [patchID: Data([7])],
            sourceAccessBookmarks: [sourceURL.path: try sourceURL.bookmarkData(
                options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil
            )]
        )
        let projectURL = root.appending(path: "RoundTrip.pw")
        try original.writeAtomically(to: projectURL)
        let restored = try PanoProjectDocument(contentsOf: projectURL)
        #expect(restored.project == original.project)
        #expect(restored.masks == original.masks)
        #expect(restored.protectedMasks == original.protectedMasks)
        #expect(restored.panoramaData == original.panoramaData)
        #expect(restored.retouchPatchData == original.retouchPatchData)
        #expect(restored.aiRetouchMaskData == original.aiRetouchMaskData)
        #expect(restored.sourceAccessBookmarks.keys.contains(sourceURL.path))
        let metadata = try #require(JSONSerialization.jsonObject(with:
            Data(contentsOf: projectURL.appending(path: "source-access.json"))) as? [String: Any])
        #expect(metadata["version"] as? Int == 1)
        #expect((metadata["bookmarks"] as? [String: String])?.count == 1)
        #expect(!FileManager.default.fileExists(atPath: projectURL.appending(path: "source.jpg").path))
    }

    @Test("Legacy packages need no source access metadata")
    func legacyPackageHasNoRequiredBookmarks() throws {
        let wrapper = try PanoProjectDocument().packageFileWrapper()
        #expect(wrapper.fileWrappers?["source-access.json"] == nil)
    }

    @Test("All inaccessible sources are collected before permission recovery")
    func collectsEveryPermissionFailure() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "denied-project-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        var images: [SourceImage] = []
        for name in ["a.jpg", "b.jpg"] {
            let url = root.appending(path: name)
            try Data([1]).write(to: url)
            try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: url.path)
            var image = sourceImage()
            image.url = url
            images.append(image)
        }
        defer {
            for image in images {
                try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: image.url.path)
            }
        }
        let projectURL = root.appending(path: "Denied.pw")
        try PanoProjectDocument(project: PanoProject(images: images)).writeAtomically(to: projectURL)
        do {
            _ = try PanoProjectDocument(contentsOf: projectURL)
            Issue.record("Both denied sources must be reported")
        } catch let error as SourceFileAccess.PermissionRequired {
            #expect(Set(error.sourceURLs) == Set(images.map(\.url)))
        }
    }

    @Test("Removing a source remains safe")
    func removeSource() {
        let first = sourceImage()
        let second = sourceImage()
        var project = PanoProject(images: [first, second])

        project.removeImage(at: 0)

        #expect(project.images.map(\.id) == [second.id])
    }

    @Test("A failed panorama can be retried when enough sources remain enabled")
    @MainActor
    func canRetryFailedPanorama() {
        let first = sourceImage()
        let second = sourceImage()
        let model = AppModel.live(project: PanoProject(images: [first, second]))

        model.phase = .stitchFailed("Stitching failed")
        #expect(model.canStitch)
        #expect(model.phase.failureDetails == "Stitching failed")

        model.toggleSourceImageEnabled(second.id)
        #expect(!model.canStitch)
    }

    @Test("Removing all sources clears derived state and preserves original files")
    @MainActor
    func removeAllSources() throws {
        var first = sourceImage()
        first.url = FileManager.default.temporaryDirectory.appending(path: "\(UUID()).jpg")
        let second = sourceImage()
        let original = Data([1, 2, 3, 4])
        try original.write(to: first.url)
        defer { try? FileManager.default.removeItem(at: first.url) }
        let model = AppModel.live(
            project: PanoProject(images: [first, second]),
            panoramaData: Data([5, 6, 7])
        )
        model.selectSourceImage(first.id)
        model.setSourceMasks(red: Data([8]), green: Data([9]), for: first.id)
        model.removeAllSourceImages()
        #expect(model.project.images.isEmpty)
        #expect(model.selection == nil)
        #expect(model.stitchedResultURL == nil)
        #expect(model.maskDataByImageID.isEmpty)
        #expect(model.protectedMaskDataByImageID.isEmpty)
        #expect(!model.canUndoMask)
        #expect(try Data(contentsOf: first.url) == original)
    }

    @Test("Number control selects and toggles its source image")
    @MainActor
    func selectAndToggleSource() {
        let first = sourceImage()
        let second = sourceImage()
        let model = AppModel.live(project: PanoProject(
            images: [first, second],
            panoramaAdjustments: PanoramaAdjustments(exposure: 1)
        ))

        model.selectAndToggleSourceImageEnabled(second.id)

        #expect(model.selection == .source(second.id))
        #expect(model.project.images[0].isEnabled)
        #expect(!model.project.images[1].isEnabled)
        #expect(model.panoramaAdjustments.exposure == 1)
    }

    @Test("A saved panorama opens directly in Preview")
    @MainActor
    func savedPanoramaOpensInPreview() {
        let image = sourceImage()
        let model = AppModel.live(
            project: PanoProject(images: [image]),
            panoramaData: Data([1, 2, 3])
        )

        #expect(model.stitchedResultURL != nil)
        #expect(model.selection == .panorama)
    }

    @Test("Imported panoramas reopen without the original PNG or source images")
    @MainActor
    func importedPanoramaRoundTrip() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let input = directory.appending(path: "Edited Panorama.png")
        let package = directory.appending(path: "Imported.pw")
        let png = try RGBAImage(width: 16, height: 8).pngData()
        try png.write(to: input)

        let document = try PanoProjectDocument(importingPanoramaAt: input)
        #expect(document.project.title == "Edited Panorama")
        try document.writeAtomically(to: package)
        try FileManager.default.removeItem(at: input)

        let reopened = try PanoProjectDocument(contentsOf: package)
        let model = AppModel.live(project: reopened.project, panoramaData: reopened.panoramaData)
        #expect(reopened.panoramaData == png)
        #expect(reopened.project.images.isEmpty)
        #expect(reopened.sourceAccessBookmarks.isEmpty)
        #expect(model.isShowingStitchedPanorama)
        #expect(model.canExportHTML)
        #expect(!model.canAddSourceImages)
        #expect(!model.canStitch)
        #expect(reopened.project.captureDate == nil)
    }

    @Test("Imported JPEG capture date survives PNG conversion, saving and removal of the original")
    func importedCaptureDateRoundTrip() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let input = directory.appending(path: "Camera Panorama.jpg")
        let package = directory.appending(path: "Imported.pw")
        let png = try RGBAImage(width: 16, height: 8).pngData()
        let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        let destination = try #require(CGImageDestinationCreateWithURL(
            input as CFURL, "public.jpeg" as CFString, 1, nil
        ))
        CGImageDestinationAddImage(destination, image, [
            kCGImagePropertyExifDictionary: [kCGImagePropertyExifDateTimeOriginal: "2006:07:15 12:34:56"]
        ] as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))

        let document = try PanoProjectDocument(importingPanoramaAt: input)
        #expect(SFTPConnection.suggestedPublishPath(captureDate: document.project.captureDate) == "2006/07")
        try document.writeAtomically(to: package)
        try FileManager.default.removeItem(at: input)
        let reopened = try PanoProjectDocument(contentsOf: package)
        #expect(reopened.project.captureDate == document.project.captureDate)
        #expect(SFTPConnection.suggestedPublishPath(captureDate: reopened.project.captureDate) == "2006/07")
        #expect(reopened.project.formatVersion == 10)
    }

    @Test("Panorama import rejects invalid PNGs and images that are not exactly 2:1")
    func invalidPanoramaImport() throws {
        let input = FileManager.default.temporaryDirectory
            .appending(path: "\(UUID()).png")
        defer { try? FileManager.default.removeItem(at: input) }
        try RGBAImage(width: 17, height: 8).writePNG(to: input)
        #expect(throws: CocoaError.self) {
            try PanoProjectDocument(importingPanoramaAt: input)
        }

        try Data("invalid image".utf8).write(to: input)
        #expect(throws: CocoaError.self) {
            try PanoProjectDocument(importingPanoramaAt: input)
        }
    }

    @Test("Project package keeps patch images and AI masks separate")
    func storesRetouchPatches() throws {
        let directory = FileManager.default.temporaryDirectory.appending(
            path: "PanoWizard-Project-Test-\(UUID())",
            directoryHint: .isDirectory
        )
        let projectURL = directory.appending(
            path: "Retouch.pw",
            directoryHint: .isDirectory
        )
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        let aiPatch = RetouchPatch(
            kind: .ai,
            viewpoint: PanoramaViewpoint(
                yawRadians: 0.4,
                pitchRadians: -0.2,
                verticalFieldOfViewDegrees: 70
            ),
            aiRetouchMode: .repair,
            replacePrompt: "Replace instruction",
            repairPrompt: "Repair instruction"
        )
        let manualPatch = RetouchPatch(
            kind: .manual,
            viewpoint: PanoramaViewpoint(yawRadians: -1.1)
        )
        let aiImage = Data([1, 2, 3])
        let manualImage = Data([4, 5, 6])
        let aiMask = Data([7, 8, 9])
        let panorama = Data([10, 11, 12])
        let document = PanoProjectDocument(
            project: PanoProject(retouchPatches: [aiPatch, manualPatch]),
            panoramaData: panorama,
            retouchPatchData: [
                aiPatch.id: aiImage,
                manualPatch.id: manualImage
            ],
            aiRetouchMaskData: [aiPatch.id: aiMask]
        )

        try document.writeAtomically(to: projectURL)
        let restored = try PanoProjectDocument(contentsOf: projectURL)

        #expect(restored.project.retouchPatches == [aiPatch, manualPatch])
        #expect(restored.project.retouchPatches[0].aiRetouchMode == .repair)
        #expect(restored.project.retouchPatches[0].replacePrompt == "Replace instruction")
        #expect(restored.project.retouchPatches[0].repairPrompt == "Repair instruction")
        #expect(restored.retouchPatchData[aiPatch.id] == aiImage)
        #expect(restored.retouchPatchData[manualPatch.id] == manualImage)
        #expect(restored.aiRetouchMaskData == [aiPatch.id: aiMask])
        #expect(restored.panoramaData == panorama)
        #expect(FileManager.default.fileExists(
            atPath: projectURL.appending(path: "panorama/result.png").path
        ))
        #expect(!FileManager.default.fileExists(
            atPath: projectURL.appending(path: "panorama/result.jpg").path
        ))
    }

    @Test("Format 10 projects with legacy AI prompts still open")
    func opensLegacyAIRetouchProject() throws {
        let directory = FileManager.default.temporaryDirectory.appending(
            path: "PanoWizard-Legacy-AI-Retouch-Test-\(UUID())",
            directoryHint: .isDirectory
        )
        let projectURL = directory.appending(
            path: "Legacy.pw",
            directoryHint: .isDirectory
        )
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )

        let legacyPatch = RetouchPatch(
            kind: .ai,
            viewpoint: PanoramaViewpoint(),
            prompt: "Legacy instruction"
        )
        try PanoProjectDocument(
            project: PanoProject(retouchPatches: [legacyPatch])
        ).writeAtomically(to: projectURL)

        let restored = try PanoProjectDocument(contentsOf: projectURL)
        #expect(restored.project.formatVersion == 10)
        #expect(restored.project.retouchPatches == [legacyPatch])
        #expect(restored.project.retouchPatches[0].aiRetouchMode == nil)
        #expect(restored.project.retouchPatches[0].replacePrompt == nil)
        #expect(restored.project.retouchPatches[0].repairPrompt == nil)
    }

    private func sourceImage() -> SourceImage {
        SourceImage(
            url: URL(fileURLWithPath: "/tmp/\(UUID()).jpg"),
            captureDate: nil,
            pixelWidth: 100,
            pixelHeight: 80,
            cameraModel: nil,
            lens: LensDescription(
                model: "Fisheye",
                focalLengthIn35mm: 8,
                kind: .fisheye
            )
        )
    }
}
