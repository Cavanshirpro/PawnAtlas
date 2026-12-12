// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

import QtQuick
import QtQuick.Controls

Item {
    id: board
    required property string cells
    required property string selected
    required property string lastMove
    required property var targets
    property bool flipped: false
    property var suggestions: []
    property var suggestionColors: []
    signal squareClicked(int index)

    readonly property int edge: 22
    readonly property int cellSize: Math.max(0, Math.floor((Math.min(width, height) - edge * 2) / 8))
    readonly property int gridSize: cellSize * 8
    readonly property string files: flipped ? "hgfedcba" : "abcdefgh"

    function markersAt(coordinate) {
        const markers = []
        suggestions.forEach((line, index) => {
            if (line.from === coordinate)
                markers.push({index: index, from: true, label: ""})
            if (line.to === coordinate)
                markers.push({index: index, from: false, label: line.estimateLabel})
        })
        return markers
    }

    Rectangle {
        anchors.centerIn: parent
        width: board.gridSize + board.edge * 2
        height: width
        color: "#262b27"
        border.color: "#414a40"
        radius: 9

        Grid {
            id: squares
            anchors.centerIn: parent
            width: board.gridSize
            height: width
            columns: 8

            Repeater {
                model: 64
                delegate: Rectangle {
                    id: tile
                    required property int index
                    readonly property int boardIndex: board.flipped ? 63 - index : index
                    readonly property string coordinate: "abcdefgh"[boardIndex % 8] + (8 - Math.floor(boardIndex / 8))
                    readonly property string piece: board.cells.charAt(boardIndex)
                    readonly property bool light: (Math.floor(index / 8) + index % 8) % 2 === 0
                    readonly property bool chosen: coordinate === board.selected
                    readonly property bool recent: coordinate === board.lastMove.slice(0, 2)
                                                  || coordinate === board.lastMove.slice(2, 4)
                    readonly property bool target: board.targets.indexOf(coordinate) >= 0

                    objectName: "square_" + coordinate
                    width: board.cellSize
                    height: width
                    color: chosen ? "#baca44" : recent ? (light ? "#f6f669" : "#b9ca43")
                                                  : (light ? "#eeeed2" : "#769656")

                    PieceGlyph {
                        anchors.centerIn: parent
                        width: size
                        height: size
                        piece: tile.piece
                        size: tile.width * 0.88
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        visible: tile.target
                        width: tile.piece === "-" ? tile.width * 0.25 : tile.width - 6
                        height: width
                        radius: width / 2
                        color: tile.piece === "-" ? "#55000000" : "transparent"
                        border.width: tile.piece === "-" ? 0 : 3
                        border.color: "#66000000"
                    }

                    Flow {
                        id: markers
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.margins: 2
                        width: Math.max(0, tile.width - 4)
                        spacing: 3
                        z: 2
                        Repeater {
                            model: board.markersAt(tile.coordinate)
                            delegate: Rectangle {
                                required property var modelData
                                readonly property int rank: modelData.index
                                readonly property int unit: Math.max(16, Math.round(tile.width * 0.24))
                                objectName: (modelData.from ? "suggestion_from_" : "suggestion_to_") + tile.coordinate + "_" + rank
                                width: Math.min(markers.width, Math.max(unit, estimate.implicitWidth + (modelData.from ? 0 : 8)))
                                height: unit
                                radius: 4
                                color: board.suggestionColors[rank]
                                border.width: 1
                                border.color: "#59000000"
                                Text {
                                    id: estimate
                                    anchors.centerIn: parent
                                    objectName: modelData.from ? "" : "suggestion_win_" + tile.coordinate + "_" + parent.rank
                                    text: modelData.label
                                    color: "#111111"
                                    font.pixelSize: Math.max(10, Math.round(parent.unit * 0.55))
                                    font.bold: true
                                }
                            }
                        }
                    }

                    AbstractButton {
                        anchors.fill: parent
                        hoverEnabled: true
                        Accessible.name: tile.coordinate
                        Accessible.description: tile.piece === "-" ? qsTr("Empty")
                            : (tile.piece === tile.piece.toUpperCase() ? qsTr("White ") : qsTr("Black "))
                              + ({k: qsTr("king"), q: qsTr("queen"), r: qsTr("rook"), b: qsTr("bishop"), n: qsTr("knight"), p: qsTr("pawn")})[tile.piece.toLowerCase()]
                        onClicked: board.squareClicked(tile.boardIndex)
                        background: Rectangle {
                            color: parent.hovered ? "#22fff7e5" : "transparent"
                            border.color: "#f9f4e7"
                            border.width: parent.visualFocus ? 2 : 0
                        }
                    }
                }
            }
        }

        Repeater {
            model: 8
            delegate: Label {
                required property int index
                x: squares.x + index * board.cellSize
                y: squares.y + squares.height
                width: board.cellSize
                height: board.edge
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: board.files[index]
                color: "#b4bfb0"
                font.pixelSize: 11
                font.family: "monospace"
            }
        }

        Repeater {
            model: 8
            delegate: Label {
                required property int index
                x: 0
                y: squares.y + index * board.cellSize
                width: board.edge
                height: board.cellSize
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: board.flipped ? index + 1 : 8 - index
                color: "#b4bfb0"
                font.pixelSize: 11
                font.family: "monospace"
            }
        }
    }
}
