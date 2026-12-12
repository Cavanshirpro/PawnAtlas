// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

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
        color: !control.enabled ? "#1b2637"
             : control.highlighted ? (control.down ? "#65c9c3" : "#8cded8")
             : control.down ? "#30435a" : control.hovered ? "#253952" : "#192638"
        border.width: 1
        border.color: control.visualFocus ? "#f9f4e7" : control.highlighted ? color : "#405672"
    }

    contentItem: Item {
        implicitWidth: label.implicitWidth + (control.icon.source.toString() !== "" ? 28 : 0)
        implicitHeight: Math.max(label.implicitHeight, control.icon.source.toString() !== "" ? 22 : 0)
        Row {
            id: contents
            anchors.centerIn: parent
            spacing: 6
            Rectangle {
                visible: control.icon.source.toString() !== ""
                width: 22
                height: 22
                radius: 4
                color: "#e9f0e5"
                Image {
                    anchors.fill: parent
                    anchors.margins: 2
                    source: control.icon.source
                    fillMode: Image.PreserveAspectFit
                    sourceSize.width: 18
                    sourceSize.height: 18
                }
            }
            Label {
                id: label
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0, Math.min(implicitWidth, control.availableWidth - (control.icon.source.toString() !== "" ? 28 : 0)))
                text: control.text
                font: control.font
                color: !control.enabled ? "#8598b2" : control.highlighted ? "#102432" : "#eff5ff"
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
        }
    }
}
