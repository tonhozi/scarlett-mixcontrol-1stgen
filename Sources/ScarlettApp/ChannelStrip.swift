import SwiftUI
import ScarlettCore

/// Names are local metadata; only the source, gain, pan, and switches need
/// the hardware lock. A fixed strip width prevents controls spilling out.
@MainActor
struct ChannelStrip: View {
    let channel: Int
    @Bindable var state: MixerState
    @Environment(\.faderHeight) private var faderHeight
    @State private var nameDraft = ""
    @FocusState private var nameFocused: Bool
    private var defaultName: String { "Channel \(channel + 1)" }
    private func displayedName(_ stored: String) -> String { stored.isEmpty ? defaultName : stored }

    var body: some View {
        let source = state.mixerSources[channel]
        VStack(spacing: StripLayout.vSpacing) {
            header(source: source)
            inputSwitch(source: source)
                .frame(height: StripLayout.switchRowHeight)
                .disabled(!state.canControlHardware)
            panSlider.frame(height: StripLayout.panRowHeight)
            fader.frame(height: faderHeight)
            peakReadout.frame(height: StripLayout.peakReadoutHeight)
            mutesolo.frame(height: StripLayout.controlsHeight)
        }
        .frame(width: StripLayout.width)
        .padding(.vertical, StripLayout.cardPaddingV)
        .padding(.horizontal, 6)
        .background(LinearGradient(colors: [Theme.stripTop, Theme.stripBottom], startPoint: .top, endPoint: .bottom))
        .clipShape(RoundedRectangle(cornerRadius: 5))
        .overlay(RoundedRectangle(cornerRadius: 5)
            .strokeBorder(nameFocused ? Theme.brass : Theme.divider.opacity(0.55), lineWidth: 1))
        .onAppear { nameDraft = displayedName(state.mixerNames[channel]) }
        .onChange(of: nameFocused) { _, focused in
            if !focused { commitName() }
        }
        .onChange(of: state.mixerNames[channel]) { _, value in
            if !nameFocused { nameDraft = displayedName(value) }
        }
    }

