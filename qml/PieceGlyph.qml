// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

import QtQuick

// Original Staunton-inspired vector silhouettes; no external piece artwork.
Item {
    id: glyph
    required property string piece
    property real size: 40
    readonly property bool white: piece !== "" && piece !== "-" && piece === piece.toUpperCase()
    readonly property string kind: piece.toLowerCase()
    implicitWidth: size
    implicitHeight: size

    Canvas {
        id: art
        anchors.centerIn: parent
        width: Math.min(parent.width, glyph.size)
        height: Math.min(parent.height, glyph.size)
        visible: "kqrbnp".indexOf(glyph.kind) >= 0 && glyph.kind !== ""
        antialiasing: true
        onVisibleChanged: if (visible) requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Connections {
            target: glyph
            function onPieceChanged() { art.requestPaint() }
        }
        onPaint: {
            const c = getContext("2d")
            c.resetTransform()
            c.clearRect(0, 0, width, height)
            const s = Math.min(width, height) / 64
            c.translate((width - 64*s)/2, (height - 64*s)/2)
            c.scale(s, s)
            c.lineJoin = "round"
            c.lineCap = "round"
            c.lineWidth = 2.1
            c.fillStyle = glyph.white ? "#fffdf3" : "#3a3934"
            c.strokeStyle = glyph.white ? "#413f36" : "#171713"
            function fill() { c.closePath(); c.fill(); c.stroke() }
            function circle(x,y,r) {
                c.beginPath(); c.arc(x,y,r,0,Math.PI*2); fill()
            }
            function poly(points) {
                c.beginPath(); c.moveTo(points[0],points[1])
                for (let i=2;i<points.length;i+=2) c.lineTo(points[i],points[i+1])
                fill()
            }
            function base() {
                poly([13,50,51,50,54,57,10,57])
                poly([19,45,45,45,49,50,15,50])
            }
            function body(top, waist, bottom) {
                c.beginPath(); c.moveTo(32-top,24)
                c.bezierCurveTo(32-waist,30,32-waist,36,32-bottom,45)
                c.lineTo(32+bottom,45)
                c.bezierCurveTo(32+waist,36,32+waist,30,32+top,24)
                fill()
            }
            switch (glyph.kind) {
            case "p":
                body(9,6,14); circle(32,17,9); base()
                break
            case "r":
                body(15,10,17)
                poly([15,10,23,10,23,17,28,17,28,10,36,10,36,17,41,17,41,10,49,10,49,22,44,27,20,27,15,22])
                base()
                break
            case "n":
                c.beginPath(); c.moveTo(16,46); c.bezierCurveTo(17,31,33,29,37,20)
                c.lineTo(25,25); c.lineTo(13,30); c.lineTo(9,22); c.lineTo(25,10)
                c.lineTo(27,4); c.lineTo(35,10)
                c.bezierCurveTo(51,11,53,29,49,46); fill()
                c.beginPath(); c.arc(27,17,2.1,0,Math.PI*2)
                c.fillStyle = glyph.white ? "#413f36" : "#f2eee3"; c.fill()
                c.fillStyle = glyph.white ? "#fffdf3" : "#3a3934"; base()
                break
            case "b":
                body(11,7,16)
                c.beginPath(); c.moveTo(32,5); c.bezierCurveTo(43,13,46,21,38,26)
                c.bezierCurveTo(30,32,19,25,20,19); c.bezierCurveTo(21,13,28,9,32,5); fill()
                c.beginPath(); c.moveTo(35,13); c.lineTo(29,21); c.stroke(); base()
                break
            case "q":
                body(15,9,18)
                poly([13,13,21,24,25,10,32,24,39,10,43,24,51,13,45,29,19,29])
                circle(13,11,3); circle(25,8,3); circle(39,8,3); circle(51,11,3)
                base()
                break
            case "k":
                body(15,9,18)
                c.beginPath(); c.moveTo(32,25); c.bezierCurveTo(12,14,17,7,26,12)
                c.lineTo(32,17); c.lineTo(38,12); c.bezierCurveTo(47,7,52,14,32,25); fill()
                poly([29,3,35,3,35,8,40,8,40,13,35,13,35,20,29,20,29,13,24,13,24,8,29,8])
                base()
                break
            }
        }
    }
}
