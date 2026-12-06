import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: panel
    required property var studio
    spacing: 10

    Label {
        text: "Senaryo"
        font.family: "DejaVu Serif"
        font.pixelSize: 26
    }
    Label {
        Layout.fillWidth: true
        text: panel.studio.matchScenario
            ? "Beyaz " + panel.studio.scenarioWhiteElo + " Elo  ·  Siyah " + panel.studio.scenarioBlackElo + " Elo"
            : "Motorun devam yolu"
        color: "#bac3b5"
        wrapMode: Text.WordWrap
    }

    Label {
        Layout.fillWidth: true
        visible: text !== ""
        text: panel.studio.scenarioResult
        font.weight: Font.DemiBold
        color: "#e9b665"
        wrapMode: Text.WordWrap
    }

    RowLayout {
        Layout.fillWidth: true
        AtlasButton {
            objectName: "toggleScenario"
            Layout.fillWidth: true
            highlighted: true
            text: panel.studio.scenarioPlaying ? "Duraklat"
                : panel.studio.matchScenario && panel.studio.scenarioResult === "" ? "Maça devam et"
                : panel.studio.moveIndex === panel.studio.history.length ? "Yeniden oynat" : "Oynat"
            onClicked: {
                if (panel.studio.scenarioPlaying)
                    panel.studio.pauseScenario()
                else
                    panel.studio.resumeScenario()
            }
        }
        Button {
            text: "Başa dön"
            enabled: panel.studio.moveIndex > 0
            onClicked: panel.studio.seekMove(0)
        }
    }

    Slider {
        Layout.fillWidth: true
        Accessible.name: "Senaryodaki hamle"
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
        text: panel.studio.moveIndex + " / " + panel.studio.history.length + " yarım hamle"
        color: "#bac3b5"
    }

    Button {
        objectName: "closeScenario"
        text: "Analize dön"
        onClicked: panel.studio.closeScenario()
    }
}
