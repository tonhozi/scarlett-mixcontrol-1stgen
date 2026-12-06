import SwiftUI
import ScarlettCore

@MainActor
struct ConsoleWorkspace: View {
    @Bindable var state: MixerState
    @State private var tab: AppTab = .mixer
    @State private var compact = false
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(spacing: 0) {
            header
            Rectangle().fill(Theme.divider).frame(height: 1)
            Group {
                switch tab {
                case .mixer: MatrixMixerView(state: state)
                case .routing: RoutingView(state: state)
                case .presets: PresetsView(state: state)
                case .device: DeviceView(state: state)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            statusBar
        }
        .background(Theme.background)
        .foregroundStyle(Theme.textPrimary)
        .tint(Theme.brass)
        .preferredColorScheme(.dark)
        .environment(\.compactConsole, compact)
        .onGeometryChange(for: Bool.self) { $0.size.height < 680 } action: { compact = $0 }
        .onAppear { AppController.shared.openWindowAction = openWindow }
    }

    private var header: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(state.profile.modelName).font(.system(size: 13, weight: .semibold))
                Text("1st Gen").font(.system(size: 10)).foregroundStyle(Theme.textSecondary)
            }
            Rectangle().fill(Theme.divider).frame(width: 1, height: 24)
            HStack(spacing: 4) {
                ForEach(AppTab.allCases) { item in
                    Button { tab = item } label: {
                        Text(item.label)
                            .font(.system(size: 12, weight: .medium))
                            .padding(.horizontal, 13)
                            .frame(height: 30)
                            .foregroundStyle(tab == item ? Theme.brass : Theme.textSecondary)
                            .background(tab == item ? Theme.panelRaised : .clear)
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(tab == item ? .isSelected : [])
                }
            }
            Spacer(minLength: 8)
            Circle().fill(state.isConnected ? Theme.success : Theme.brass)
                .frame(width: 6, height: 6)
                .help(state.isConnected ? "USB connected" : "USB disconnected")
                .accessibilityLabel(state.isConnected ? "USB connected" : "USB disconnected")
            Button { AppController.shared.showSettings(openSettings) } label: {
                Image(systemName: "gearshape").font(.system(size: 14)).frame(width: 26, height: 26)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(Theme.panel)
    }

    private var statusBar: some View {
        HStack(spacing: 10) {
            Circle().fill(state.syncLocked ? Theme.success : Theme.brass).frame(width: 5, height: 5)
            Text(state.isConnected ? (state.syncLocked ? "Sync" : "No sync") : "Offline")
            Text("/").foregroundStyle(Theme.divider)
            Text(SampleRateOption(rawValue: state.sampleRate)?.displayName ?? "—")
            Text("/").foregroundStyle(Theme.divider)
            Text(state.clock.displayName)
            Spacer(minLength: 8)
            Button {
                state.userSetHardwareControlsEnabled(!state.hardwareControlsEnabled)
            } label: {
                Image(systemName: state.hardwareControlsEnabled ? "lock.open" : "lock")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(state.hardwareControlsEnabled ? Theme.success : Theme.brass)
                    .frame(width: 28, height: 24)
            }
            .buttonStyle(.plain)
            .disabled(!state.isConnected)
            .accessibilityLabel(state.hardwareControlsEnabled ? "Lock hardware controls" : "Unlock hardware controls")
            .accessibilityValue(state.hardwareControlsEnabled ? "Unlocked" : "Locked")
            .help(state.hardwareControlsEnabled ? "Lock hardware controls" : "Unlock hardware controls")
        }
        .font(.system(size: 10, weight: .medium, design: .monospaced))
        .lineLimit(1)
        .padding(.horizontal, 20)
        .frame(height: 28)
        .background(Theme.panel)
        .overlay(alignment: .top) { Rectangle().fill(Theme.divider).frame(height: 1) }
    }
}
