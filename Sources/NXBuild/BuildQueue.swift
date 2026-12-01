import Foundation
import AppKit

/// Una build pendiente de la cola: todo lo que BuildRunner.start necesita, ya decidido.
struct BuildJob: Identifiable, Sendable {
    let id = UUID()
    var title: String
    var nspDir: URL
    var keys: URL?
    var platform: Platform
    var options: BuildOptions
    /// La app que esta build sustituye (reconstruir desde la biblioteca): si está abierta al llegarle el turno, se salta.
    var replacesApp: URL?

    /// La carpeta en la que trabaja, para no meter dos veces el mismo juego.
    var key: String { (options.workDir.isEmpty ? nspDir : URL(fileURLWithPath: options.workDir)).standardizedFileURL.path }
}

/// Cómo acabó cada build de la cola, para el resumen.
struct QueueResult: Identifiable {
    enum Outcome: Equatable { case done, failed(String), cancelled, skipped(String) }
    let id = UUID()
    let title: String
    let outcome: Outcome
}

extension BuildJob {
    /// Lo que decide la pantalla de build al empezar, sin la pantalla: de qué está hecho el juego, si hacen falta
    /// claves (y si valen), y dónde trabajar (la carpeta de build, o ~/NX Build si la carpeta está en la nube).
    /// Devuelve el trabajo o el motivo por el que no se puede construir.
    static func resolve(title: String, folder: URL, keysPath: String, platform: Platform = .macApp,
                        options: BuildOptions = BuildOptions(), replacesApp: URL? = nil) async -> Result<BuildJob, QueueError> {
        let found = await Task.detached { () -> (GameSource?, CloudFolder.Info?) in
            (GameSource.detect(folder), CloudFolder.check(folder))
        }.value
        var dir = folder, opts = options, keys: URL?
        switch found.0 {
        case nil: return .failure(.init("en la carpeta no están los archivos del juego"))
        case .problem(let p)?: return .failure(.init(p))
        case .buildFolder(let b)?:
            dir = b; opts.workDir = b.path
        case let s?:
            if s.needsKeys {
                guard !keysPath.isEmpty else { return .failure(.init("falta elegir prod.keys (Ajustes)")) }
                let k = URL(fileURLWithPath: keysPath)
                let check = await Task.detached { KeyCheck.run(folder: folder, keysFile: k) }.value
                if check.isProblem { return .failure(.init(check.message)) }
                keys = k
            }
            if found.1 != nil, opts.workDir.isEmpty { opts.workDir = CloudFolder.localWorkDir(for: folder).path }
        }
        return .success(BuildJob(title: title, nspDir: dir, keys: keys, platform: platform, options: opts, replacesApp: replacesApp))
    }
}

struct QueueError: Error, LocalizedError {
    let message: String
    init(_ m: String) { message = m }
    var errorDescription: String? { message }
}

extension Rebuild {
    /// «Reconstruir» de un juego: sin nada en marcha, como siempre (la pantalla de build lo arranca); con una build o
    /// una cola en marcha, a la cola. nil si ha ido bien; si no, por qué no. Quien llama abre la pantalla de build.
    @MainActor static func start(_ g: LibraryGame, library: GameLibrary, inbox: BuildInbox, runner: BuildRunner,
                                 settings: AppSettings) async -> String? {
        guard runner.isBusy else { return request(g, library: library, inbox: inbox, runner: runner) }
        return await enqueue([g], library: library, runner: runner, settings: settings).first?.why
    }

    /// Reconstruir varios juegos de la biblioteca: los mete en la cola (el primero empieza si no hay nada en marcha).
    /// Devuelve los que no se han podido añadir, con su motivo.
    @MainActor static func enqueue(_ games: [LibraryGame], library: GameLibrary, runner: BuildRunner,
                                   settings: AppSettings) async -> [(name: String, why: String)] {
        var jobs: [BuildJob] = [], problems: [(String, String)] = []
        for g in games {
            if library.isRunning(g) { problems.append((g.name, "está abierto")); continue }
            if let why = check(app: g.url, titleID: g.titleID) { problems.append((g.name, why)); continue }
            guard let dir = folder(of: g.url) else { problems.append((g.name, "no están los archivos del juego")); continue }
            switch await BuildJob.resolve(title: g.name, folder: dir, keysPath: settings.keysPath, replacesApp: g.url) {
            case .success(let j): jobs.append(j)
            case .failure(let e): problems.append((g.name, e.message))
            }
        }
        for j in jobs where !runner.enqueue(j, settings: settings) { problems.append((j.title, "ya está en la cola")) }
        return problems
    }
}
