import SwiftUI
import AppKit

struct SettingsView: View {
    @ObservedObject var midiManager: MIDIManager
    @ObservedObject var presetStore: PresetStore
    @State private var showingResetConfirmation = false
    @State private var fileStatusMessage: String?

    private var sortedPresets: [AmplifierPreset] {
        presetStore.sortedPresets
    }

    private func availablePrograms(for preset: AmplifierPreset) -> [Int] {
        let usedPrograms = Set(
            sortedPresets
                .filter { $0.id != preset.id }
                .map(\.program)
        )

        return (1...128).filter { program in
            program == preset.program || !usedPrograms.contains(program)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                midiSection
                presetsSection
            }
            .padding(18)
        }
        .frame(minWidth: 860, minHeight: 760)
        .background(AppBackground())
        .alert("Restaurar botones por defecto", isPresented: $showingResetConfirmation) {
            Button("Cancelar", role: .cancel) {}
            Button("Restaurar", role: .destructive) {
                presetStore.resetToDefaults()
            }
        } message: {
            Text("Se reemplazara la configuracion actual por los 16 botones iniciales del Tubemeister 36.")
        }
    }

    private var midiSection: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Salida MIDI")
                            .font(.headline)

                        HStack(spacing: 8) {
                            Picker("Salida MIDI", selection: $midiManager.selectedDestinationID) {
                                if midiManager.destinations.isEmpty {
                                    Text("No hay salidas MIDI").tag(0)
                                } else {
                                    ForEach(midiManager.destinations) { destination in
                                        Text(destination.name).tag(destination.id)
                                    }
                                }
                            }
                            .frame(maxWidth: 360)

                            Button {
                                midiManager.refreshDestinations()
                            } label: {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 12, weight: .semibold))
                                    .frame(width: 28, height: 28)
                            }
                            .buttonStyle(.bordered)
                            .help("Actualizar salidas MIDI")
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Canal MIDI")
                            .font(.headline)

                        Stepper(value: $midiManager.channel, in: 1...16) {
                            Text("Canal \(midiManager.channel)")
                                .monospacedDigit()
                        }
                        .frame(width: 120)
                    }

                    Spacer(minLength: 0)
                }
            }
            .padding(.top, 4)
        } label: {
            Text("Ajustes MIDI")
                .font(.headline.weight(.bold))
        }
    }

    private var presetsSection: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Button {
                        presetStore.addPreset()
                    } label: {
                        Label("Nuevo boton", systemImage: "plus")
                    }
                    .disabled(!presetStore.canAddPreset)

                    Button {
                        showingResetConfirmation = true
                    } label: {
                        Label("Valores por defecto", systemImage: "arrow.counterclockwise")
                    }

                    Button {
                        exportPresets()
                    } label: {
                        Label("Guardar copia", systemImage: "square.and.arrow.down")
                    }

                    Button {
                        importPresets()
                    } label: {
                        Label("Cargar copia", systemImage: "square.and.arrow.up")
                    }

                    Spacer()

                    Text("\(presetStore.presets.count) / 128")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let validationMessage = presetStore.validationMessage {
                    Text(validationMessage)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                if let fileStatusMessage {
                    Text(fileStatusMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 0) {
                    PresetTableHeader()

                    Divider()

                    LazyVStack(spacing: 0) {
                        ForEach(Array(sortedPresets.enumerated()), id: \.element.id) { index, preset in
                            PresetEditorRow(
                                preset: preset,
                                availablePrograms: availablePrograms(for: preset)
                            ) { updatedPreset in
                                presetStore.updatePreset(updatedPreset)
                            } onDelete: {
                                presetStore.deletePreset(id: preset.id)
                            }

                            if index < sortedPresets.count - 1 {
                                Divider()
                            }
                        }
                    }
                }
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
            }
            .padding(.top, 4)
        } label: {
            Text("Botones")
                .font(.headline.weight(.bold))
        }
    }

    private func exportPresets() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = "Tubemeister36-Buttons.json"
        panel.title = "Guardar configuracion de botones"

        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            try presetStore.exportPresets(to: url)
            fileStatusMessage = "Configuracion guardada en \(url.lastPathComponent)."
        } catch {
            fileStatusMessage = error.localizedDescription
        }
    }

    private func importPresets() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "Cargar configuracion de botones"

        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            try presetStore.importPresets(from: url)
            fileStatusMessage = "Configuracion cargada desde \(url.lastPathComponent)."
        } catch {
            fileStatusMessage = error.localizedDescription
        }
    }
}

private struct PresetTableHeader: View {
    var body: some View {
        HStack(spacing: 10) {
            headerCell("Programa", width: 110, alignment: .leading)
            headerCell("Canal", width: 150, alignment: .leading)
            headerCell("Potencia", width: 130, alignment: .leading)
            headerCell("FX Loop", width: 120, alignment: .leading)
            headerCell("Reverb", width: 120, alignment: .leading)
            headerCell("Borrar", width: 70, alignment: .center)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(nsColor: .controlBackgroundColor))
    }

    private func headerCell(_ title: String, width: CGFloat, alignment: Alignment) -> some View {
        Text(title)
            .font(.caption.weight(.bold))
            .foregroundStyle(.secondary)
            .frame(width: width, alignment: alignment)
    }
}

private struct PresetEditorRow: View {
    @State private var preset: AmplifierPreset

    let availablePrograms: [Int]
    let onChange: (AmplifierPreset) -> Void
    let onDelete: () -> Void

    init(
        preset: AmplifierPreset,
        availablePrograms: [Int],
        onChange: @escaping (AmplifierPreset) -> Void,
        onDelete: @escaping () -> Void
    ) {
        _preset = State(initialValue: preset)
        self.availablePrograms = availablePrograms
        self.onChange = onChange
        self.onDelete = onDelete
    }

    var body: some View {
        HStack(spacing: 10) {
            Picker("", selection: binding(\.program)) {
                ForEach(availablePrograms, id: \.self) { program in
                    Text("\(program)").tag(program)
                }
            }
            .labelsHidden()
            .frame(width: 110)

            compactPicker(selection: binding(\.preamp), values: PreampOption.allCases, width: 150)
            compactPicker(selection: binding(\.power), values: PowerOption.allCases, width: 130)
            compactPicker(selection: fxBinding, values: ToggleOption.allCases, width: 120)
            compactPicker(selection: reverbBinding, values: ToggleOption.allCases, width: 120)

            Button(role: .destructive, action: onDelete) {
                Image(systemName: "trash")
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.borderless)
            .frame(width: 70)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .onChange(of: preset) { _, newValue in
            onChange(newValue)
        }
    }

    private func binding<Value>(_ keyPath: WritableKeyPath<AmplifierPreset, Value>) -> Binding<Value> {
        Binding(
            get: { preset[keyPath: keyPath] },
            set: { preset[keyPath: keyPath] = $0 }
        )
    }

    private var fxBinding: Binding<ToggleOption> {
        Binding(
            get: { ToggleOption(preset.fxLoop) },
            set: { preset.fxLoop = $0.boolValue }
        )
    }

    private var reverbBinding: Binding<ToggleOption> {
        Binding(
            get: { ToggleOption(preset.reverb) },
            set: { preset.reverb = $0.boolValue }
        )
    }

    private func compactPicker<Value: Hashable & Identifiable>(
        selection: Binding<Value>,
        values: [Value],
        width: CGFloat
    ) -> some View where Value: RawRepresentable, Value.RawValue == String {
        Picker("", selection: selection) {
            ForEach(values) { value in
                Text(value.rawValue).tag(value)
            }
        }
        .labelsHidden()
        .frame(width: width)
    }
}
