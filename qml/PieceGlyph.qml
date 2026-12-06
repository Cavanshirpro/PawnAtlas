// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

import QtQuick

Text {
    required property string piece
    property real size: 40
    readonly property bool white: piece !== "" && piece !== "-" && piece === piece.toUpperCase()
    readonly property int glyphIndex: "kqrbnp".indexOf(piece.toLowerCase())

    text: glyphIndex < 0 ? "" : "♚♛♜♝♞♟".charAt(glyphIndex)
    color: white ? "#f9f4e7" : "#1a2637"
    style: white ? Text.Outline : Text.Normal
    styleColor: "#384454"
    font.family: "DejaVu Sans"
    font.pixelSize: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
