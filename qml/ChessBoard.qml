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
    property int activeSuggestion: -1
    signal squareClicked(int index)
    signal suggestionClicked(int index)

    readonly property int edge: 22
    readonly property int cellSize: Math.floor((Math.min(width, height) - edge * 2) / 8)
    readonly property int gridSize: cellSize * 8
    readonly property string files: flipped ? "hgfedcba" : "abcdefgh"

    function markersAt(coordinate, endpoint) {
        return suggestions.map((line, index) => ({
            index: index, square: line[endpoint], label: line.estimateLabel, white: line.white !== false
        })).filter(marker => marker.square === coordinate)
    }

    Rectangle {
        anchors.centerIn: parent
        width: board.gridSize + board.edge * 2
        height: width
        color: "#182436"
        border.color: "#30435a"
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
                        anchors.fill: parent
                        piece: tile.piece
                        size: tile.width * 0.77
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

                    // Reference-style corner boxes. White's candidates use the top edge,
                    // Black's the bottom edge; each rank retains the same color on both ends.
                    Repeater {
                        model: [true, false]
                        delegate: Flow {
                            id: markers
                            required property bool modelData
                            readonly property bool whiteSide: modelData
                            width: tile.width - 4
                            x: 2
                            y: whiteSide ? 2 : Math.max(2, tile.height - height - 2)
                            height: childrenRect.height
                            spacing: 2
                            z: 2
                            Repeater {
                                model: board.markersAt(tile.coordinate, "from").map(m => Object.assign({}, m, {from: true}))
                                    .concat(board.markersAt(tile.coordinate, "to").map(m => Object.assign({}, m, {from: false})))
                                    .filter(m => m.white === markers.whiteSide)
                                delegate: Rectangle {
                                    id: marker
                                    required property var modelData
                                    readonly property int index: modelData.index
                                    readonly property bool from: modelData.from
                                    readonly property int unit: Math.max(12, Math.round(tile.width * 0.24))
                                    objectName: (from ? "suggestion_from_" : "suggestion_to_") + tile.coordinate + "_" + index
                                    width: from ? unit : Math.min(markers.width, Math.max(unit, estimate.implicitWidth + 6))
                                    height: unit
                                    radius: 3
                                    color: board.suggestionColors[index] || "#999999"
                                    border.width: index === board.activeSuggestion ? 2 : 1
                                    border.color: markers.whiteSide ? "#fffef0" : "#252525"
                                    Text {
                                        id: estimate
                                        anchors.centerIn: parent
                                        objectName: "suggestion_win_" + tile.coordinate + "_" + marker.index
                                        visible: !marker.from
                                        text: marker.from ? "" : marker.modelData.label
                                        color: "#111111"
                                        font.pixelSize: Math.max(9, Math.round(marker.unit * 0.55))
                                        font.bold: true
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: board.suggestionClicked(marker.index)
                                    }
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
