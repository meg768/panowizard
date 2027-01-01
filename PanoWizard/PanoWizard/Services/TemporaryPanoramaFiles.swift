import AppKit
import Darwin
import Foundation

/// Owns the per-document working directories under `tmp/PanoWizard` and
/// removes temporary panorama files that no open document uses any more.
///
/// Every working directory holds an exclusive lock on `.owner.lock` for as
/// long as its document lives. At launch, directories whose lock can be taken
/// (or that predate locking) belong to earlier sessions and are removed.
enum TemporaryPanoramaFiles {
    static let lockFileName = ".owner.lock"

    static var rootDirectory: URL {
        FileManager.default.temporaryDirectory.appending(
            path: "PanoWizard",
            directoryHint: .isDirectory
        )
    }

    static var resultsDirectory: URL {
        rootDirectory.appending(path: "Results", directoryHint: .isDirectory)
    }

    private static let liveDirectories = LiveDirectoryRegistry()

    /// Creates a document's working directory and locks it for this process.
    static func claimWorkingDirectory(_ directory: URL) {
        let fileManager = FileManager.default
        do {
            try fileManager.createDirectory(
                at: directory,
                withIntermediateDirectories: true
            )
        } catch { return }
        let descriptor = open(
            lockURL(in: directory).path(percentEncoded: false),
            O_CREAT | O_RDWR | O_CLOEXEC,
            0o600
        )
        if descriptor >= 0, flock(descriptor, LOCK_EX | LOCK_NB) != 0 {
            close(descriptor)
        }
        liveDirectories.insert(
            key(for: directory),
            descriptor: descriptor >= 0 ? descriptor : nil
        )
    }

    /// Removes a closed document's working directory, then its project folder
    /// if no other open document of the same project uses it.
    static func releaseWorkingDirectory(_ directory: URL) {
        liveDirectories.remove(key(for: directory))
        let fileManager = FileManager.default
        try? fileManager.removeItem(at: directory)
        let projectDirectory = directory.deletingLastPathComponent()
        guard UUID(uuidString: projectDirectory.lastPathComponent) != nil,
              let remaining = try? fileManager.contentsOfDirectory(
                atPath: projectDirectory.path(percentEncoded: false)
              ),
              remaining.isEmpty else { return }
        try? fileManager.removeItem(at: projectDirectory)
    }

    /// Deletes a panorama file only if it is a temporary file owned by
    /// PanoWizard: inside a working directory or in `tmp/PanoWizard/Results`.
    static func removeTemporaryPanorama(at url: URL?, in workingDirectory: URL) {
        guard let url, isTemporaryPanorama(url, in: workingDirectory) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    static func isTemporaryPanorama(_ url: URL, in workingDirectory: URL) -> Bool {
        let path = key(for: url)
        return path.hasPrefix(key(for: workingDirectory) + "/")
            || path.hasPrefix(key(for: resultsDirectory) + "/")
    }

    /// Moves a stitch result out of the shared `Results` folder into the
    /// document's working directory, so it is removed with that directory.
    /// Results written elsewhere (for example by test engines) are kept as is.
    static func adoptStitchResult(_ url: URL, into workingDirectory: URL) -> URL {
        guard key(for: url.deletingLastPathComponent()) == key(for: resultsDirectory)
        else { return url }
        let destination = workingDirectory.appending(
            path: "stitch-\(UUID().uuidString).png"
        )
        do {
            try FileManager.default.createDirectory(
                at: workingDirectory,
                withIntermediateDirectories: true
            )
            try FileManager.default.moveItem(at: url, to: destination)
            return destination
        } catch {
            return url
        }
    }

    /// Removes leftovers from earlier sessions. Call once at launch, before
    /// any document opens. Directories locked by this or another running
    /// instance are kept, and nothing is removed while another instance of
    /// PanoWizard is running, because older versions do not lock their folders.
    static func removeAbandonedFiles(
        in root: URL = rootDirectory,
        otherInstanceIsRunning: Bool = otherInstanceIsRunning()
    ) {
        guard !otherInstanceIsRunning else { return }
        let fileManager = FileManager.default
        guard let entries = try? fileManager.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey]
        ) else { return }
        for entry in entries where isRealDirectory(entry) {
            let name = entry.lastPathComponent
            if name == "Results" || name == "Stitching" {
                try? fileManager.removeItem(at: entry)
            } else if UUID(uuidString: name) != nil {
                removeAbandonedWorkingDirectories(in: entry)
            }
        }
    }

    static func otherInstanceIsRunning() -> Bool {
        guard let identifier = Bundle.main.bundleIdentifier else { return false }
        let current = ProcessInfo.processInfo.processIdentifier
        return NSRunningApplication.runningApplications(
            withBundleIdentifier: identifier
        ).contains { $0.processIdentifier != current }
    }

    private static func removeAbandonedWorkingDirectories(in projectDirectory: URL) {
        let fileManager = FileManager.default
        let children = (try? fileManager.contentsOfDirectory(
            at: projectDirectory,
            includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey]
        )) ?? []
        for child in children where isRealDirectory(child) {
            guard !liveDirectories.contains(key(for: child)),
                  lockIsAvailable(in: child) else { continue }
            try? fileManager.removeItem(at: child)
        }
        if let remaining = try? fileManager.contentsOfDirectory(
            atPath: projectDirectory.path(percentEncoded: false)
        ), remaining.isEmpty {
            try? fileManager.removeItem(at: projectDirectory)
        }
    }

    /// True when no running process holds the directory's lock. Directories
    /// without a lock file come from versions that did not lock.
    private static func lockIsAvailable(in directory: URL) -> Bool {
        let url = lockURL(in: directory)
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
        else { return true }
        let descriptor = open(url.path(percentEncoded: false), O_RDWR | O_CLOEXEC)
        guard descriptor >= 0 else { return false }
        defer { close(descriptor) }
        return flock(descriptor, LOCK_EX | LOCK_NB) == 0
    }

    private static func lockURL(in directory: URL) -> URL {
        directory.appending(path: lockFileName)
    }

    private static func isRealDirectory(_ url: URL) -> Bool {
        guard let values = try? url.resourceValues(
            forKeys: [.isDirectoryKey, .isSymbolicLinkKey]
        ) else { return false }
        return values.isDirectory == true && values.isSymbolicLink != true
    }

    private static func key(for url: URL) -> String {
        var path = url.standardizedFileURL.resolvingSymlinksInPath()
            .path(percentEncoded: false)
        while path.count > 1, path.hasSuffix("/") { path.removeLast() }
        return path
    }
}

private final class LiveDirectoryRegistry: @unchecked Sendable {
    private let lock = NSLock()
    private var descriptors: [String: Int32?] = [:]

    func insert(_ key: String, descriptor: Int32?) {
        lock.withLock { descriptors[key] = descriptor }
    }

    func remove(_ key: String) {
        guard let stored = lock.withLock({ descriptors.removeValue(forKey: key) })
        else { return }
        if let descriptor = stored { close(descriptor) }
    }

    func contains(_ key: String) -> Bool {
        lock.withLock { descriptors.keys.contains(key) }
    }
}
