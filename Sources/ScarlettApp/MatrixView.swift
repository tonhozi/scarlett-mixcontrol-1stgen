import SwiftUI
import ScarlettCore

/// A bounded console viewport: input strips scroll, the selected output stays
/// within its own rack, and every local navigation control remains usable.
@MainActor
struct MatrixMixerView: View {
    @Bindable var state: MixerState
    @State private var search = ""
    @State private var outputLabel = "Monitor"
    @Environment(\.compactConsole) private var compact

    private var channels: [Int] {
        (0..<state.profile.matrixInputCount).filter { channel in
            search.isEmpty || "\(channel + 1) \(state.mixerNames[channel]) \(state.mixerSources[channel].displayName)"
                .localizedCaseInsensitiveContains(search)
        }
    }

    private var selectedOutput: (label: String, outputs: [PhysicalOutput])? {
        state.physicalOutputGroups.first { $0.label == outputLabel } ?? state.physicalOutputGroups.first
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollViewReader { proxy in
                VStack(spacing: 0) {
                    mixTabs
                    HStack(spacing: 6) {
                        Text("Channels")
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                                        .foregroundStyle(Theme.textSecondary)
                            .padding(.trailing, 8)
                        ForEach(Array(stride(from: 0, to: state.profile.matrixInputCount, by: 8)), id: \.self) { first in
                            Button("\(first + 1)–\(min(first + 8, state.profile.matrixInputCount))") {
                                search = ""
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    proxy.scrollTo(first, anchor: .topLeading)
                                }
                            }
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .buttonStyle(.bordered)
                            .help("Scroll to channel \(first + 1)")
                        }
                        Spacer(minLength: 12)
                        Menu {
                            ForEach(state.physicalOutputGroups, id: \.label) { group in
                                Button(group.label) { outputLabel = group.label }
                            }
                        } label: {
                            Label(selectedOutput?.label ?? "Outputs", systemImage: "speaker.wave.2")
                                .font(.system(size: 11, weight: .semibold))
                                .frame(width: 136)
                        }
                        .accessibilityLabel("Output strip")
                        .menuStyle(.borderlessButton)
                        .frame(width: 148)
                        .fixedSize()
                    }
                    .padding(.horizontal, 20)
                    .frame(height: compact ? 34 : 42)
                    .background(Theme.panel.opacity(0.45))

                    HStack(alignment: .top, spacing: 0) {
                        ScrollView([.horizontal, .vertical], showsIndicators: true) {
                            HStack(alignment: .top, spacing: 3) {
                                ForEach(channels, id: \.self) { channel in
                                    ChannelStrip(channel: channel, state: state)
                                        .id(channel)
                                }
                                if channels.isEmpty {
                                    ContentUnavailableView.search(text: search)
                                        .frame(width: 320, height: 300)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 12)
                            .padding(.bottom, 24)
                        }
                        .defaultScrollAnchor(.topLeading)
                        .scrollIndicators(.visible)
                        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity)
                        .clipped()
                        .accessibilityLabel("Mixer channels")

                        Rectangle().fill(Theme.divider).frame(width: 1)
                        ScrollView(.vertical, showsIndicators: true) {
                            if let group = selectedOutput {
                                OutputStrip(state: state, title: group.label,
                                            outputs: group.outputs,
                                            showDim: group.outputs.first?.wValue == state.monitorPairLeftWValue)
                                    .padding(.top, 12)
                                    .padding(.bottom, 24)
                            }
                        }
                        .frame(width: 168)
                        .background(Theme.panel.opacity(0.45))
                        .accessibilityLabel("Output rack")
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()

                }
                .environment(\.faderHeight, min(400, max(compact ? 120 : 170, geometry.size.height - 384)))
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.textSecondary)
            TextField("Search", text: $search)
                .textFieldStyle(.plain)
                .accessibilityLabel("Find a channel")
            if !search.isEmpty {
                Button { search = "" } label: { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear channel search")
            }
        }
        .font(.system(size: 11))
        .padding(8)
        .frame(width: 160)
        .background(Theme.panel)
        .clipShape(RoundedRectangle(cornerRadius: 3))
    }

    private var mixTabs: some View {
        HStack(spacing: 5) {
            ForEach(0..<state.stereoPairCount, id: \.self) { pair in
                let selected = state.selectedBus.stereoPairIndex == pair
                Button { state.selectedBus = .fromMatrixIndex(pair * 2) } label: {
                    VStack(spacing: 3) {
                        Text("MIX \(pair * 2 + 1)–\(pair * 2 + 2)")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                    }
                    .frame(width: 88, height: 30)
                    .foregroundStyle(selected ? Theme.labelInk : Theme.textSecondary)
                    .background(selected ? Theme.brass : Theme.panel)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Mix \(pair * 2 + 1)–\(pair * 2 + 2)")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
            Spacer(minLength: 8)
            searchField
            Button { state.clearMaxPeaks() } label: {
                Image(systemName: "arrow.counterclockwise").frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Clear peaks")
            .help("Clear held peak levels")
            MasterMuteButton(state: state)
                .disabled(!state.canControlHardware)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
}
