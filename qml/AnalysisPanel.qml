// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: panel
    required property var studio
    readonly property var whiteColors: ["#2ecc71", "#3399ff", "#f1c40f"]
    readonly property var blackColors: whiteColors
    readonly property var whiteVariations: studio.whiteToMove ? studio.variations : studio.otherVariations
    readonly property var blackVariations: studio.whiteToMove ? studio.otherVariations : studio.variations
    readonly property var boardSuggestions: Array.from(whiteVariations).map((line, index) => Object.assign({}, line, {white: true, rank: index}))
        .concat(Array.from(blackVariations).map((line, index) => Object.assign({}, line, {white: false, rank: index})))
    readonly property var suggestionColors: whiteColors.slice(0, whiteVariations.length)
        .concat(blackColors.slice(0, blackVariations.length))
    readonly property int boardSelectedIndex: whiteSelected ? selectedIndex : whiteVariations.length + selectedIndex

    function selectBoardSuggestion(index) {
        if (index < 0 || index >= boardSuggestions.length)
            return
        whiteSelected = index < whiteVariations.length
        selectedIndex = whiteSelected ? index : index - whiteVariations.length
    }
    property bool whiteSelected: true
    property int selectedIndex: 0
    property string observedFen: ""
    property bool showMatchSettings: false
    property int boardFilter: 0
    readonly property var visibleSuggestions: boardSuggestions.filter(line => boardFilter === 0 || line.white === (boardFilter === 1))
    readonly property var visibleColors: visibleSuggestions.map(line => whiteColors[line.rank])
    readonly property int visibleSelectedIndex: boardFilter === 0 ? boardSelectedIndex : (whiteSelected === (boardFilter === 1) ? selectedIndex : -1)
    function selectVisibleSuggestion(index) {
        selectBoardSuggestion(boardFilter === 2 ? whiteVariations.length + index : index)
    }
    readonly property bool actualTurn: whiteSelected === studio.whiteToMove
    readonly property var variations: actualTurn ? studio.variations : studio.otherVariations
    readonly property var selectedLine: variations[selectedIndex] || null
    readonly property color muted: "#b7c6db"
    readonly property color gold: "#8cded8"
    signal editRequested()

    spacing: 8
    onVisibleChanged: {
        if (visible && studio && studio.variations.length === 0) {
            whiteSelected = studio.whiteToMove
            selectedIndex = 0
        }
    }

    Connections {
        target: panel.studio
        function onBoardChanged() {
            if (panel.observedFen !== panel.studio.fen) {
                panel.observedFen = panel.studio.fen
                panel.whiteSelected = panel.studio.whiteToMove
                panel.selectedIndex = 0
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Label {
            Layout.fillWidth: true
            text: qsTr("Position analysis")
            font.family: "DejaVu Serif"
            font.pixelSize: 25
        }
        Button {
            objectName: "editPosition"
            text: qsTr("Set up board")
            enabled: !panel.studio.reviewing
            onClicked: panel.editRequested()
        }
    }

    Switch {
        objectName: "liveAnalysis"
        Layout.fillWidth: true
        text: qsTr("Live analysis")
        checked: panel.studio.liveAnalysis
        onToggled: panel.studio.liveAnalysis = checked
    }

    RowLayout {
        Layout.fillWidth: true
        ComboBox {
            id: searchTime
            Accessible.name: qsTr("Analysis time per side")
            model: [qsTr("1 second"), qsTr("3 seconds"), qsTr("8 seconds")]
            ToolTip.visible: hovered
            ToolTip.text: qsTr("Search time per side")
            currentIndex: [1000, 3000, 8000].indexOf(panel.studio.liveAnalysisTime)
            enabled: !panel.studio.analyzing || panel.studio.liveAnalysis
            onActivated: index => panel.studio.liveAnalysisTime = [1000, 3000, 8000][index]
        }
        AtlasButton {
            objectName: "analyze"
            icon.source: panel.studio.analyzing ? "" : "icons/refresh.svg"
            Layout.fillWidth: true
            text: panel.studio.analyzing ? qsTr("Stop") : qsTr("Analyze both sides")
            highlighted: true
            enabled: panel.studio.analyzing || (!panel.studio.busy && !panel.studio.finished && !panel.studio.reviewing)
            onClicked: {
                if (panel.studio.analyzing) {
                    panel.studio.stopAnalysis()
                } else {
                    panel.whiteSelected = panel.studio.whiteToMove
                    panel.selectedIndex = 0
                    panel.studio.analyze([1000, 3000, 8000][searchTime.currentIndex])
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Label { Layout.fillWidth: true; text: qsTr("Engine match"); color: panel.muted }
        Button {
            objectName: "matchSettings"
            icon.source: "icons/settings.svg"
            icon.color: "#eff5ff"
            text: panel.showMatchSettings ? qsTr("Hide Elo settings") : qsTr("Set Elo")
            onClicked: panel.showMatchSettings = !panel.showMatchSettings
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        visible: panel.showMatchSettings
        spacing: 4

        Label {
            Layout.fillWidth: true
            visible: panel.studio.eloMin === 0
            text: qsTr("Select a UCI engine that supports Elo limits.")
            wrapMode: Text.WordWrap
            color: panel.muted
        }

        GridLayout {
            Layout.fillWidth: true
            visible: panel.studio.eloMin > 0
            columns: 2
            rowSpacing: 3
            Label { text: qsTr("White Elo"); Layout.fillWidth: true }
            SpinBox {
                id: whiteElo
                objectName: "whiteScenarioElo"
                Accessible.name: qsTr("White Elo")
                from: panel.studio.eloMin
                to: panel.studio.eloMax
                value: panel.studio.scenarioWhiteElo
                editable: true
            }
            Label { text: qsTr("Black Elo"); Layout.fillWidth: true }
            SpinBox {
                id: blackElo
                objectName: "blackScenarioElo"
                Accessible.name: qsTr("Black Elo")
                from: panel.studio.eloMin
                to: panel.studio.eloMax
                value: panel.studio.scenarioBlackElo
                editable: true
            }
        }

        CheckBox {
            id: useCandidate
            visible: panel.selectedLine !== null && panel.studio.eloMin > 0
            checked: true
            text: qsTr("Start with the selected move")
        }

        AtlasButton {
            objectName: "startMatch"
            Layout.fillWidth: true
            text: qsTr("Start match")
            highlighted: true
            enabled: !panel.studio.busy && !panel.studio.finished && !panel.studio.reviewing
                     && panel.studio.eloMin > 0
            onClicked: {
                panel.studio.startMatch(panel.whiteSelected,
                                        useCandidate.visible && useCandidate.checked ? panel.selectedIndex : -1,
                                        whiteElo.value, blackElo.value)
                if (panel.studio.scenarioOpen)
                    panel.showMatchSettings = false
            }
        }
    }

    ComboBox {
        Layout.fillWidth: true
        objectName: "boardSuggestionFilter"
        Accessible.name: qsTr("Board suggestions")
        model: [qsTr("Both sides"), qsTr("White"), qsTr("Black")]
        currentIndex: panel.boardFilter
        onActivated: index => panel.boardFilter = index
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: [true, false]
            delegate: ColumnLayout {
                id: side
                required property var modelData
                readonly property bool isWhite: modelData
                readonly property var lines: isWhite ? panel.whiteVariations : panel.blackVariations
                readonly property var colors: isWhite ? panel.whiteColors : panel.blackColors
                readonly property bool actual: isWhite === panel.studio.whiteToMove
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.alignment: Qt.AlignTop
                spacing: 5

                AtlasButton {
                    objectName: side.isWhite ? "whiteAnalysis" : "blackAnalysis"
                    Layout.fillWidth: true
                    text: side.isWhite ? qsTr("White") : qsTr("Black")
                    highlighted: panel.whiteSelected === side.isWhite
                    Accessible.description: highlighted ? qsTr("Selected side") : ""
                    onClicked: {
                        panel.whiteSelected = side.isWhite
                        panel.selectedIndex = 0
                    }
                }
                Label {
                    Layout.fillWidth: true
                    text: side.actual ? qsTr("Side to move") : qsTr("If this side moved")
                    color: panel.muted
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                }
                Label {
                    Layout.fillWidth: true
                    visible: side.lines.length === 0
                    text: !side.actual && panel.studio.otherAnalysisNote
                        ? panel.studio.otherAnalysisNote
                        : panel.studio.analyzing ? qsTr("Waiting for this side.")
                        : panel.studio.finished ? panel.studio.status
                        : qsTr("Candidate moves will appear here.")
                    color: panel.muted
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
                Repeater {
                    model: side.lines
                    delegate: AbstractButton {
                        id: candidate
                        required property var modelData
                        required property int index
                        readonly property bool active: panel.whiteSelected === side.isWhite && index === panel.selectedIndex
                        readonly property color lineColor: side.colors[index]
                        objectName: (side.isWhite ? "whiteCandidate_" : "blackCandidate_") + index
                        Layout.fillWidth: true
                        implicitHeight: 40
                        leftPadding: 7
                        rightPadding: 7
                        hoverEnabled: true
                        Accessible.name: modelData.move + " · " + qsTr("Score estimate") + " " + modelData.estimateLabel
                        onClicked: {
                            panel.whiteSelected = side.isWhite
                            panel.selectedIndex = index
                        }
                        background: Rectangle {
                            radius: 7
                            color: candidate.active || candidate.hovered ? "#24364a" : "#1b2a3d"
                            border.color: candidate.active || candidate.visualFocus ? candidate.lineColor : "#33445b"
                        }
                        contentItem: RowLayout {
                            spacing: 4
                            Rectangle {
                                width: 8
                                height: width
                                radius: width / 2
                                color: candidate.lineColor
                            }
                            Label {
                                Layout.fillWidth: true
                                text: candidate.modelData.move
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Label {
                                text: candidate.modelData.estimateLabel
                                color: candidate.lineColor
                                font.weight: Font.DemiBold
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Label {
            Layout.fillWidth: true
            text: qsTr("Board suggestions")
            color: panel.muted
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }
        AtlasButton {
            objectName: "watchVariation"
            icon.source: "icons/play.svg"
            text: qsTr("Watch variation")
            visible: panel.selectedLine !== null
            enabled: !panel.studio.busy && !panel.studio.reviewing
            onClicked: panel.studio.watchVariation(panel.whiteSelected, panel.selectedIndex)
        }
    }

    Rectangle {
        Layout.fillWidth: true
        visible: panel.selectedLine !== null
        implicitHeight: details.implicitHeight + 24
        color: "#192638"
        border.color: "#33445b"
        radius: 8

        ColumnLayout {
            id: details
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6

            Label {
                Layout.fillWidth: true
                text: panel.selectedLine && panel.selectedLine.reply
                    ? qsTr("Likely reply  ") + panel.selectedLine.reply : qsTr("Variation")
                font.weight: Font.DemiBold
            }
            Label {
                Layout.fillWidth: true
                text: panel.selectedLine ? panel.selectedLine.line : ""
                font.family: "monospace"
                color: panel.gold
                wrapMode: Text.WordWrap
            }
            Label {
                Layout.fillWidth: true
                text: panel.selectedLine ? qsTr("Evaluation for White ") + panel.selectedLine.score
                                          + qsTr("  ·  Depth ") + panel.selectedLine.depth : ""
                color: panel.muted
                font.pixelSize: 12
            }
            Label {
                Layout.fillWidth: true
                visible: panel.selectedLine !== null && panel.selectedLine.winLabel !== ""
                text: panel.selectedLine ? qsTr("Engine WDL win chance") + ": " + panel.selectedLine.winLabel : ""
                color: panel.muted
                font.pixelSize: 12
            }
            Label {
                text: panel.whiteSelected ? qsTr("White’s plan") : qsTr("Black’s plan")
                font.weight: Font.DemiBold
            }
            Label {
                Layout.fillWidth: true
                text: panel.selectedLine ? panel.selectedLine.plan : ""
                wrapMode: Text.WordWrap
            }
            Label {
                visible: replyPlan.text !== ""
                text: panel.whiteSelected ? qsTr("Black’s plan") : qsTr("White’s plan")
                font.weight: Font.DemiBold
            }
            Label {
                id: replyPlan
                Layout.fillWidth: true
                visible: text !== ""
                text: panel.selectedLine ? panel.selectedLine.replyPlan : ""
                wrapMode: Text.WordWrap
            }
            Button {
                flat: true
                visible: panel.actualTurn
                enabled: panel.selectedLine !== null && !panel.studio.reviewing
                text: qsTr("Play this move")
                onClicked: panel.studio.playCandidate(panel.selectedLine.uci)
            }
        }
    }

    Label {
        Layout.fillWidth: true
        visible: panel.boardSuggestions.length > 0
        text: qsTr("Colored percentages are score estimates, not win probabilities. WDL is shown separately when available.")
        color: panel.muted
        font.pixelSize: 12
        wrapMode: Text.WordWrap
    }
}
