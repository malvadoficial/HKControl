import CoreMIDI
import Foundation
import Combine

struct MIDIEndpoint: Identifiable, Equatable, Hashable {
    let id: Int
    let ref: MIDIEndpointRef
    let name: String

    static func == (lhs: MIDIEndpoint, rhs: MIDIEndpoint) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

enum MIDIManagerError: LocalizedError {
    case clientCreation(OSStatus)
    case outputPortCreation(OSStatus)
    case destinationNotFound
    case sendFailed(OSStatus)

    var errorDescription: String? {
        switch self {
        case .clientCreation(let status):
            return "No se pudo crear el cliente MIDI (\(status))."
        case .outputPortCreation(let status):
            return "No se pudo crear el puerto de salida MIDI (\(status))."
        case .destinationNotFound:
            return "La salida MIDI seleccionada ya no está disponible."
        case .sendFailed(let status):
            return "No se pudo enviar el mensaje MIDI (\(status))."
        }
    }
}

@MainActor
final class MIDIManager: ObservableObject {
    @Published private(set) var destinations: [MIDIEndpoint] = []
    @Published var selectedDestinationID: Int = 0 {
        didSet {
            UserDefaults.standard.set(selectedDestinationID, forKey: Self.destinationDefaultsKey)
        }
    }

    @Published var channel: Int = 1 {
        didSet {
            let clampedValue = min(max(channel, 1), 16)
            if channel != clampedValue {
                channel = clampedValue
                return
            }

            UserDefaults.standard.set(clampedValue, forKey: Self.channelDefaultsKey)
        }
    }

    @Published var lastSentProgram: Int?
    @Published var statusMessage = "Selecciona una salida MIDI para empezar."

    private var client = MIDIClientRef()
    private var outputPort = MIDIPortRef()

    private static let destinationDefaultsKey = "SelectedDestinationID"
    private static let channelDefaultsKey = "MIDIChannel"

    init() {
        channel = UserDefaults.standard.object(forKey: Self.channelDefaultsKey) as? Int ?? 1
        selectedDestinationID = UserDefaults.standard.object(forKey: Self.destinationDefaultsKey) as? Int ?? 0
        setupMIDI()
        refreshDestinations()
    }

    func refreshDestinations() {
        destinations = Self.fetchDestinations()

        if selectedDestinationID != 0,
           destinations.contains(where: { $0.id == selectedDestinationID }) {
            statusMessage = "Salida MIDI lista."
            return
        }

        if let storedID = UserDefaults.standard.object(forKey: Self.destinationDefaultsKey) as? Int,
           destinations.contains(where: { $0.id == storedID }) {
            selectedDestinationID = storedID
            statusMessage = "Salida MIDI restaurada."
        } else {
            selectedDestinationID = destinations.first?.id ?? 0
            statusMessage = destinations.isEmpty
                ? "No hay salidas MIDI disponibles."
                : "Salida MIDI seleccionada automáticamente."
        }
    }

    func send(program: Int) {
        do {
            let isResendingCurrentProgram = lastSentProgram == program
            try sendProgramChange(program: program, channel: channel)

            if isResendingCurrentProgram {
                try sendProgramChange(program: program, channel: channel)
            }

            if isResendingCurrentProgram {
                lastSentProgram = nil
            }
            lastSentProgram = program

            let destinationName = selectedDestination?.name ?? "salida desconocida"
            let actionText = isResendingCurrentProgram ? "Reenviado" : "Enviado"
            statusMessage = "\(actionText) programa \(program) por canal \(channel) a \(destinationName)."
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    private var selectedDestination: MIDIEndpoint? {
        guard selectedDestinationID != 0 else { return nil }
        return destinations.first(where: { $0.id == selectedDestinationID })
    }

    private func setupMIDI() {
        let clientStatus = MIDIClientCreateWithBlock("HKControl Client" as CFString, &client) { _ in }
        guard clientStatus == noErr else {
            statusMessage = MIDIManagerError.clientCreation(clientStatus).localizedDescription
            return
        }

        let portStatus = MIDIOutputPortCreate(client, "HKControl Output" as CFString, &outputPort)
        guard portStatus == noErr else {
            statusMessage = MIDIManagerError.outputPortCreation(portStatus).localizedDescription
            return
        }
    }

    private func sendProgramChange(program: Int, channel: Int) throws {
        guard let destination = selectedDestination else {
            throw MIDIManagerError.destinationNotFound
        }

        let midiProgram = UInt8(max(0, min(program - 1, 127)))
        let midiChannel = UInt8(max(0, min(channel - 1, 15)))
        let bytes: [UInt8] = [0xC0 | midiChannel, midiProgram]

        let bufferSize = 1024
        let rawBuffer = UnsafeMutableRawPointer.allocate(
            byteCount: bufferSize,
            alignment: MemoryLayout<MIDIPacketList>.alignment
        )
        defer { rawBuffer.deallocate() }

        let packetList = rawBuffer.bindMemory(to: MIDIPacketList.self, capacity: 1)
        var packet = MIDIPacketListInit(packetList)
        packet = MIDIPacketListAdd(packetList, bufferSize, packet, 0, bytes.count, bytes)

        let status = MIDISend(outputPort, destination.ref, packetList)
        guard status == noErr else {
            throw MIDIManagerError.sendFailed(status)
        }
    }

    private static func fetchDestinations() -> [MIDIEndpoint] {
        let count = MIDIGetNumberOfDestinations()
        return (0..<count).compactMap { index in
            let endpoint = MIDIGetDestination(index)
            guard endpoint != 0 else { return nil }

            var uniqueID: MIDIUniqueID = 0
            let idStatus = MIDIObjectGetIntegerProperty(endpoint, kMIDIPropertyUniqueID, &uniqueID)
            guard idStatus == noErr else { return nil }

            return MIDIEndpoint(
                id: Int(uniqueID),
                ref: endpoint,
                name: endpoint.displayName
            )
        }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}

private extension MIDIObjectRef {
    var displayName: String {
        var unmanagedName: Unmanaged<CFString>?
        let displayStatus = MIDIObjectGetStringProperty(self, kMIDIPropertyDisplayName, &unmanagedName)
        if displayStatus == noErr, let unmanagedName {
            return unmanagedName.takeRetainedValue() as String
        }

        var unmanagedFallback: Unmanaged<CFString>?
        let fallbackStatus = MIDIObjectGetStringProperty(self, kMIDIPropertyName, &unmanagedFallback)
        if fallbackStatus == noErr, let unmanagedFallback {
            return unmanagedFallback.takeRetainedValue() as String
        }

        return "Destino MIDI sin nombre"
    }
}
