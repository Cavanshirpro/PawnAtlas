// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: panel
    required property var studio
    spacing: 10

    Label {
        text: qsTr("Scenario")
        font.family: "DejaVu Serif"
        font.pixelSize: 26
    }
    Label {
        Layout.fillWidth: true
        text: panel.studio.matchScenario
            ? qsTr("White %1 Elo · Black %2 Elo").arg(panel.studio.scenarioWhiteElo).arg(panel.studio.scenarioBlackElo)
            : qsTr("Engine variation")
        color: "#b7c6db"
        wrapMode: Text.WordWrap
    }

    Label {
        Layout.fillWidth: true
        visible: text !== ""
        text: panel.studio.scenarioResult
        font.weight: Font.DemiBold
        color: "#8cded8"
        wrapMode: Text.WordWrap
    }

    RowLayout {
        Layout.fillWidth: true
        AtlasButton {
            objectName: "toggleScenario"
            Layout.fillWidth: true
            highlighted: true
            text: panel.studio.scenarioPlaying ? qsTr("Pause")
                : panel.studio.matchScenario && panel.studio.scenarioResult === "" ? qsTr("Resume match")
                : panel.studio.moveIndex === panel.studio.history.length ? qsTr("Replay") : qsTr("Play")
            onClicked: {
                if (panel.studio.scenarioPlaying)
                    panel.studio.pauseScenario()
                else
                    panel.studio.resumeScenario()
            }
        }
        Button {
            text: qsTr("Go to start")
            enabled: panel.studio.moveIndex > 0
            onClicked: panel.studio.seekMove(0)
        }
    }

    Slider {
        Layout.fillWidth: true
        Accessible.name: qsTr("Scenario move")
        from: 0
        to: panel.studio.history.length
        value: panel.studio.moveIndex
        stepSize: 1
        snapMode: Slider.SnapAlways
        onMoved: panel.studio.seekMove(Math.round(value))
    }

    Label {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: panel.studio.moveIndex + " / " + panel.studio.history.length + qsTr(" plies")
        color: "#b7c6db"
    }

    Button {
        objectName: "closeScenario"
        text: qsTr("Back to analysis")
        onClicked: panel.studio.closeScenario()
    }
}
