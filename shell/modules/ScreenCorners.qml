// =============================================================================
// Rounded screen corners (Quick Settings > DISPLAY > Corners chip,
// toggle-corners.sh -> Theme.screenCorners): four tiny click-through
// overlay surfaces per screen, each a black quarter-round, like the corners
// of a laptop or phone display. The radius is concentric with the windows:
// their rounding (24, hyprland.lua) plus the outer gap (16), so window and
// screen corners share one center. The corners round in and out on the
// smooth spring. Overlay layer: they stay above fullscreen apps too.
// =============================================================================
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "../theme"

Scope {
    id: corners

    readonly property int radius: 40

    Variants {
        model: Quickshell.screens

        delegate: Scope {
            id: screenScope
            required property ShellScreen modelData

            Variants {
                model: ["tl", "tr", "br", "bl"]

                delegate: PanelWindow {
                    id: corner
                    required property string modelData
                    readonly property bool atTop: modelData[0] === "t"
                    readonly property bool atLeft: modelData[1] === "l"

                    // Current radius: springs between 0 and the full radius
                    property real r: Theme.screenCorners ? corners.radius : 0
                    Behavior on r { Spring { kind: "smooth" } }

                    screen: screenScope.modelData
                    anchors { top: corner.atTop; bottom: !corner.atTop; left: corner.atLeft; right: !corner.atLeft }
                    implicitWidth: corners.radius
                    implicitHeight: corners.radius
                    visible: Theme.screenCorners || r > 0.5
                    color: "transparent"
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.namespace: "qs-corners"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                    // Empty input region: clicks go to whatever is underneath
                    mask: Region {}

                    // Drawn as the top-left corner, turned for the others
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        rotation: corner.atTop ? (corner.atLeft ? 0 : 90) : (corner.atLeft ? 270 : 180)

                        ShapePath {
                            fillColor: "black"
                            strokeWidth: -1
                            startX: 0; startY: 0
                            PathLine { x: corner.r; y: 0 }
                            PathArc {
                                x: 0; y: corner.r
                                radiusX: corner.r; radiusY: corner.r
                                direction: PathArc.Counterclockwise
                            }
                            PathLine { x: 0; y: 0 }
                        }
                    }
                }
            }
        }
    }
}
