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

    contentItem: Label {
        text: control.text
        font: control.font
        color: !control.enabled ? "#8598b2" : control.highlighted ? "#102432" : "#eff5ff"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
