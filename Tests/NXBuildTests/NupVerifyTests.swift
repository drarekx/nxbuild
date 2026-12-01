import Foundation
import Testing
@testable import NXBuild

/// MEJORAS 62 y 70: la salida de `pack_nup.py <nup> --verify`.
struct NupVerifyTests {
    @Test func progressLines() {
        #expect(NupVerifier.progress("Mario.nup: 123,456 files, 12.34 GB", total: nil) == .running(checked: 0, total: 123_456))
        #expect(NupVerifier.progress("  50,000 of 123,456 files checked, 0 damaged", total: 123_456) == .running(checked: 50_000, total: 123_456))
        #expect(NupVerifier.progress("otra cosa", total: nil) == nil)
    }

    @Test func allGood() {
        let r = NupVerifier.result(lines: ["Mario.nup: 3 files, 0.01 GB", "all 3 files match their size and SHA-256"], exit: 0)
        #expect(r == .ok(files: 3))
    }

    @Test func damagedFilesAreListed() {
        let lines = ["Mario.nup: 3 files, 0.01 GB",
                     "[RED] /J/Mario.nup: data/a.bin does not match its size or SHA-256 (damaged file)",
                     "[RED] /J/Mario.nup: data/b.bin does not match its size or SHA-256 (damaged file)",
                     "[RED] 2 of 3 files are damaged"]
        let r = NupVerifier.result(lines: lines, exit: 1)
        guard case .damaged(let n, let files) = r else { Issue.record("\(r)"); return }
        #expect(n == 2)
        #expect(files.map(NupVerifier.shortName) == ["data/a.bin", "data/b.bin"])
    }

    @Test func aBrokenHeaderIsDamageAndMissingZstdIsNot() {
        let head = NupVerifier.result(lines: ["[RED] /J/Mario.nup: 10 bytes, its header says 20 (copied or downloaded partly?)"], exit: 1)
        #expect({ if case .damaged(1, _) = head { true } else { false } }())
        let zstd = NupVerifier.result(lines: ["[RED] checking a NUP needs the zstd module: compression.zstd (Python 3.14+) or pip install backports.zstd"], exit: 1)
        #expect({ if case .failed(let w) = zstd { w.contains("zstd") } else { false } }())
    }

    @Test func ourEngineSupportsIt() {
        let repo = NSHomeDirectory() + "/dev/switch/nxnative"
        guard FileManager.default.fileExists(atPath: repo) else { return }
        #expect(NupVerifier.supported(repoPath: repo))
        #expect(!NupVerifier.supported(repoPath: "/no/existe"))
    }
}
