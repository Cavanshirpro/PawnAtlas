// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

import QtQuick

Item {
    id: glyph
    required property string piece
    property real size: 40
    readonly property string kind: piece.toUpperCase()
    readonly property bool white: piece === kind
    implicitWidth: size
    implicitHeight: size

    Image {
        anchors.centerIn: parent
        width: Math.max(0, Math.min(glyph.width, glyph.height, glyph.size))
        height: width
        source: /^[KQRBNP]$/.test(glyph.kind)
                ? "pieces/" + (glyph.white ? "w" : "b") + glyph.kind + ".svg" : ""
        fillMode: Image.PreserveAspectFit
        sourceSize.width: Math.max(1, Math.round(width))
        sourceSize.height: sourceSize.width
        smooth: true
        mipmap: true
    }
}
