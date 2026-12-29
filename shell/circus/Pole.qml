// What the booths of a group are strung on.
import QtQuick
import "Mat.js" as M
Item {
    id: p
    Rectangle { x: -11; y: 23.4; width: parent.width + 22; height: 5.4; radius: 2.7; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.brass.hi } GradientStop { position: 0.5; color: M.brass.mid } GradientStop { position: 1; color: M.brass.lo } } }
    Repeater { model: 2; Rectangle { required property int index; x: (index ? p.width + 11 : -11) - 4.6; y: 21.4; width: 9.2; height: 9.2; radius: 4.6; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.velvet.hi } GradientStop { position: 1; color: M.velvet.lo } } border { width: 1; color: M.brass.lit } } }
}
