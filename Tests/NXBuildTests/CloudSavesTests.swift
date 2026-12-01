import Foundation
import Testing
@testable import NXBuild

@Suite struct CloudSavesTests {
    let tid = "01001F5010DFA000"

    @Test func fileInSharedFolder() {
        #expect(CloudSaves.file(folder: "/c/Saves/", titleID: tid) == "/c/Saves/01001F5010DFA000/save.dmsync")
    }

    @Test func gamesOwnFolderAnyCase() {
        #expect(CloudSaves.file(folder: "/c/Saves/01001f5010dfa000", titleID: tid) == "/c/Saves/01001f5010dfa000/save.dmsync")
        #expect(CloudSaves.shared(folder: "/c/Saves/01001f5010dfa000", titleID: tid) == "/c/Saves")
        #expect(CloudSaves.shared(folder: "/c/Saves", titleID: tid) == "/c/Saves")
    }

    @Test func roundTripPreference() {
        let c = CloudSaves(bundleID: "org.nxnative.test.cloudsaves", titleID: tid)
        c.set("/tmp/x"); #expect(c.folder == "/tmp/x")
        c.set(nil); #expect(c.folder == nil)
    }
}

@Suite struct UpdaterTests {
    @Test func comparesVersionsNumerically() {
        #expect(Updater.compare("1.10.0", "1.9.2") == .orderedDescending)
        #expect(Updater.compare("1.0", "1.0.0") == .orderedSame)
        #expect(Updater.compare("0.9", "1.0") == .orderedAscending)
    }
}

/// Las versiones vienen del GitLab de drarek: la respuesta de releases/permalink/latest y las descargas públicas.
struct GitLabReleaseTests {
    @Test func decodesALatestRelease() throws {
        let json = """
        {"tag_name":"v1.7.3","description":"Notas","upcoming_release":false,
         "assets":{"count":2,"links":[{"name":"NXBuild.zip","url":"http://gitlab.internal/x","direct_asset_url":"http://gitlab.internal/y"},
                                      {"name":"NXBuild.zip.sha256","url":"http://gitlab.internal/z"}],"sources":[]}}
        """
        let r = try JSONDecoder().decode(Updater.Release.self, from: Data(json.utf8))
        #expect(r.version == "1.7.3")
        #expect(r.has("NXBuild.zip") && r.has("NXBuild.zip.sha256"))
        // Nunca la dirección interna que pueda dar la API: siempre el dominio público.
        #expect(r.downloadURL("NXBuild.zip").absoluteString == "https://git.mrdrarek.es/api/v4/projects/drarek%2Fnxbuild/packages/generic/nxbuild/1.7.3/NXBuild.zip")
        #expect(Updater.installCommand == "curl -fsSL https://git.mrdrarek.es/drarek/nxbuild/-/raw/main/install.sh | bash")
    }
}