    private func header(source: SignalSource) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text(String(format: "%02d", channel + 1))
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                Spacer()
            }
            .foregroundStyle(Theme.textPrimary.opacity(0.75))
            .padding(.horizontal, 3)

            TextField(text: $nameDraft, prompt: Text("Channel \(channel + 1)").foregroundColor(Theme.labelInk.opacity(0.65))) {
                Text("Channel \(channel + 1) name")
            }
                .textFieldStyle(.plain)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.labelInk)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 5)
                .frame(height: 27)
                .background(Theme.labelPaper)
                .clipShape(RoundedRectangle(cornerRadius: 2))
                .focused($nameFocused)
                .onSubmit { commitName(); nameFocused = false }
                .onExitCommand { nameDraft = displayedName(state.mixerNames[channel]); nameFocused = false }
                .accessibilityLabel("Channel \(channel + 1) name")
                .help("Rename channel")

            if state.canControlHardware {
                ThemedMenuPicker(options: state.matrixSourceOptions,
                displayName: { $0.displayName },
                selection: Binding(get: { state.mixerSources[channel] },
                    set: { state.userSetMixerSource(channel: channel, source: $0) }),
                width: StripLayout.width)
                .accessibilityLabel("Channel \(channel + 1) source")
            } else {
                HStack {
                    Text(source.displayName).font(.system(size: 11, weight: .medium))
                    Spacer(minLength: 2)
                    Image(systemName: "lock").font(.system(size: 8))
                }
                .foregroundStyle(Theme.textPrimary.opacity(0.85))
                .padding(.horizontal, 6)
                .frame(height: 20)
                .help("Source assignment locked")
            }
            Rectangle().fill(source.accentColor).frame(height: 2)
        }
        .frame(height: StripLayout.headerHeight)
    }

    private func commitName() {
        let trimmed = String(nameDraft.trimmingCharacters(in: .whitespacesAndNewlines).prefix(48))
        let name = trimmed == defaultName ? "" : trimmed
        if state.mixerNames[channel] != name {
            state.userSetChannelName(channel: channel, name: name)
        }
        nameDraft = displayedName(name)
    }

    @ViewBuilder
    private func inputSwitch(source: SignalSource) -> some View {
        if source == .analog1 && state.profile.impedanceChannels.contains(1) {
            ImpedanceSwitch(value: Binding(get: { state.impedance1 },
                set: { state.userSetImpedance(channel: 1, mode: $0) }))
        } else if source == .analog2 && state.profile.impedanceChannels.contains(2) {
            ImpedanceSwitch(value: Binding(get: { state.impedance2 },
                set: { state.userSetImpedance(channel: 2, mode: $0) }))
        } else if source == .analog3 && state.profile.hiLoChannels.contains(3) {
            HiLoSwitch(value: Binding(get: { state.hi3 }, set: { state.userSetHiLo(channel: 3, hi: $0) }))
        } else if source == .analog4 && state.profile.hiLoChannels.contains(4) {
            HiLoSwitch(value: Binding(get: { state.hi4 }, set: { state.userSetHiLo(channel: 4, hi: $0) }))
        } else {
            Text("—").font(.system(size: 10)).foregroundStyle(Theme.textSecondary.opacity(0.4))
        }
    }

    private var panSlider: some View {
        let pair = MixerState.pairIndex(of: state.selectedBus)
        let pan = state.mixerPans[channel][pair]
        return VStack(spacing: 3) {
            HStack {
                Text("L")
                Spacer()
                Text(abs(pan) < 0.02 ? "PAN · C" : "PAN · \(pan < 0 ? "L" : "R")\(Int(abs(pan) * 100))")
                Spacer()
                Text("R")
            }
            .font(.system(size: 8, weight: .medium, design: .monospaced))
            .foregroundStyle(Theme.textSecondary)
            Slider(value: Binding(get: { pan },
                set: { state.userSetMixerPan(channel: channel, pair: pair, pan: $0) }), in: -1...1)
                .controlSize(.mini)
                .tint(Theme.brass)
                .disabled(!state.canControlHardware)
                .accessibilityLabel("Channel \(channel + 1) pan")
        }
    }

    private var fader: some View {
        let pair = MixerState.pairIndex(of: state.selectedBus)
        return HStack(spacing: 5) {
            VerticalFader(db: Binding(get: { state.mixerLevels[channel][pair] },
                set: { state.userSetMixerLevel(channel: channel, pair: pair, level: $0) }))
                .disabled(!state.canControlHardware)
                .accessibilityLabel("Channel \(channel + 1) level")
                .opacity(state.mixerMutes[channel] ? 0.4 : 1)
            StripMeter(state: state, source: state.mixerSources[channel], profile: state.profile)
            DbScale()
        }
        .frame(height: faderHeight)
        .padding(.horizontal, 4)
    }

    private var peakReadout: some View {
        let source = state.mixerSources[channel]
        let pair = MixerState.pairIndex(of: state.selectedBus)
        return StripReadout(state: state, faderDb: state.mixerLevels[channel][pair],
            faderMuted: state.mixerMutes[channel],
            maxPeak: { StripMeter.level(from: $0.peaksMax, source: source, profile: $0.profile) },
            resetHelp: "Clear this channel's peak") { state.clearMaxPeak(forSource: source) }
    }

    private var mutesolo: some View {
        HStack(spacing: 5) {
            StripButton(letter: "M", active: state.mixerMutes[channel], activeColor: Theme.muteActive) {
                state.userToggleMixerMute(channel: channel)
            }
            .accessibilityLabel("Mute channel \(channel + 1)")
            StripButton(letter: "S", active: state.mixerSolos[channel], activeColor: Theme.soloActive) {
                state.userToggleMixerSolo(channel: channel)
            }
            .accessibilityLabel("Solo channel \(channel + 1)")
            LinkButton(active: state.isLinked(channel)) { state.userToggleLink(channel: channel) }
        }
        .disabled(!state.canControlHardware)
    }
}

/// Compact Line/Instrument toggle for the combo-input strips (Analog 1, 2).
struct ImpedanceSwitch: View {
    @Binding var value: Impedance

