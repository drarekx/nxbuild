import Foundation
import Observation

/// Comprueba un NUP entero sin escribir nada: `scripts/pack_nup.py <nup> --verify` (nxnative b635080f). Lee todo el
/// contenedor una vez (tamaño y SHA-256 de cada archivo), así que tarda lo que tarde leer el disco: minutos.
@MainActor @Observable
final class NupVerifier {
    enum State: Equatable {
        case idle
        case running(checked: Int, total: Int?)
        case ok(files: Int)
        /// Archivos dañados (el texto de cada línea [RED]) y cuántos dice el resumen.
        case damaged(count: Int, files: [String])
        case failed(String)
    }

    private(set) var state = State.idle
    private(set) var nup: URL?
    private var process: Process?
    private var lines: [String] = []

    var isRunning: Bool { if case .running = state { true } else { false } }

    /// ¿El motor sabe hacerlo? (pack_nup.py con --verify)
    nonisolated static func supported(repoPath: String) -> Bool {
        let s = (try? String(contentsOfFile: repoPath + "/scripts/pack_nup.py", encoding: .utf8)) ?? ""
        return s.contains("'--verify'")
    }

    func reset() { cancel(); state = .idle; nup = nil }

    func cancel() {
        process?.terminate()
        process = nil
        if isRunning { state = .idle }
    }

    func run(nup: URL, python: String, repoPath: String) {
        cancel()
        self.nup = nup
        state = .running(checked: 0, total: nil)
        let p = Process()
        p.executableURL = URL(fileURLWithPath: python)
        p.arguments = [repoPath + "/scripts/pack_nup.py", nup.path, "--verify"]
        p.currentDirectoryURL = URL(fileURLWithPath: repoPath)
        var env = ProcessInfo.processInfo.environment
        env["PYTHONUNBUFFERED"] = "1"
        p.environment = env
        let out = Pipe(), err = Pipe()
        p.standardOutput = out; p.standardError = err; p.standardInput = FileHandle.nullDevice
        lines = []
        do { try p.run() } catch { state = .failed("No se pudo lanzar Python: \(error.localizedDescription)"); return }
        process = p
        Task {
            async let o: Void = readLines(out.fileHandleForReading) { line in
                guard self.process === p else { return }
                self.lines.append(line)
                if self.process === p, let r = Self.progress(line, total: self.totalSoFar) { self.state = r }
            }
            async let e: Void = readLines(err.fileHandleForReading) { if self.process === p { self.lines.append($0) } }
            _ = await (o, e)
            await Task.detached { p.waitUntilExit() }.value
            guard self.process === p else { return }   // cancelada o sustituida
            self.process = nil
            self.state = Self.result(lines: self.lines, exit: p.terminationStatus)
        }
    }

    private var totalSoFar: Int? { if case .running(_, let t) = state { t } else { nil } }

    // MARK: - Salida de pack_nup.py

    /// «<nombre>: 123,456 files, 12.34 GB» y «  50,000 of 123,456 files checked, 0 damaged».
    nonisolated static func progress(_ line: String, total: Int?) -> State? {
        func int(_ s: Substring) -> Int? { Int(s.replacingOccurrences(of: ",", with: "")) }
        if let m = line.firstMatch(of: /([0-9,]+) of ([0-9,]+) files checked/) {
            return .running(checked: int(m.1) ?? 0, total: int(m.2))
        }
        if let m = line.firstMatch(of: /: ([0-9,]+) files, [0-9.]+ GB$/) {
            return .running(checked: 0, total: int(m.1))
        }
        return nil
    }

    nonisolated static func result(lines: [String], exit: Int32) -> State {
        let red = lines.filter { $0.hasPrefix("[RED] ") }.map { String($0.dropFirst(6)) }
        if exit == 0, let m = lines.lazy.compactMap({ $0.firstMatch(of: /all ([0-9,]+) files match/) }).first {
            return .ok(files: Int(m.1.replacingOccurrences(of: ",", with: "")) ?? 0)
        }
        if let m = red.lazy.compactMap({ $0.firstMatch(of: /^([0-9,]+) of [0-9,]+ files are damaged/) }).first {
            let files = red.filter { $0.firstMatch(of: /files are damaged/) == nil }
            return .damaged(count: Int(m.1.replacingOccurrences(of: ",", with: "")) ?? files.count, files: files)
        }
        // Error al abrir (cabecera, tabla de contenidos, falta zstd…): la última línea [RED] o la última de error.
        let why = red.last ?? lines.last { !$0.trimmingCharacters(in: .whitespaces).isEmpty } ?? "código \(exit)"
        if why.contains("(damaged file)") || why.contains("copied or downloaded partly") { return .damaged(count: 1, files: [why]) }
        return .failed(why)
    }

    /// Solo el nombre del archivo interno de una línea «<ruta del nup>: <archivo> does not match…».
    nonisolated static func shortName(_ line: String) -> String {
        guard let r = line.range(of: ".nup: ") else { return line }
        return String(line[r.upperBound...]).replacingOccurrences(of: " does not match its size or SHA-256 (damaged file)", with: "")
    }
}
