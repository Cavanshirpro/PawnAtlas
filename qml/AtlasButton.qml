import QtQuick
import QtQuick.Controls

Button {
    id: control
    topInset: 5
    bottomInset: 5
    font.weight: Font.DemiBold

    background: Rectangle {
        implicitHeight: 38
        radius: 8
        color: !control.enabled ? "#242d26"
             : control.highlighted ? (control.down ? "#d7a44f" : "#e9b665")
             : control.down ? "#37463b" : control.hovered ? "#303e34" : "#222c25"
        border.width: 1
        border.color: control.visualFocus ? "#fff0d8" : control.highlighted ? color : "#46564a"
    }

    contentItem: Label {
        text: control.text
        font: control.font
        color: !control.enabled ? "#969f92" : control.highlighted ? "#24241d" : "#f4e8d1"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
