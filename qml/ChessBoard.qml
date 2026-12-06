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
            index: index, square: line[endpoint], winLabel: line.winLabel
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
                    color: chosen ? "#72ccc5" : recent ? (light ? "#e8c98c" : "#9b8160")
                                                  : (light ? "#dbe5eb" : "#748ba7")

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
                        color: tile.piece === "-" ? "#8051697f" : "transparent"
                        border.width: tile.piece === "-" ? 0 : 3
                        border.color: "#38516b"
                    }

                    Row {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.margins: 3
                        spacing: 3
                        z: 1

                        Repeater {
                            model: board.markersAt(tile.coordinate, "from")
                            delegate: Rectangle {
                                required property var modelData
                                readonly property int index: modelData.index
                                objectName: "suggestion_from_" + tile.coordinate + "_" + index
                                width: index === board.activeSuggestion ? 11 : 9
                                height: width
                                radius: width / 2
                                MouseArea { anchors.fill: parent; onClicked: board.suggestionClicked(index) }
                                color: board.suggestionColors[index]
                                border.color: "#152232"
                                border.width: 1
                            }
                        }
                    }

                    Column {
                        anchors.bottom: parent.bottom
                        anchors.right: parent.right
                        anchors.margins: 2
                        spacing: 1
                        z: 1

                        Repeater {
                            model: board.markersAt(tile.coordinate, "to")
                            delegate: Rectangle {
                                required property var modelData
                                readonly property int index: modelData.index
                                objectName: "suggestion_to_" + tile.coordinate + "_" + index
                                width: destinationDot.width + (estimate.visible ? estimate.implicitWidth + 3 : 0) + 6
                                height: 16
                                radius: 5
                                MouseArea { anchors.fill: parent; onClicked: board.suggestionClicked(index) }
                                color: "#152232"
                                border.color: index === board.activeSuggestion ? board.suggestionColors[index] : color
                                border.width: 1

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 3
                                    Rectangle {
                                        id: destinationDot
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 6
                                        height: width
                                        radius: width / 2
                                        color: board.suggestionColors[index]
                                    }
                                    Text {
                                        id: estimate
                                        objectName: "suggestion_win_" + tile.coordinate + "_" + index
                                        visible: modelData.winLabel !== ""
                                        text: modelData.winLabel
                                        color: "#fff7e8"
                                        font.pixelSize: 11
                                        font.weight: Font.Bold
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
