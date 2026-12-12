// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: panel
    required property var studio
    readonly property var suggestionColors: ["#2ecc71", "#3399ff", "#f1c40f"]
    readonly property bool whiteSelected: sideTabs.currentIndex === 0 ? studio.whiteToMove : sideTabs.currentIndex === 1
    readonly property bool actualTurn: whiteSelected === studio.whiteToMove
    readonly property var variations: actualTurn ? studio.variations : studio.otherVariations
    property int selectedIndex: 0
    property string observedFen: ""
    property bool showMatchSettings: false
    onWhiteSelectedChanged: selectedIndex = 0
    readonly property var selectedLine: variations[selectedIndex] || null
    readonly property color muted: "#b9c2b6"
    readonly property color accent: "#9cc77c"
    signal editRequested()

    spacing: 6
    Connections {
        target: panel.studio
        function onBoardChanged() {
            if (panel.observedFen !== panel.studio.fen) {
                panel.observedFen = panel.studio.fen
                panel.selectedIndex = 0
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Label {
            Layout.fillWidth: true
            text: qsTr("Position analysis")
            font.pixelSize: 20
            font.weight: Font.DemiBold
        }
        Button {
            objectName: "editPosition"
            icon.source: "icons/file-edit.svg"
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
            icon.source: panel.studio.analyzing ? "icons/stop.svg" : "icons/refresh.svg"
            Layout.fillWidth: true
            text: panel.studio.analyzing ? qsTr("Stop") : qsTr("Refresh analysis")
            highlighted: true
            enabled: panel.studio.analyzing || (!panel.studio.busy && !panel.studio.finished && !panel.studio.reviewing)
            onClicked: {
                if (panel.studio.analyzing) {
                    panel.studio.stopAnalysis()
                } else {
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

    TabBar {
        id: sideTabs
        Layout.fillWidth: true
        currentIndex: 0
        onCurrentIndexChanged: panel.selectedIndex = 0
        TabButton { objectName: "autoAnalysis"; text: qsTr("Auto") }
        TabButton { objectName: "whiteAnalysis"; text: qsTr("White") }
        TabButton { objectName: "blackAnalysis"; text: qsTr("Black") }
    }

    Label {
        Layout.fillWidth: true
        text: (panel.whiteSelected ? qsTr("White") : qsTr("Black")) + " · "
              + (panel.actualTurn ? qsTr("Side to move") : qsTr("If this side moved"))
        color: panel.muted
        font.pixelSize: 12
        wrapMode: Text.WordWrap
    }

    Label {
        Layout.fillWidth: true
        visible: panel.variations.length === 0
        text: !panel.actualTurn && panel.studio.otherAnalysisNote
              ? panel.studio.otherAnalysisNote
              : panel.studio.analyzing ? qsTr("Waiting for this side.")
              : panel.studio.finished ? panel.studio.status
              : qsTr("Candidate moves will appear here.")
        color: panel.muted
        wrapMode: Text.WordWrap
    }

    Repeater {
        model: panel.variations
        delegate: ItemDelegate {
            id: candidate
            required property var modelData
            required property int index
            readonly property color lineColor: panel.suggestionColors[index]
            objectName: (panel.whiteSelected ? "whiteCandidate_" : "blackCandidate_") + index
            Layout.fillWidth: true
            highlighted: index === panel.selectedIndex
            text: modelData.move
            Accessible.name: text + " · " + qsTr("Score estimate") + " " + modelData.estimateLabel
            onClicked: panel.selectedIndex = index
            contentItem: RowLayout {
                spacing: 10
                Rectangle {
                    Layout.preferredWidth: 10
                    Layout.preferredHeight: 10
                    radius: 2
                    color: candidate.lineColor
                }
                Label {
                    Layout.fillWidth: true
                    text: candidate.text
                    font.bold: true
                    elide: Text.ElideRight
                }
                Label {
                    text: candidate.modelData.score
                    color: panel.muted
                }
                Label {
                    text: candidate.modelData.estimateLabel
                    color: candidate.lineColor
                    font.bold: true
                }
            }
        }
    }

    Button {
        objectName: "watchVariation"
        Layout.fillWidth: true
        icon.source: "icons/play.svg"
        text: qsTr("Watch variation")
        visible: panel.selectedLine !== null
        enabled: !panel.studio.busy && !panel.studio.reviewing
        onClicked: panel.studio.watchVariation(panel.whiteSelected, panel.selectedIndex)
    }

    Rectangle {
        Layout.fillWidth: true
        visible: panel.selectedLine !== null
        implicitHeight: details.implicitHeight + 24
        color: "#262b27"
        border.color: "#414a40"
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
                color: panel.accent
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
        visible: panel.variations.length > 0
        text: qsTr("Colored percentages are score estimates, not win probabilities. WDL is shown separately when available.")
        color: panel.muted
        font.pixelSize: 12
        wrapMode: Text.WordWrap
    }
}
