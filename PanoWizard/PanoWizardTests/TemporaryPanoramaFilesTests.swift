import Foundation
import Testing
@testable import PanoWizard

@Suite("Temporary panorama files")
struct TemporaryPanoramaFilesTests {
    private func makeRoot() throws -> URL {
        let root = FileManager.default.temporaryDirectory.appending(
            path: "TemporaryPanoramaFilesTests-\(UUID().uuidString)",
            directoryHint: .isDirectory
        )
        try FileManager.default.createDirectory(
            at: root,
            withIntermediateDirectories: true
        )
        return root
    }

    private func makeWorkingDirectory(in root: URL) throws -> URL {
        let directory = root.appending(
            path: "\(UUID().uuidString)/\(UUID().uuidString)",
            directoryHint: .isDirectory
        )
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        try Data([1]).write(to: directory.appending(path: "panorama.png"))
        return directory
    }

    private func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
    }

    @Test("Launch removes leftovers from earlier sessions")
    func removesAbandonedFiles() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let legacy = try makeWorkingDirectory(in: root)
        let released = try makeWorkingDirectory(in: root)
        TemporaryPanoramaFiles.claimWorkingDirectory(released)
        TemporaryPanoramaFiles.releaseWorkingDirectory(released)
        let results = root.appending(path: "Results", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: results, withIntermediateDirectories: true)
        try Data([2]).write(to: results.appending(path: "\(UUID().uuidString).png"))
        let stitching = root.appending(path: "Stitching/\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: stitching, withIntermediateDirectories: true)
        let unrelated = root.appending(path: "notes.txt")
        try Data([3]).write(to: unrelated)

        TemporaryPanoramaFiles.removeAbandonedFiles(in: root, otherInstanceIsRunning: false)

        #expect(!exists(legacy))
        #expect(!exists(legacy.deletingLastPathComponent()))
        #expect(!exists(results))
        #expect(!exists(stitching))
        #expect(exists(unrelated))
    }

    @Test("Launch keeps working directories of open documents")
    func keepsLiveWorkingDirectories() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let project = UUID().uuidString
        let live = root.appending(path: "\(project)/\(UUID().uuidString)", directoryHint: .isDirectory)
        let abandoned = root.appending(path: "\(project)/\(UUID().uuidString)", directoryHint: .isDirectory)
        for directory in [live, abandoned] {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try Data([1]).write(to: directory.appending(path: "panorama.png"))
        }
        TemporaryPanoramaFiles.claimWorkingDirectory(live)
        defer { TemporaryPanoramaFiles.releaseWorkingDirectory(live) }

        TemporaryPanoramaFiles.removeAbandonedFiles(in: root, otherInstanceIsRunning: false)

        #expect(exists(live.appending(path: "panorama.png")))
        #expect(!exists(abandoned))
        #expect(exists(live.deletingLastPathComponent()))
    }

    @Test("Launch removes nothing while another instance is running")
    func keepsFilesWhileOtherInstanceRuns() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let legacy = try makeWorkingDirectory(in: root)

        TemporaryPanoramaFiles.removeAbandonedFiles(in: root, otherInstanceIsRunning: true)

        #expect(exists(legacy.appending(path: "panorama.png")))
    }

    @Test("Closing a document removes only its own working directory")
    func releaseKeepsOtherDocuments() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let project = UUID().uuidString
        let first = root.appending(path: "\(project)/\(UUID().uuidString)", directoryHint: .isDirectory)
        let second = root.appending(path: "\(project)/\(UUID().uuidString)", directoryHint: .isDirectory)
        TemporaryPanoramaFiles.claimWorkingDirectory(first)
        TemporaryPanoramaFiles.claimWorkingDirectory(second)
        try Data([1]).write(to: second.appending(path: "panorama.png"))

        TemporaryPanoramaFiles.releaseWorkingDirectory(first)

        #expect(!exists(first))
        #expect(exists(second.appending(path: "panorama.png")))

        TemporaryPanoramaFiles.releaseWorkingDirectory(second)
        #expect(!exists(second.deletingLastPathComponent()))
    }

    @Test("Only temporary panorama files are removed")
    func removesOnlyTemporaryPanoramas() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let working = try makeWorkingDirectory(in: root)
        let outside = root.appending(path: "source.png")
        try Data([4]).write(to: outside)

        TemporaryPanoramaFiles.removeTemporaryPanorama(at: outside, in: working)
        TemporaryPanoramaFiles.removeTemporaryPanorama(
            at: working.appending(path: "panorama.png"),
            in: working
        )

        #expect(exists(outside))
        #expect(!exists(working.appending(path: "panorama.png")))
    }
}
