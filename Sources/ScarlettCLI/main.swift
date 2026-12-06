import Foundation
import ScarlettCore

// The diagnostic CLI is deliberately read-only in this fork. Hardware
// editing is available through the GUI after explicitly enabling controls.
enum CLIError: Error, CustomStringConvertible {
    case usage(String)
    var description: String { switch self { case .usage(let message): return message } }
}

let usage = """
usage: scarlett-cli <command> [--watch]

  info           Print model, USB identity, and firmware descriptor.
  state          Print a JSON snapshot of readable hardware settings.
  audit-state    Alias for state, suitable for before/after comparison.
  meters         Read peak meters once; --watch polls until interrupted.
  monitor-hw     Read the 18i20 front-panel state; optionally --watch.

All commands are read-only. Hardware editing and flash saves are available
only through the GUI after enabling controls. Experimental write probes are
not included in this fork.
"""

func main() throws {
    let args = Array(CommandLine.arguments.dropFirst())
    guard let cmd = args.first else { print(usage); return }
    if ["help", "-h", "--help"].contains(cmd) { print(usage); return }
    guard ["info", "state", "audit-state", "meters", "monitor-hw"].contains(cmd),
          args.dropFirst().allSatisfy({ $0 == "--watch" }),
          !args.contains("--watch") || ["meters", "monitor-hw"].contains(cmd) else {
        throw CLIError.usage("Unknown command or argument. This diagnostic CLI is read-only.\n" + usage)
    }
    let dev = try ScarlettDevice()  // The write gate remains locked.
    switch cmd == "state" ? "audit-state" : cmd {
    case "audit-state":
        // Raw snapshots avoid assuming that uncertain routing readbacks are
        // real routes. No serial number or other personal data is included.
        var outputs: [[String: Any]] = []
        for output in dev.profile.physicalOutputs where dev.profile.hasGainStage(wValue: output.wValue) {
            outputs.append([
                "destination": Int(output.wValue),
                "attenuation": try dev.controlIn(cmd: 1, value: 0x0201 + output.wValue, index: 0x0a00, length: 2),
                "mute": try dev.controlIn(cmd: 1, value: 0x0101 + output.wValue, index: 0x0a00, length: 2),
            ])
        }
        var matrix: [[String: Any]] = []
        for channel in 0..<dev.profile.matrixInputCount {
            var gains: [[UInt8]] = []
            for bus in 0..<dev.profile.mixBusCount {
                gains.append(try dev.controlIn(cmd: 1, value: 0x0100 + UInt16(channel << 3) + UInt16(bus), index: 0x3c00, length: 2))
            }
            matrix.append([
                "channel": channel,
                "source": try dev.controlIn(cmd: 1, value: 0x0600 + UInt16(channel), index: 0x3200, length: 1),
                "gains": gains,
            ])
        }
        let snapshot: [String: Any] = [
            "model": dev.profile.displayName,
            "productID": Int(dev.profile.productID),
            "firmwareDescriptor": Int(dev.firmwareBCD() ?? 0),
            "clock": try dev.getClockSource().displayName,
            "sampleRate": try dev.getSampleRate(),
            "syncLocked": try dev.getSyncLocked(),
            "masterMute": try dev.getMute(.master),
            "outputs": outputs,
            "matrix": matrix,
            "routingReadback": "unreliable; not represented by this snapshot",
        ]
        let data = try JSONSerialization.data(withJSONObject: snapshot, options: [.prettyPrinted, .sortedKeys])
        print(String(decoding: data, as: UTF8.self))

    case "info":
        print(dev.profile.displayName)
        print(String(format: "USB ID: %04x:%04x", ScarlettDevice.focusriteVID, dev.profile.productID))
        print("Firmware descriptor: \(dev.firmwareBCD().map(String.init) ?? "unknown")")

    case "meters":
        repeat {
            let peaks = try dev.readPeaks()
            print("Inputs: \(peaks.inputs)")
            print("DAW: \(peaks.daw)")
            print("Mix buses: \(peaks.mixer)")
            if args.contains("--watch") { Thread.sleep(forTimeInterval: 0.25) }
        } while args.contains("--watch")

    case "monitor-hw":
        guard dev.profile.hasHardwareMonitorControls else {
            throw CLIError.usage("This model does not expose the 18i20 hardware-monitor controls")
        }
        repeat {
            let state = try dev.getHardwareMonitorControls()
            print("Knob: \(state.potAttenuationDb) dB; mute: \(state.mute); dim: \(state.dim)")
            if args.contains("--watch") { Thread.sleep(forTimeInterval: 0.25) }
        } while args.contains("--watch")

    default:
        preconditionFailure("command validated above")
    }
}

do { try main() }
catch {
    FileHandle.standardError.write(Data("error: \(error)\n".utf8))
    exit(1)
}