    var body: some View {
        Picker("", selection: $value) {
            Text("Line").tag(Impedance.line)
            Text("Inst").tag(Impedance.instrument)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .controlSize(.mini)
        .frame(height: 22)
    }
}

/// Compact Lo/Hi gain toggle for the line-input strips (Analog 3, 4).
struct HiLoSwitch: View {
    @Binding var value: Bool

    var body: some View {
        Picker("", selection: $value) {
            Text("Lo").tag(false)
            Text("Hi").tag(true)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .controlSize(.mini)
        .frame(height: 22)
    }
}

/// Live + peak-hold + max meter for one strip.  Isolated into its own struct
/// so that 20 Hz `peaks*` updates only re-render this view, not the parent
/// strip's fader / pickers / buttons / name field.
@MainActor
struct StripMeter: View {
    @Bindable var state: MixerState
    let source: SignalSource
    let profile: DeviceProfile

    var body: some View {
        let live = Self.level(from: state.peaks, source: source, profile: profile)
        let held = Self.level(from: state.peaksHeld, source: source, profile: profile)
        let max_ = Self.level(from: state.peaksMax, source: source, profile: profile)
        VerticalMeter(db: live, peakDb: held, maxPeakDb: max_)
    }

    static func level(from peaks: PeakReading, source: SignalSource, profile: DeviceProfile) -> Double {
        let bus = MixBus(rawValue: source.rawValue) ?? .off
        return peaks.level(for: bus, profile: profile)
    }
}

/// The strip's readout row, DAW style: the fader's level on the left (under
/// the fader) and the meter's max peak since the last reset on the right
/// (under the meter).  Click the max peak to reset it; at full scale it
/// reads "CLIP" in red, held until the reset.  Reads the peaks itself, so
/// 20 Hz meter updates re-render only this row, not the whole strip.
@MainActor
struct StripReadout: View {
    @Bindable var state: MixerState
    /// The fader's level, or nil for an output without a fader.
    let faderDb: Double?
    var faderMuted = false
    /// The max peak to show, read from `state` (louder side of a pair).
    let maxPeak: (MixerState) -> Double
    let resetHelp: String
    let reset: () -> Void

    var body: some View {
        let peak = maxPeak(state)
        HStack(spacing: 2) {
            // Cubase-style contrast: the fader level bright, the peak dimmer.
            cell(faderDb.map(DbAxis.format) ?? "",
                 color: faderMuted ? Theme.muteActive : Theme.textPrimary)
            Button(action: reset) {
                cell(DbAxis.formatPeak(peak),
                     color: peak >= DbAxis.clip ? Theme.failure : Theme.textSecondary.opacity(0.8))
            }
            .buttonStyle(.plain)
            .help(resetHelp)
        }
    }

    private func cell(_ text: String, color: Color) -> some View {
        ReadoutCell(text: text, color: color)
    }
}

/// One field of a level / peak readout: monospaced figures on a dark
/// inset — the mixer strips' readout row and the menu bar panel.
struct ReadoutCell: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 9, design: .monospaced))
            .foregroundStyle(color)
            .lineLimit(1)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.readoutField)
            .clipShape(RoundedRectangle(cornerRadius: 2))
            .contentShape(Rectangle())
    }
}

/// Small button shown on each strip — toggles whether this channel is in a
/// linked stereo pair with its even/odd partner.  Active = paired.
struct LinkButton: View {
    let active: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "link")
                .font(.system(size: 10, weight: .semibold))
                .frame(width: 22, height: 22)
                .background(active ? Theme.muteActive : Theme.panelRaised)
                .foregroundStyle(active ? .white : Theme.textSecondary)
                .clipShape(RoundedRectangle(cornerRadius: 3))
        }
        .buttonStyle(.plain)
        .help(active ? "Linked stereo pair (click to unlink)" : "Link with adjacent channel")
        .accessibilityLabel(active ? "Unlink stereo pair" : "Link with adjacent channel")
    }
}

struct StripButton: View {
    let letter: String
    let active: Bool
    let activeColor: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(letter)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .frame(width: 26, height: 22)
                .background(active ? activeColor : Theme.panelRaised)
                .foregroundStyle(active ? .white : Theme.textSecondary)
                .clipShape(RoundedRectangle(cornerRadius: 3))
        }
        .buttonStyle(.plain)
    }
}
