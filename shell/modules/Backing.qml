// The ground of an island or a sheet as the look draws it (Look.qml, `panel`).
// Nothing without a look: then the box keeps its own color.
import QtQuick
import "../services"
Loader {
    id: back
    property string sign
    property bool open: true
    property bool sheet: false
    property size full              // of the open box; the box itself grows up to it
    property real radius
    anchors.fill: parent
    sourceComponent: Looks.current?.panel ?? null
    onLoaded: {
        for (const p of ["sign", "open", "sheet", "full", "radius"]) if (item[p] !== undefined) item[p] = Qt.binding(() => back[p]);
    }
}
