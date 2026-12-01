import Foundation
import Testing
@testable import NXBuild

/// MEJORAS 60: la cola de builds. BuildJob.resolve decide lo mismo que la pantalla de build, sin ella.
struct BuildQueueTests {
    private func tempDir() throws -> URL {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("bq-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }

    @Test func anEmptyFolderCannotBeQueued() async throws {
        let d = try tempDir()
        guard case .failure(let e) = await BuildJob.resolve(title: "X", folder: d, keysPath: "") else {
            Issue.record("debería fallar"); return
        }
        #expect(e.message.contains("no están los archivos"))
    }

    @Test func aBuildFolderIsInputAndWorkDirWithoutKeys() async throws {
        let d = try tempDir()
        let b = d.appendingPathComponent("0100F2C0115B6000_build")
        let f = b.appendingPathComponent("extract/v0/ExeFS/main.npdm")
        try FileManager.default.createDirectory(at: f.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("x".utf8).write(to: f)
        guard case .success(let j) = await BuildJob.resolve(title: "Juego", folder: d, keysPath: "/no/existe.keys") else {
            Issue.record("debería poder construirse"); return
        }
        #expect(j.nspDir.standardizedFileURL == b.standardizedFileURL)
        #expect(j.options.workDir == b.path)
        #expect(j.keys == nil)
        #expect(j.platform == .macApp)
    }

    @Test func packagesNeedKeys() async throws {
        let d = try tempDir()
        try Data("x".utf8).write(to: d.appendingPathComponent("Juego [0100F2C0115B6000][v0].nsp"))
        guard case .failure(let e) = await BuildJob.resolve(title: "Juego", folder: d, keysPath: "") else {
            Issue.record("sin claves no debería valer"); return
        }
        #expect(e.message.contains("prod.keys"))
    }

    @Test func theKeyIsTheWorkingFolder() {
        let a = BuildJob(title: "A", nspDir: URL(fileURLWithPath: "/tmp/juego"), platform: .macApp, options: BuildOptions())
        var o = BuildOptions(); o.workDir = "/tmp/otro/0100_build"
        let b = BuildJob(title: "B", nspDir: URL(fileURLWithPath: "/tmp/juego"), platform: .macApp, options: o)
        #expect(a.key == "/tmp/juego")
        #expect(b.key == "/tmp/otro/0100_build")
    }

    @MainActor @Test func aPausedQueueDoesNotStartAndRejectsDuplicates() {
        let r = BuildRunner()
        r.queuePaused = true
        r.queue = [BuildJob(title: "A", nspDir: URL(fileURLWithPath: "/tmp/a"), platform: .macApp, options: BuildOptions())]
        let s = AppSettings()
        #expect(r.enqueue(BuildJob(title: "B", nspDir: URL(fileURLWithPath: "/tmp/b"), platform: .macApp, options: BuildOptions()), settings: s))
        #expect(!r.enqueue(BuildJob(title: "A otra vez", nspDir: URL(fileURLWithPath: "/tmp/a"), platform: .macApp, options: BuildOptions()), settings: s))
        #expect(r.queue.map(\.title) == ["A", "B"])
        #expect(!r.isRunning)
        #expect(!r.isBusy)
        r.moveInQueue(r.queue[1].id, by: -1)
        #expect(r.queue.map(\.title) == ["B", "A"])
        r.removeFromQueue(r.queue[0].id)
        #expect(r.queue.map(\.title) == ["A"])
    }
}
