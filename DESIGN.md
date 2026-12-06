# Console design

Follow [Dieter Rams' principles](https://www.vitsoe.com/us/about/good-design).
The interface is an instrument panel. Its layout should explain its use.

- Keep controls, values, and status on the working surface. Put explanations
  in tooltips and diagnostics. Remove tutorial copy, slogans, and redundant labels.
- Group controls by signal flow: source, pan, level, mute/solo, output.
- Use color for meaning: blue surfaces, warm name fields, gold selection,
  green signal/sync, red mute/clip. Avoid decorative badges and oversized branding.
- Show unknown values as unknown. A missing route is `—`, not `Off`.
- Keep names, navigation, search, and scrolling usable while hardware writes
  are locked. Use one lock icon; keep its accessible label and tooltip.
- Constrain every scrolling region to the window. Keep output controls in a
  separate rack. Preserve legible control sizes instead of squeezing strips.
- Preserve the current hardware state. Names and window layout are local.
- Use native SwiftUI/AppKit controls and existing system frameworks. Add no
  visual assets or dependencies without a functional reason.

The blue palette draws from the [Focusrite Studio Console](https://us.focusrite.com/isa/our-heritage-sound).
Channel organization and banking take cues from [Avid Control](https://www.avid.com/products/avid-control).

## Validation

The UI was exercised at a narrow window width and at the 780 × 540 minimum:
horizontal/vertical scrolling, banking to channels 17–18, search, name editing,
Return/Escape, persistence across restart, mix selection, and output-rack
selection. The test name was restored afterward.

The release app builds and its local signature verifies. All 15 existing
safety/profile tests pass. Hardware writes remained locked during UI tests.
After a USB control-endpoint timeout during relaunch testing, reconnecting USB
restored control communication. The readable hardware snapshot matched the
snapshot taken before the interface redesign. The audio-control limitations
in [AUDIT.md](AUDIT.md) still apply.
