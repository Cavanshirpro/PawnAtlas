import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: panel
    required property var studio
    readonly property var suggestionColors: whiteSelected
        ? ["#89e39b", "#77d9f1", "#ffae80"]
        : ["#d4b5ff", "#f6df87", "#ff9ec8"]
    property bool whiteSelected: true
    property int selectedIndex: 0
    property bool showMatchSettings: false
    readonly property bool actualTurn: whiteSelected === studio.whiteToMove
    readonly property var variations: actualTurn ? studio.variations : studio.otherVariations
    readonly property var selectedLine: variations[selectedIndex] || null
    readonly property color muted: "#bac3b5"
    readonly property color gold: "#e9b665"
    signal editRequested()

    spacing: 8
    onVisibleChanged: {
        if (visible && studio && studio.variations.length === 0) {
            whiteSelected = studio.whiteToMove
            selectedIndex = 0
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Label {
            Layout.fillWidth: true
            text: "Konum analizi"
            font.family: "DejaVu Serif"
            font.pixelSize: 25
        }
        Button {
            objectName: "editPosition"
            text: "Konumu kur"
            enabled: !panel.studio.reviewing
            onClicked: panel.editRequested()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        ComboBox {
            id: searchTime
            Accessible.name: "Renk başına analiz süresi"
            model: ["1 saniye", "3 saniye", "8 saniye"]
            ToolTip.visible: hovered
            ToolTip.text: "Renk başına arama süresi"
            currentIndex: 1
            enabled: !panel.studio.analyzing
        }
        AtlasButton {
            objectName: "analyze"
            Layout.fillWidth: true
            text: panel.studio.analyzing ? "Durdur" : "İki rengi analiz et"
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
        Label { Layout.fillWidth: true; text: "Elo ayarlı maç"; color: panel.muted }
        Button {
            objectName: "matchSettings"
            text: panel.showMatchSettings ? "Ayarları gizle" : "Elo ayarla"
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
            text: "Elo ayarını destekleyen bir UCI motoru seçin."
            wrapMode: Text.WordWrap
            color: panel.muted
        }

        GridLayout {
            Layout.fillWidth: true
            visible: panel.studio.eloMin > 0
            columns: 2
            rowSpacing: 3
            Label { text: "Beyaz Elo"; Layout.fillWidth: true }
            SpinBox {
                id: whiteElo
                objectName: "whiteScenarioElo"
                Accessible.name: "Beyaz Elo"
                from: panel.studio.eloMin
                to: panel.studio.eloMax
                value: panel.studio.scenarioWhiteElo
                editable: true
            }
            Label { text: "Siyah Elo"; Layout.fillWidth: true }
            SpinBox {
                id: blackElo
                objectName: "blackScenarioElo"
                Accessible.name: "Siyah Elo"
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
            text: "Seçili aday hamleyle başla"
        }

        AtlasButton {
            objectName: "startMatch"
            Layout.fillWidth: true
            text: "Maçı oynat"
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

    RowLayout {
        Layout.fillWidth: true
        Repeater {
            model: [true, false]
            delegate: AtlasButton {
                required property var modelData
                readonly property bool isWhite: modelData
                objectName: isWhite ? "whiteAnalysis" : "blackAnalysis"
                Layout.fillWidth: true
                text: isWhite ? "Beyaz" : "Siyah"
                highlighted: panel.whiteSelected === isWhite
                Accessible.description: highlighted ? "Seçili renk" : ""
                onClicked: {
                    panel.whiteSelected = isWhite
                    panel.selectedIndex = 0
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Label {
            Layout.fillWidth: true
            text: panel.actualTurn ? "Tahtadaki hamle sırası" : "Bu renk oynasaydı"
            color: panel.muted
            font.pixelSize: 12
        }
        AtlasButton {
            objectName: "watchVariation"
            text: "Devam yolunu izle"
            visible: panel.selectedLine !== null
            enabled: !panel.studio.busy && !panel.studio.reviewing
            onClicked: panel.studio.watchVariation(panel.whiteSelected, panel.selectedIndex)
        }
    }

    Label {
        Layout.fillWidth: true
        visible: panel.variations.length === 0
        text: !panel.actualTurn && panel.studio.otherAnalysisNote
            ? panel.studio.otherAnalysisNote
            : panel.studio.analyzing ? "Bu renk için sonuç bekleniyor."
            : panel.studio.finished ? panel.studio.status
            : "Bu renk için aday hamleler burada görünecek."
        color: panel.muted
        wrapMode: Text.WordWrap
    }

    Repeater {
        model: panel.variations
        delegate: AbstractButton {
            id: candidate
            required property var modelData
            required property int index
            readonly property bool active: index === panel.selectedIndex
            readonly property color lineColor: panel.suggestionColors[index]
            objectName: "candidate_" + index
            Layout.fillWidth: true
            implicitHeight: 45
            leftPadding: 10
            rightPadding: 10
            hoverEnabled: true
            Accessible.name: modelData.move + (modelData.winLabel ? ", kazanma tahmini " + modelData.winLabel : "")
            onClicked: panel.selectedIndex = index
            background: Rectangle {
                radius: 7
                color: candidate.active || candidate.hovered ? "#2e3b31" : "#212b24"
                border.color: candidate.active || candidate.visualFocus ? candidate.lineColor : "#3e4c41"
            }
            contentItem: RowLayout {
                spacing: 8
                Rectangle {
                    width: 9
                    height: width
                    radius: width / 2
                    color: candidate.lineColor
                }
                Label { text: candidate.modelData.move; font.weight: Font.DemiBold }
                Label {
                    Layout.fillWidth: true
                    text: candidate.modelData.from + " → " + candidate.modelData.to
                    color: panel.muted
                    font.pixelSize: 12
                }
                Label {
                    text: candidate.modelData.winLabel ? "Kazanma " + candidate.modelData.winLabel : "WDL yok"
                    color: candidate.lineColor
                    font.weight: Font.DemiBold
                    font.pixelSize: 12
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        visible: panel.selectedLine !== null
        implicitHeight: details.implicitHeight + 24
        color: "#222c25"
        border.color: "#3e4c41"
        radius: 8

        ColumnLayout {
            id: details
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6

            Label {
                Layout.fillWidth: true
                text: panel.selectedLine && panel.selectedLine.reply
                    ? "Olası yanıt  " + panel.selectedLine.reply : "Devam yolu"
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
                text: panel.selectedLine ? "Beyaz açısından skor " + panel.selectedLine.score
                                          + "  ·  Derinlik " + panel.selectedLine.depth : ""
                color: panel.muted
                font.pixelSize: 12
            }
            Label {
                text: panel.whiteSelected ? "Beyazın planı" : "Siyahın planı"
                font.weight: Font.DemiBold
            }
            Label {
                Layout.fillWidth: true
                text: panel.selectedLine ? panel.selectedLine.plan : ""
                wrapMode: Text.WordWrap
            }
            Label {
                visible: replyPlan.text !== ""
                text: panel.whiteSelected ? "Siyahın planı" : "Beyazın planı"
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
                text: "Bu hamleyi dene"
                onClicked: panel.studio.playCandidate(panel.selectedLine.uci)
            }
        }
    }

    Label {
        Layout.fillWidth: true
        visible: panel.variations.some(line => line.winLabel !== "")
        text: "Yüzde, motorun eşit güçte oyunlar için ürettiği kazanma tahminidir."
        color: panel.muted
        font.pixelSize: 12
        wrapMode: Text.WordWrap
    }
}
