import Foundation
import Testing
@testable import NXBuild

struct EngineToolsTests {
    @Test func dotnetOnlyForEnginesWithoutNativeTools() throws {
        let repo = FileManager.default.temporaryDirectory.appendingPathComponent("nxb-engine-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: repo) }
        #expect(engineNeedsDotnet(repoPath: repo.path))
        for tool in ["dm/tools/nx_extract_bin/nx_extract", "dm/gfx/tools/dmsh_xlate_bin/dmsh_xlate"] {
            let f = repo.appendingPathComponent(tool)
            try FileManager.default.createDirectory(at: f.deletingLastPathComponent(), withIntermediateDirectories: true)
            FileManager.default.createFile(atPath: f.path, contents: Data(), attributes: [.posixPermissions: 0o755])
        }
        #expect(!engineNeedsDotnet(repoPath: repo.path))
    }

    @Test func freeSpaceOfAFolderNotMadeYet() {
        let missing = FileManager.default.temporaryDirectory.appendingPathComponent("nxb-\(UUID().uuidString)/a/b")
        #expect((FreeSpace.freeBytes(on: missing) ?? 0) > 0)
    }
}
