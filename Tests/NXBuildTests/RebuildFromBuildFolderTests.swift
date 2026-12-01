import Foundation
import Testing
@testable import NXBuild

/// MEJORAS 68, 69 y 76: reconstruir desde la carpeta de build, la cadena de shaders de cada app y la build rápida.
struct RebuildFromBuildFolderTests {
    private func gameFolder(build tid: String?, version: String = "v0", file: String = "ExeFS/main.npdm") throws -> URL {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("bf-\(UUID().uuidString)")
        let fm = FileManager.default
        try fm.createDirectory(at: d.appendingPathComponent("Game.app/Contents"), withIntermediateDirectories: true)
        if let tid {
            let f = d.appendingPathComponent("\(tid)_build/extract/\(version)/\(file)")
            try fm.createDirectory(at: f.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data("x".utf8).write(to: f)
            try fm.createDirectory(at: d.appendingPathComponent("\(tid)_build/logs"), withIntermediateDirectories: true)
        }
        return d
    }

    @Test func anAppWithOnlyItsBuildFolderRebuildsFromIt() throws {
        let d = try gameFolder(build: "0100F2C0115B6000")
        let b = d.appendingPathComponent("0100F2C0115B6000_build")
        let s = GameSource.detect(d)
        #expect(s.map { if case .buildFolder(let u) = $0 { u.standardizedFileURL == b.standardizedFileURL } else { false } } == true)
        #expect(s?.needsKeys == false)
        #expect(s?.titleID == 0x0100F2C0115B6000)
        let app = d.appendingPathComponent("Game.app")
        #expect(Rebuild.folder(of: app) != nil)
        #expect(Rebuild.check(app: app, titleID: "0100F2C0115B6000") == nil)
        #expect(Rebuild.check(app: app, titleID: "0100000000010000") != nil)
    }

    @Test func theBuildFolderItselfIsASource() throws {
        let d = try gameFolder(build: "0100F2C0115B6000", file: "RomFS.img")
        let b = d.appendingPathComponent("0100F2C0115B6000_build")
        #expect(GameSource.detect(b) == .buildFolder(b))
    }

    @Test func aBuildFolderWithoutExtractedFilesIsNot() throws {
        let d = try gameFolder(build: "0100F2C0115B6000", version: "latest")
        #expect(GameSource.detect(d) == nil)
    }

    @Test func packagesBesideTheBuildFolderWin() throws {
        let d = try gameFolder(build: "0100F2C0115B6000")
        try Data("x".utf8).write(to: d.appendingPathComponent("Zelda [0100F2C0115B6000][v0].nsp"))
        #expect(GameSource.detect(d) == .packages)
    }

    @Test func engineChainIsReadFromTheHeader() throws {
        let repo = FileManager.default.temporaryDirectory.appendingPathComponent("repo-\(UUID().uuidString)")
        let h = repo.appendingPathComponent("dm/gfx/nvn/dmsh_chain.h")
        try FileManager.default.createDirectory(at: h.deletingLastPathComponent(), withIntermediateDirectories: true)
        try "// Generated file\n#define DMSH_CHAIN \"da51882ee408\"\n".write(to: h, atomically: true, encoding: .utf8)
        let current = EngineChain.current(repoPath: repo.path)
        #expect(current == "da51882ee408")
        var g = LibraryGame(path: "/x/G.app", name: "G", titleID: "0100F2C0115B6000", bundleID: "b", version: "", commit: "", builtAt: nil)
        #expect(!EngineChain.isOutdated(g, current: current))       // Vulkan/GL: sin cadena
        g.chain = "da51882ee408"
        #expect(!EngineChain.isOutdated(g, current: current))
        g.chain = "e047be1b6829"
        #expect(EngineChain.isOutdated(g, current: current))
        #expect(!EngineChain.isOutdated(g, current: nil))
    }

    @Test func seenShadersOnlyForMacApps() {
        var o = BuildOptions()
        o.seenShaders = true
        #expect(o.arguments(platform: .macApp).contains("--seen-shaders"))
        #expect(!o.arguments(platform: .ios).contains("--seen-shaders"))
    }

    @Test func aSeenShadersStopOffersTheFullBuild() {
        let f = BuildFailureClassifier.classify(log: ["[RED] --seen-shaders: game profile 0100F2C0115B6000 has no list of the shaders its playtests used (x): build the whole map, without this option"], inputs: .init())
        #expect(f.kind == .seenShaders)
        #expect(f.actions == [.retry(flag: "--no-seen-shaders")])
        let info = BuildFailureClassifier.classify(log: ["building the whole shader map, 9 shaders: hours. --seen-shaders builds only the 3", "[RED] something else broke"], inputs: .init())
        #expect(info.kind != .seenShaders)
    }
}
