// =============================================================================
// The way to the playlists, in place of them: once a client ID (Spotify gives
// one to everybody with Premium), then the sign-in in the browser. The island
// closes when the browser comes up; the sign-in goes on without it.
// =============================================================================
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../../theme"
import "../../services"
import ".."

ColumnLayout {
    id: setup

    readonly property bool first: Spotify.link === "setup"
    readonly property bool valid: /^[0-9a-f]{32}$/i.test(field.text.trim())
    property bool copied: false
    function takeFocus() { if (first) field.forceActiveFocus(); }
    function connect() {
        if (first && !valid) return;
        Spotify.login(first ? field.text.trim() : "");
    }

    spacing: 16

    component Action: Plate {
        id: action
        property string label: ""
        property bool filled: false
        property bool able: true
        signal clicked()
        implicitWidth: word.implicitWidth + 32
        implicitHeight: 42
        radius: Theme.pill
        opacity: able ? 1 : 0.45
        color: filled ? Theme.accent : Qt.rgba(Theme.textDim.r, Theme.textDim.g, Theme.textDim.b, 0.14)
        scale: press.pressed ? 0.95 : 1
        Behavior on scale { Spring { kind: "press" } }
        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        HoverGlow { onAccent: action.filled; active: action.able }
        Text {
            id: word
            anchors.centerIn: parent
            text: action.label
            color: action.filled ? Theme.accentFg : Theme.text
            font { family: Theme.font; pixelSize: Theme.fontCaption - 1; bold: true }
        }
        MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; enabled: action.able; onClicked: action.clicked() }
    }
    component Line: Text {
        Layout.fillWidth: true
        color: Theme.textDim
        wrapMode: Text.WordWrap
        font { family: Theme.font; pixelSize: Theme.fontCaption - 1 }
    }

    Text {
        text: Spotify.connecting ? "Waiting for the browser…" : "Connect Spotify"
        color: Theme.text
        font { family: Theme.headFont; pixelSize: Theme.fontTitle; bold: true }
    }
    Line {
        visible: !setup.first
        text: Spotify.connecting ? "Allow the access there; the playlists show up here afterwards."
            : "Sign in once in the browser to see your playlists and to search."
    }

    // ---- Once: the client ID ----
    RowLayout {
        visible: setup.first
        spacing: 14
        Line { text: "1  Create an app at Spotify, with “Web API” ticked (needs Premium)." }
        Action { label: "Open"; onClicked: Quickshell.execDetached(["xdg-open", "https://developer.spotify.com/dashboard/create"]) }
    }
    RowLayout {
        visible: setup.first
        spacing: 14
        Line { text: "2  Enter this as its redirect URI:\n    " + Spotify.redirect }
        Action {
            label: setup.copied ? "Copied" : "Copy"
            onClicked: { Quickshell.execDetached(["wl-copy", Spotify.redirect]); setup.copied = true; }
        }
    }
    RowLayout {
        visible: setup.first
        spacing: 14
        Plate {
            kind: "sunk"
            Layout.fillWidth: true
            implicitHeight: 46
            radius: Theme.pill
            color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, field.activeFocus ? 0.12 : 0.07)
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            HoverGlow { active: !field.activeFocus }
            TextField {
                id: field
                anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
                background: null
                verticalAlignment: TextInput.AlignVCenter
                placeholderText: "3  Paste the app's client ID"
                placeholderTextColor: Theme.textDim
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.fontCaption }
                onAccepted: setup.connect()
            }
        }
        Action { label: "Connect"; filled: true; able: setup.valid; onClicked: setup.connect() }
    }
    Action {
        visible: !setup.first
        label: Spotify.connecting ? "Open the browser again" : "Sign in"
        filled: !Spotify.connecting
        onClicked: setup.connect()
    }
}
