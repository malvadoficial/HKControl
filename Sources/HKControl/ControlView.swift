import SwiftUI

struct ControlView: View {
    @ObservedObject var midiManager: MIDIManager
    @ObservedObject var presetStore: PresetStore

    private let columns = [
        GridItem(.adaptive(minimum: 108, maximum: 128), spacing: 8)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                amplifierImages
                presetsGrid
                footer
            }
            .padding(16)
        }
        .frame(minWidth: 760, minHeight: 760)
        .background(AppBackground())
    }

    private var header: some View {
        Text("Hughes & Kettner Tubemeister 36 Control")
            .font(.system(size: 24, weight: .bold))
            .frame(maxWidth: .infinity, alignment: .center)
            .multilineTextAlignment(.center)
    }

    private var amplifierImages: some View {
        VStack(spacing: 8) {
            amplifierImage(named: "AmplifierFront")
            amplifierImage(named: "AmplifierRear")
        }
    }

    private var presetsGrid: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(presetStore.sortedPresets) { preset in
                Button {
                    midiManager.send(program: preset.program)
                } label: {
                    presetCard(for: preset)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(midiManager.statusMessage)
                .font(.footnote)

            if let lastSentProgram = midiManager.lastSentProgram {
                Text("Ultimo programa enviado: \(lastSentProgram)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func amplifierImage(named assetName: String) -> some View {
        if assetName == "AmplifierFront" {
            frontAmplifierImage
        } else if assetName == "AmplifierRear" {
            rearAmplifierImage
        } else {
            Image(assetName)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
        }
    }

    private var frontAmplifierImage: some View {
        GeometryReader { proxy in
            let width = min(proxy.size.width, 720)
            let height = width * (368.0 / 944.0)
            let activeChannel = activeChannelName

            ZStack {
                Image("AmplifierFront")
                    .resizable()
                    .scaledToFit()
                    .frame(width: width, height: height)

                if let activeChannel {
                    channelIndicatorOverlay(for: activeChannel, in: CGSize(width: width, height: height))
                }
            }
            .frame(width: width, height: height)
            .frame(maxWidth: .infinity)
        }
        .frame(height: 281)
    }

    private var rearAmplifierImage: some View {
        GeometryReader { proxy in
            let width = min(proxy.size.width, 720)
            let height = width * (368.0 / 944.0)
            let activePower = activePowerLabel
            let isFXLoopActive = activeFXLoopState
            let isReverbActive = activeReverbState

            ZStack {
                Image("AmplifierRear")
                    .resizable()
                    .scaledToFit()
                    .frame(width: width, height: height)

                if let activePower {
                    powerIndicatorOverlay(for: activePower, in: CGSize(width: width, height: height))
                }

                if isFXLoopActive {
                    fxLoopIndicatorOverlay(in: CGSize(width: width, height: height))
                }

                if isReverbActive {
                    reverbIndicatorOverlay(in: CGSize(width: width, height: height))
                }
            }
            .frame(width: width, height: height)
            .frame(maxWidth: .infinity)
        }
        .frame(height: 281)
    }

    private func presetCard(for preset: AmplifierPreset) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(cardBackground(for: preset))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(cardBorder(for: preset), lineWidth: 1)
                )

            VStack(spacing: 4) {
                HStack(alignment: .top) {
                    Text(preset.preamp.rawValue)
                        .font(.system(size: 10, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .foregroundStyle(channelColor(for: preset))

                    Spacer()

                    Text(preset.powerLabel)
                        .font(.system(size: 9, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .foregroundStyle(.black)
                }

                Spacer(minLength: 0)

                Text("\(preset.program)")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.blue)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 0)

                HStack(alignment: .bottom) {
                    Text(preset.fxLabel)
                        .font(.system(size: 6.5, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(.gray)

                    Spacer()

                    Text(preset.reverbLabel)
                        .font(.system(size: 6.5, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(.gray)
                }
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 6)
        }
        .frame(minHeight: 70)
    }

    private func channelColor(for preset: AmplifierPreset) -> Color {
        switch preset.preamp {
        case .clean:
            return .blue
        case .crunch:
            return Color(red: 0.86, green: 0.63, blue: 0.08)
        case .lead:
            return .red
        }
    }

    private func cardBackground(for preset: AmplifierPreset) -> Color {
        if midiManager.lastSentProgram == preset.program {
            return Color(red: 0.89, green: 0.95, blue: 1.0)
        }

        return Color.white
    }

    private func cardBorder(for preset: AmplifierPreset) -> Color {
        if midiManager.lastSentProgram == preset.program {
            return Color.blue.opacity(0.75)
        }

        return Color.black.opacity(0.12)
    }

    private var activePreset: AmplifierPreset? {
        guard let lastSentProgram else { return nil }
        return presetStore.sortedPresets.first(where: { $0.program == lastSentProgram })
    }

    private var lastSentProgram: Int? {
        midiManager.lastSentProgram
    }

    private var activeChannelName: String? {
        activePreset?.preamp.rawValue
    }

    private var activePowerLabel: String? {
        guard let power = activePreset?.powerLabel else { return nil }
        return power == PowerOption.thirtySix.rawValue ? nil : power
    }

    private var activeFXLoopState: Bool {
        activePreset?.fxLoop ?? false
    }

    private var activeReverbState: Bool {
        activePreset?.reverb ?? false
    }

    @ViewBuilder
    private func channelIndicatorOverlay(for channel: String, in size: CGSize) -> some View {
        let indicatorSize = size.width * 0.028
        let position = indicatorPosition(for: channel, in: size)

        if let assetName = indicatorAssetName(for: channel) {
            Image(assetName)
                .resizable()
                .scaledToFit()
                .frame(width: indicatorSize, height: indicatorSize)
                .position(x: position.x, y: position.y)
        }
    }

    private func indicatorAssetName(for channel: String) -> String? {
        switch channel {
        case PreampOption.clean.rawValue:
            return "IndicatorBlue"
        case PreampOption.crunch.rawValue:
            return "IndicatorYellow"
        case PreampOption.lead.rawValue:
            return "IndicatorRed"
        default:
            return nil
        }
    }

    private func indicatorPosition(for channel: String, in size: CGSize) -> CGPoint {
        switch channel {
        case PreampOption.lead.rawValue:
            return CGPoint(x: size.width * 0.414, y: size.height * 0.673)
        case PreampOption.crunch.rawValue:
            return CGPoint(x: size.width * 0.524, y: size.height * 0.673)
        case PreampOption.clean.rawValue:
            return CGPoint(x: size.width * 0.812, y: size.height * 0.673)
        default:
            return CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        }
    }

    @ViewBuilder
    private func powerIndicatorOverlay(for power: String, in size: CGSize) -> some View {
        if let position = powerIndicatorPosition(for: power, in: size) {
            let indicatorSize = size.width * 0.024

            Image("IndicatorYellow")
                .resizable()
                .scaledToFit()
                .frame(width: indicatorSize, height: indicatorSize)
                .position(x: position.x, y: position.y)
        }
    }

    private func powerIndicatorPosition(for power: String, in size: CGSize) -> CGPoint? {
        switch power {
        case PowerOption.eighteen.rawValue:
            return CGPoint(x: size.width * 0.628, y: size.height * 0.794)
        case PowerOption.five.rawValue:
            return CGPoint(x: size.width * 0.653, y: size.height * 0.794)
        case PowerOption.one.rawValue:
            return CGPoint(x: size.width * 0.679, y: size.height * 0.794)
        case PowerOption.zero.rawValue:
            return CGPoint(x: size.width * 0.704, y: size.height * 0.794)
        default:
            return nil
        }
    }

    private func fxLoopIndicatorOverlay(in size: CGSize) -> some View {
        let indicatorSize = size.width * 0.024
        let position = fxLoopIndicatorPosition(in: size)

        return Image("IndicatorYellow")
            .resizable()
            .scaledToFit()
            .frame(width: indicatorSize, height: indicatorSize)
            .position(x: position.x, y: position.y)
    }

    private func fxLoopIndicatorPosition(in size: CGSize) -> CGPoint {
        CGPoint(x: size.width * 0.378, y: size.height * 0.794)
    }

    private func reverbIndicatorOverlay(in size: CGSize) -> some View {
        let indicatorSize = size.width * 0.024
        let position = reverbIndicatorPosition(in: size)

        return Image("IndicatorYellow")
            .resizable()
            .scaledToFit()
            .frame(width: indicatorSize, height: indicatorSize)
            .position(x: position.x, y: position.y)
    }

    private func reverbIndicatorPosition(in size: CGSize) -> CGPoint {
        CGPoint(x: size.width * 0.466, y: size.height * 0.794)
    }
}
