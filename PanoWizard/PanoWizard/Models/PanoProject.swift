import Foundation

struct RetouchPatch: Codable, Equatable, Identifiable, Sendable {
    enum Kind: String, Codable, Sendable {
        case ai
        case manual

        var displayName: String { self == .ai ? "AI Patch" : "Manual Patch" }
    }

    enum AIRetouchMode: String, Codable, CaseIterable, Hashable, Sendable {
        case replace
        case repair
    }

    var id: UUID
    var kind: Kind
    var viewpoint: PanoramaViewpoint
    var isEnabled: Bool
    var prompt: String?
    var aiRetouchMode: AIRetouchMode?
    var replacePrompt: String?
    var repairPrompt: String?

    init(
        id: UUID = UUID(),
        kind: Kind,
        viewpoint: PanoramaViewpoint,
        isEnabled: Bool = true,
        prompt: String? = nil,
        aiRetouchMode: AIRetouchMode? = nil,
        replacePrompt: String? = nil,
        repairPrompt: String? = nil
    ) {
        self.id = id
        self.kind = kind
        self.viewpoint = viewpoint
        self.isEnabled = isEnabled
        self.prompt = prompt
        self.aiRetouchMode = aiRetouchMode
        self.replacePrompt = replacePrompt
        self.repairPrompt = repairPrompt
    }
}

struct PanoProject: Codable, Equatable, Sendable {
    static let currentFormatVersion = 10

    var formatVersion: Int
    var id: UUID
    var title: String
    var createdAt: Date
    var modifiedAt: Date
    var images: [SourceImage]
    var retouchPatches: [RetouchPatch]
    var previewViewpoint: PanoramaViewpoint?
    var panoramaAdjustments: PanoramaAdjustments
    var publishPath: String?
    var publishFilename: String?
    var savePanoramaWithProject: Bool?
    var littlePlanetSettings: LittlePlanetSettings?
    let importedPanorama: Bool?

    init(
        formatVersion: Int = Self.currentFormatVersion,
        id: UUID = UUID(),
        title: String = "Untitled Panorama",
        createdAt: Date = .now,
        modifiedAt: Date = .now,
        images: [SourceImage] = [],
        retouchPatches: [RetouchPatch] = [],
        previewViewpoint: PanoramaViewpoint? = nil,
        panoramaAdjustments: PanoramaAdjustments = .neutral,
        publishPath: String? = nil,
        publishFilename: String? = nil,
        savePanoramaWithProject: Bool? = nil,
        littlePlanetSettings: LittlePlanetSettings? = nil,
        importedPanorama: Bool? = nil
    ) {
        self.formatVersion = formatVersion
        self.id = id
        self.title = title
        self.createdAt = Self.secondPrecision(createdAt)
        self.modifiedAt = Self.secondPrecision(modifiedAt)
        self.images = images
        self.retouchPatches = retouchPatches
        self.previewViewpoint = previewViewpoint
        self.panoramaAdjustments = panoramaAdjustments
        self.publishPath = publishPath
        self.publishFilename = publishFilename
        self.savePanoramaWithProject = savePanoramaWithProject
        self.littlePlanetSettings = littlePlanetSettings
        self.importedPanorama = importedPanorama
    }

    var panorama: PanoramaSet {
        PanoramaSet(id: id, images: images)
    }

    mutating func replaceImages(_ images: [SourceImage]) {
        self.images = images
        touch()
        if title == "Untitled Panorama", let first = images.first {
            title = first.captureDate?.formatted(
                date: .abbreviated,
                time: .omitted
            ) ?? first.url.deletingPathExtension().lastPathComponent
        }
    }

    mutating func removeImage(at index: Int) {
        guard images.indices.contains(index) else { return }
        images.remove(at: index)
        touch()
    }

    mutating func toggleImageEnabled(_ imageID: UUID) {
        guard let index = images.firstIndex(where: { $0.id == imageID }) else {
            return
        }
        images[index].isEnabled.toggle()
        touch()
    }

    mutating func rotateImageLeft(_ imageID: UUID) {
        guard let index = images.firstIndex(where: { $0.id == imageID }) else {
            return
        }
        images[index].rotation = images[index].rotation.rotatedLeft
        touch()
    }

    mutating func setPanoramaAdjustments(_ adjustments: PanoramaAdjustments) {
        let sanitized = adjustments.sanitized
        guard panoramaAdjustments != sanitized else { return }
        panoramaAdjustments = sanitized
        touch()
    }

    mutating func setPublishDestination(path: String, filename: String) {
        guard publishPath != path || publishFilename != filename else { return }
        publishPath = path
        publishFilename = filename
        touch()
    }

    mutating func setLittlePlanetSettings(_ settings: LittlePlanetSettings) {
        guard littlePlanetSettings != settings else { return }
        littlePlanetSettings = settings
        touch()
    }

    mutating func setRetouchPatches(_ patches: [RetouchPatch]) {
        guard retouchPatches != patches else { return }
        retouchPatches = patches
        touch()
    }

    private mutating func touch() {
        modifiedAt = Self.secondPrecision(.now)
    }

    private static func secondPrecision(_ date: Date) -> Date {
        Date(timeIntervalSince1970: date.timeIntervalSince1970.rounded(.down))
    }
}
