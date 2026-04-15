import Foundation

enum PresetFileError: LocalizedError {
    case invalidPresetCount
    case duplicatePrograms
    case programOutOfRange(Int)

    var errorDescription: String? {
        switch self {
        case .invalidPresetCount:
            return "El fichero no es valido. Solo se permiten entre 1 y 128 botones."
        case .duplicatePrograms:
            return "El fichero contiene programas MIDI repetidos."
        case .programOutOfRange(let program):
            return "El programa \(program) esta fuera de rango. Usa valores del 1 al 128."
        }
    }
}

@MainActor
final class PresetStore: ObservableObject {
    @Published private(set) var presets: [AmplifierPreset]

    private let defaultsKey = "AmplifierPresets"

    init() {
        if let data = UserDefaults.standard.data(forKey: defaultsKey),
           let decoded = try? JSONDecoder().decode([AmplifierPreset].self, from: data),
           !decoded.isEmpty {
            presets = decoded
        } else {
            presets = AmplifierPreset.tubeMeister36Defaults
        }
    }

    var sortedPresets: [AmplifierPreset] {
        presets.sorted { lhs, rhs in
            if lhs.program == rhs.program {
                return lhs.id.uuidString < rhs.id.uuidString
            }
            return lhs.program < rhs.program
        }
    }

    var canAddPreset: Bool {
        presets.count < 128
    }

    var duplicatePrograms: Set<Int> {
        let grouped = Dictionary(grouping: presets, by: \.program)
        return Set(grouped.compactMap { key, value in
            value.count > 1 ? key : nil
        })
    }

    var validationMessage: String? {
        if presets.count > 128 {
            return "Solo se permiten 128 botones."
        }

        if let duplicated = duplicatePrograms.sorted().first {
            return "El programa \(duplicated) esta repetido. Cada boton debe tener un programa unico."
        }

        if let invalidProgram = presets.map(\.program).first(where: { $0 < 1 || $0 > 128 }) {
            return "El programa \(invalidProgram) esta fuera de rango. Usa valores del 1 al 128."
        }

        return nil
    }

    func addPreset() {
        guard canAddPreset else { return }

        let nextProgram = firstAvailableProgram()
        presets.append(
            AmplifierPreset(
                program: nextProgram,
                preamp: .clean,
                power: .thirtySix,
                fxLoop: false,
                reverb: false
            )
        )
        persist()
    }

    func deletePreset(id: UUID) {
        presets.removeAll { $0.id == id }
        persist()
    }

    func updatePreset(_ preset: AmplifierPreset) {
        guard let index = presets.firstIndex(where: { $0.id == preset.id }) else { return }
        let duplicatedProgramExists = presets.contains { existingPreset in
            existingPreset.id != preset.id && existingPreset.program == preset.program
        }
        guard !duplicatedProgramExists else { return }

        presets[index] = preset
        persist()
    }

    func resetToDefaults() {
        presets = AmplifierPreset.tubeMeister36Defaults
        persist()
    }

    func exportPresets(to url: URL) throws {
        let data = try JSONEncoder().encode(sortedPresets)
        try data.write(to: url, options: .atomic)
    }

    func importPresets(from url: URL) throws {
        let data = try Data(contentsOf: url)
        let importedPresets = try JSONDecoder().decode([AmplifierPreset].self, from: data)
        try validateImportedPresets(importedPresets)
        presets = importedPresets
        persist()
    }

    private func firstAvailableProgram() -> Int {
        let usedPrograms = Set(presets.map(\.program))
        return (1...128).first(where: { !usedPrograms.contains($0) }) ?? min(128, presets.count + 1)
    }

    private func validateImportedPresets(_ importedPresets: [AmplifierPreset]) throws {
        guard !importedPresets.isEmpty, importedPresets.count <= 128 else {
            throw PresetFileError.invalidPresetCount
        }

        let programs = importedPresets.map(\.program)
        if Set(programs).count != programs.count {
            throw PresetFileError.duplicatePrograms
        }

        if let invalidProgram = programs.first(where: { $0 < 1 || $0 > 128 }) {
            throw PresetFileError.programOutOfRange(invalidProgram)
        }
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(presets) else { return }
        UserDefaults.standard.set(data, forKey: defaultsKey)
    }
}
