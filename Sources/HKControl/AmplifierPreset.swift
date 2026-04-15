import Foundation

enum PreampOption: String, CaseIterable, Codable, Identifiable {
    case clean = "Clean"
    case crunch = "Crunch"
    case lead = "Lead"

    var id: String { rawValue }
    var title: String { rawValue }
}

enum PowerOption: String, CaseIterable, Codable, Identifiable {
    case zero = "0W"
    case one = "1W"
    case five = "5W"
    case eighteen = "18W"
    case thirtySix = "36W"

    var id: String { rawValue }
    var title: String { rawValue }
}

enum ToggleOption: String, CaseIterable, Codable, Identifiable {
    case on = "ON"
    case off = "OFF"

    var id: String { rawValue }
    var title: String { rawValue }
    var boolValue: Bool { self == .on }

    init(_ value: Bool) {
        self = value ? .on : .off
    }
}

struct AmplifierPreset: Identifiable, Hashable, Codable {
    var id: UUID
    var program: Int
    var preamp: PreampOption
    var power: PowerOption
    var fxLoop: Bool
    var reverb: Bool

    init(
        id: UUID = UUID(),
        program: Int,
        preamp: PreampOption,
        power: PowerOption,
        fxLoop: Bool,
        reverb: Bool
    ) {
        self.id = id
        self.program = program
        self.preamp = preamp
        self.power = power
        self.fxLoop = fxLoop
        self.reverb = reverb
    }

    var title: String {
        "\(program). \(preamp.rawValue) \(power.rawValue)"
    }

    var powerLabel: String {
        power.rawValue
    }

    var fxLabel: String {
        fxLoop ? "FX ON" : "FX OFF"
    }

    var reverbLabel: String {
        reverb ? "Reverb ON" : "Reverb OFF"
    }
}

extension AmplifierPreset {
    static let tubeMeister36Defaults: [AmplifierPreset] = [
        AmplifierPreset(program: 1, preamp: .clean, power: .thirtySix, fxLoop: false, reverb: true),
        AmplifierPreset(program: 2, preamp: .crunch, power: .thirtySix, fxLoop: false, reverb: false),
        AmplifierPreset(program: 3, preamp: .lead, power: .thirtySix, fxLoop: false, reverb: false),
        AmplifierPreset(program: 4, preamp: .clean, power: .zero, fxLoop: false, reverb: false),
        AmplifierPreset(program: 5, preamp: .clean, power: .eighteen, fxLoop: false, reverb: true),
        AmplifierPreset(program: 6, preamp: .crunch, power: .eighteen, fxLoop: false, reverb: false),
        AmplifierPreset(program: 7, preamp: .lead, power: .eighteen, fxLoop: false, reverb: false),
        AmplifierPreset(program: 8, preamp: .clean, power: .zero, fxLoop: false, reverb: false),
        AmplifierPreset(program: 9, preamp: .clean, power: .five, fxLoop: false, reverb: true),
        AmplifierPreset(program: 10, preamp: .crunch, power: .five, fxLoop: false, reverb: false),
        AmplifierPreset(program: 11, preamp: .lead, power: .five, fxLoop: false, reverb: false),
        AmplifierPreset(program: 12, preamp: .clean, power: .zero, fxLoop: false, reverb: false),
        AmplifierPreset(program: 13, preamp: .clean, power: .one, fxLoop: false, reverb: true),
        AmplifierPreset(program: 14, preamp: .crunch, power: .one, fxLoop: false, reverb: false),
        AmplifierPreset(program: 15, preamp: .lead, power: .one, fxLoop: false, reverb: false),
        AmplifierPreset(program: 16, preamp: .clean, power: .zero, fxLoop: false, reverb: false)
    ]
}
