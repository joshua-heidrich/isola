// What a look shows in place of an island or a sheet (Look.qml, `scenes`): a file that gets the
// `panel` it stands for, with its data and its close(). Nothing when the look has none for it.
import QtQuick
import "../services"

Loader {
    required property string name
    required property var panel
    readonly property string url: Looks.scene(name)
    function put() { setSource(url, url === "" ? {} : { panel: panel }); }
    onUrlChanged: put()
    Component.onCompleted: put()
}
