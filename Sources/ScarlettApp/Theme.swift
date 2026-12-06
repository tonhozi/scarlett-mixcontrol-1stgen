import SwiftUI
import ScarlettCore

enum AppInfo {
    /// Read from the bundle's `CFBundleShortVersionString` (set by
    /// `scripts/make-app.sh` from the git tag) so the displayed version can't
    /// drift from the actual release. Falls back to "dev" when run without a
    /// bundle (e.g. `swift run`).
    static let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"
    /// `version` for display: "v0.2.1", but plain "dev" rather than "vdev".
    static var displayVersion: String {
        version.first?.isNumber == true ? "v\(version)" : version
    }
    static let repositoryURL = URL(string: "https://github.com/tonhozi/scarlett-mixcontrol-1stgen")!
}

/// Pixel-exact section heights shared by every strip in the mixer (channel,
/// DAW, output). Keeping them in one place makes alignment trivial — every
/// strip uses the same `.frame(height:)` on each section so their bottoms
/// line up regardless of what content the section actually shows.
enum StripLayout {
    static let width:               CGFloat = 116
    static let headerHeight:        CGFloat = 82
    static let switchRowHeight:     CGFloat = 26
    static let panRowHeight:        CGFloat = 40
    /// Fader / meter column height: fills the mixer page's spare height
    /// (see `MixerPaneView`) within these bounds; `faderHeight` is the
    /// default before the page is measured.
    static let faderHeight:         CGFloat = 220
    static let faderHeightRange:    ClosedRange<CGFloat> = 180...420
    static let peakReadoutHeight:   CGFloat = 18
    /// Bottom controls = single 22-pt row, contents centered.
    static let controlsHeight:      CGFloat = 28
    static let vSpacing:            CGFloat = 6
    /// Padding inside a strip card, above and below its sections.
    static let cardPaddingV:        CGFloat = 10
    /// How much taller the pinned DAW / output cards are than the channel
    /// cards at top and bottom, so they read as fixed outputs.  Channel
    /// strips sit this far in from the row's edges, which also keeps the
    /// scroll view from clipping their border, so every strip's sections
    /// (and 0 dB line) stay level.
    static let pinnedOutset:        CGFloat = 6
}

/// Height of every strip's fader / meter column, set once for the whole
/// mixer so all strips match.  Written as a classic EnvironmentKey instead of
/// `@Entry` so the package also builds with the Command Line Tools toolchain,
/// which ships without Xcode's SwiftUIMacros plugin.
private struct FaderHeightKey: EnvironmentKey {
    static let defaultValue: CGFloat = StripLayout.faderHeight
}

private struct CompactConsoleKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var compactConsole: Bool {
        get { self[CompactConsoleKey.self] }
        set { self[CompactConsoleKey.self] = newValue }
    }
    var faderHeight: CGFloat {
        get { self[FaderHeightKey.self] }
        set { self[FaderHeightKey.self] = newValue }
    }
}

// Blue console surfaces, warm scribble strips, and restrained signal colors.
enum Theme {
    static let background = Color(red: 0.065, green: 0.095, blue: 0.125)
    static let panel = Color(red: 0.11, green: 0.18, blue: 0.24)
    static let panelRaised = Color(red: 0.18, green: 0.27, blue: 0.35)
    static let stripTop = Color(red: 0.18, green: 0.32, blue: 0.44)
    static let stripBottom = Color(red: 0.11, green: 0.21, blue: 0.30)
    static let divider = Color(red: 0.27, green: 0.36, blue: 0.43)
    static let textPrimary = Color(red: 0.93, green: 0.95, blue: 0.96)
    static let textSecondary = Color(red: 0.65, green: 0.73, blue: 0.79)
    static let labelPaper = Color(red: 0.91, green: 0.88, blue: 0.79)
    static let labelInk = Color(red: 0.12, green: 0.18, blue: 0.23)
    static let brass = Color(red: 0.86, green: 0.72, blue: 0.42)
    static let accentAnalog = Color(red: 0.86, green: 0.72, blue: 0.42)
    static let accentPlayback = Color(red: 0.38, green: 0.76, blue: 0.87)
    static let accentOther = Color(red: 0.58, green: 0.64, blue: 0.74)
    static let muteActive = Color(red: 0.76, green: 0.30, blue: 0.29)
    static let soloActive = brass
    static let faderKnob = Color(white: 0.80)
    static let faderKnobShadow = Color.black.opacity(0.55)
    static let faderTrack = Color(red: 0.035, green: 0.06, blue: 0.085)
    static let faderTrackFill = Color(red: 0.39, green: 0.52, blue: 0.61)
    static let readoutField = Color(red: 0.055, green: 0.10, blue: 0.14)
    static let meterLow = Color(red: 0.35, green: 0.84, blue: 0.59)
    static let meterMid = Color(red: 0.94, green: 0.78, blue: 0.31)
    static let meterHigh = Color(red: 0.98, green: 0.34, blue: 0.29)
    static let success = meterLow
    static let failure = meterHigh
    static let statusFillOpacity: Double = 0.22
}

extension SignalSource {
    /// Color used for the strip's channel underline in the mixer.
    var accentColor: Color {
        switch self {
        case .daw1, .daw2, .daw3, .daw4, .daw5, .daw6,
             .daw7, .daw8, .daw9, .daw10, .daw11, .daw12,
             .daw13, .daw14, .daw15, .daw16, .daw17, .daw18, .daw19, .daw20:
            return Theme.accentPlayback
        case .analog1, .analog2, .analog3, .analog4,
             .analog5, .analog6, .analog7, .analog8,
             .spdif1, .spdif2,
             .adat1, .adat2, .adat3, .adat4, .adat5, .adat6, .adat7, .adat8:
            return Theme.accentAnalog
        case .off:
            return Theme.accentOther
        }
    }
}
