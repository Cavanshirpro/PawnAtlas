// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

import QtQuick

Image {
    required property string piece
    property real size: 40
    readonly property string kind: piece.toUpperCase()
    readonly property bool white: piece === kind
    source: /^[KQRBNP]$/.test(kind) ? "pieces/" + (white ? "w" : "b") + kind + ".svg" : ""
    fillMode: Image.PreserveAspectFit
    sourceSize.width: Math.max(1, Math.round(size))
    sourceSize.height: sourceSize.width
    implicitWidth: size
    implicitHeight: size
    smooth: true
    mipmap: true
}
