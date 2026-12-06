import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Dialogs

ApplicationWindow {
    id: window
    required property var studio

    width: 1140
    height: 850
    minimumWidth: 850
    minimumHeight: 650
    visible: true
    title: "Piyon Atlası"
    color: "#161d19"

    Material.theme: Material.Dark
    Material.accent: "#e9b665"
    Material.background: "#161d19"
    Material.foreground: "#f4e8d1"

    readonly property color ink: "#f4e8d1"
    readonly property color muted: "#bac3b5"
    readonly property color gold: "#e9b665"
    readonly property color surface: "#222c25"
    readonly property color borderColor: "#3e4c41"
    readonly property var palettePieces: ["K", "Q", "R", "B", "N", "P", "k", "q", "r", "b", "n", "p"]
    property bool flipped: false
    property string brush: "P"

    function startGame(white) {
        flipped = !white
        studio.newGame(white)
    }

    function editPosition() {
        const fields = studio.fen.split(" ")
        editWhite.currentIndex = fields[1] === "w" ? 0 : 1
        setRights(fields[2])
        epField.text = fields[3] === "-" ? "" : fields[3]
        studio.beginEdit()
    }

    function setRights(rights) {
        shortWhite.checked = rights.indexOf("K") >= 0
        longWhite.checked = rights.indexOf("Q") >= 0
        shortBlack.checked = rights.indexOf("k") >= 0
        longBlack.checked = rights.indexOf("q") >= 0
    }

    function rights() {
        return (shortWhite.checked ? "K" : "") + (longWhite.checked ? "Q" : "")
               + (shortBlack.checked ? "k" : "") + (longBlack.checked ? "q" : "")
    }

    Shortcut {
        sequence: "Ctrl+F"
        onActivated: window.flipped = !window.flipped
    }

    FileDialog {
        id: engineFile
        title: "UCI motorunun çalıştırılabilir dosyasını seçin"
        onAccepted: window.studio.addEngine(selectedFile)
    }

    Connections {
        target: window.studio
        function onBoardChanged() {
            if (window.studio.promotionChoices.length && !promotion.visible)
                promotion.open()
            else if (!window.studio.promotionChoices.length && promotion.visible)
                promotion.close()
        }
    }

    Dialog {
        id: promotion
        title: "Piyon terfisi"
        anchors.centerIn: parent
        modal: true
        contentWidth: promotionOptions.implicitWidth
        closePolicy: Popup.NoAutoClose
        contentItem: Row {
            id: promotionOptions
            spacing: 6
            Repeater {
                model: ["q", "r", "b", "n"]
                delegate: Button {
                    id: promotionPiece
                    required property string modelData
                    objectName: "promote_" + modelData
                    width: 60
                    height: 62
                    Accessible.name: ({q: "Vezir", r: "Kale", b: "Fil", n: "At"})[modelData]
                    onClicked: window.studio.promote(modelData)
                    contentItem: PieceGlyph {
                        piece: window.studio.whiteToMove ? promotionPiece.modelData.toUpperCase() : promotionPiece.modelData
                    }
                }
            }
        }
    }

    header: ToolBar {
        implicitHeight: 82
        background: Rectangle {
            color: "#1b241e"
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: window.borderColor }
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 26
            anchors.rightMargin: 26
            spacing: 13
            Rectangle {
                width: 46
                height: 46
                radius: 11
                color: window.gold
                PieceGlyph { anchors.fill: parent; piece: "n"; size: 31 }
            }
            Label {
                text: "Piyon Atlası"
                color: window.ink
                font.family: "DejaVu Serif"
                font.pixelSize: 27
                font.weight: Font.DemiBold
            }
            Item { Layout.fillWidth: true }
            AtlasButton {
                objectName: "gameTab"
                text: "Oyun"
                highlighted: window.studio.playing
                onClicked: {
                    if (!window.studio.playing)
                        window.startGame(window.studio.humanWhite)
                }
            }
            AtlasButton {
                objectName: "studyTab"
                text: "Analiz"
                highlighted: !window.studio.playing
                onClicked: {
                    if (!window.studio.editing)
                        window.studio.startStudy()
                }
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 24

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 390
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 9
                Rectangle {
                    width: 12
                    height: 12
                    radius: 6
                    color: window.studio.whiteToMove ? "#fff0d8" : "#131713"
                    border.color: "#bac3b5"
                }
                Label {
                    Layout.fillWidth: true
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    text: window.studio.status
                    elide: Text.ElideRight
                }
                Button {
                    flat: true
                    text: "Tahtayı çevir"
                    onClicked: window.flipped = !window.flipped
                }
            }

            ChessBoard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                cells: window.studio.cells
                selected: window.studio.selected
                lastMove: window.studio.lastMove
                targets: window.studio.targets
                flipped: window.flipped
                onSquareClicked: function(index) { window.studio.clickSquare(index, window.brush) }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 60
                visible: !window.studio.editing
                color: window.surface
                border.color: window.borderColor
                radius: 9

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 13
                    anchors.rightMargin: 13
                    spacing: 13
                    Label { text: "Hamleler"; color: window.muted; font.weight: Font.DemiBold }
                    Flickable {
                        id: moveStrip
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: moveRow.implicitWidth
                        contentHeight: height
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        onContentWidthChanged: contentX = Math.max(0, contentWidth - width)
                        onWidthChanged: contentX = Math.max(0, contentWidth - width)
                        ScrollBar.horizontal: ScrollBar { }
                        Row {
                            id: moveRow
                            height: moveStrip.height
                            spacing: 10
                            Repeater {
                                model: window.studio.history
                                delegate: Label {
                                    required property string modelData
                                    required property int index
                                    anchors.verticalCenter: parent.verticalCenter
                                    readonly property bool firstWhite: window.studio.whiteToMove === (window.studio.history.length % 2 === 0)
                                    readonly property int ply: index + (firstWhite ? 0 : 1)
                                    text: (ply % 2 === 0 ? (Math.floor(ply / 2) + 1) + ". "
                                                         : index === 0 ? "1… " : "") + modelData
                                    font.family: "monospace"
                                }
                            }
                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: window.studio.history.length === 0
                                text: "Henüz hamle yok"
                                color: window.muted
                            }
                        }
                    }
                }
            }
        }

        ScrollView {
            id: sidebar
            Layout.preferredWidth: Math.min(395, window.width * 0.38)
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            ColumnLayout {
                width: sidebar.availableWidth
                spacing: 14

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: enginePanel.implicitHeight + 30
                    color: window.surface
                    radius: 12
                    border.color: window.borderColor
                    ColumnLayout {
                        id: enginePanel
                        anchors.fill: parent
                        anchors.margins: 15
                        spacing: 4

                        Label { text: "Satranç motoru"; font.pixelSize: 18; font.weight: Font.DemiBold }
                        RowLayout {
                            Layout.fillWidth: true
                            ComboBox {
                                id: engineSelector
                                objectName: "engineSelector"
                                Layout.fillWidth: true
                                textRole: "name"
                                model: window.studio.engines
                                currentIndex: window.studio.engineIndex
                                displayText: currentIndex < 0 ? "Motor seçin" : currentText
                                enabled: count > 0 && !window.studio.busy
                                onActivated: index => window.studio.selectEngine(index)
                            }
                            AtlasButton {
                                objectName: "addEngine"
                                text: "Ekle"
                                enabled: !window.studio.busy
                                onClicked: engineFile.open()
                            }
                            ToolButton {
                                text: "×"
                                Accessible.name: "Seçili motoru listeden kaldır"
                                enabled: engineSelector.currentIndex >= 0 && !window.studio.busy
                                onClicked: window.studio.removeEngine()
                                ToolTip.visible: hovered
                                ToolTip.text: Accessible.name
                            }
                        }
                        Label {
                            Layout.fillWidth: true
                            visible: window.studio.engineIndex >= 0
                            ToolTip.visible: pathHover.hovered
                            ToolTip.text: text
                            HoverHandler { id: pathHover }
                            text: visible ? window.studio.engines[window.studio.engineIndex].path : ""
                            color: window.muted
                            font.pixelSize: 11
                            elide: Text.ElideMiddle
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            visible: window.studio.busy
                            BusyIndicator { running: parent.visible; Layout.preferredWidth: 27; Layout.preferredHeight: 27 }
                            Label { text: window.studio.activity; color: window.gold }
                        }
                    }
                }

                Label {
                    Layout.fillWidth: true
                    visible: window.studio.message.length > 0
                    text: window.studio.message
                    color: "#ffd1a3"
                    wrapMode: Text.WordWrap
                }

                ColumnLayout {
                    visible: window.studio.playing
                    Layout.fillWidth: true
                    spacing: 7

                    Label {
                        text: "Motora karşı"
                        font.family: "DejaVu Serif"
                        font.pixelSize: 27
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: "Taş rengin"; color: window.muted; Layout.fillWidth: true }
                        ComboBox {
                            id: gameSide
                            model: ["Beyaz", "Siyah"]
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        visible: window.studio.eloMin > 0
                        Label { text: "Motor Elo"; color: window.muted; Layout.fillWidth: true }
                        SpinBox {
                            objectName: "eloInput"
                            from: window.studio.eloMin
                            to: window.studio.eloMax
                            value: window.studio.elo || window.studio.eloMin
                            stepSize: 1
                            editable: true
                            enabled: window.studio.elo > 0
                            onValueModified: window.studio.elo = value
                        }
                    }
                    CheckBox {
                        visible: window.studio.eloMin > 0
                        text: "Tam güç"
                        objectName: "fullStrength"
                        checked: window.studio.elo === 0
                        onToggled: window.studio.elo = checked ? 0 : Math.max(window.studio.eloMin, 1500)
                    }
                    Label {
                        visible: window.studio.engineIndex >= 0 && window.studio.eloMin === 0
                        Layout.fillWidth: true
                        text: "Bu motor UCI üzerinden Elo ayarı sunmuyor."
                        wrapMode: Text.WordWrap
                        color: window.muted
                    }
                    AtlasButton {
                        objectName: "newGame"
                        Layout.fillWidth: true
                        highlighted: true
                        text: "Yeni oyun"
                        onClicked: window.startGame(gameSide.currentIndex === 0)
                    }
                    Button {
                        Layout.fillWidth: true
                        visible: !window.studio.busy && !window.studio.finished
                                 && window.studio.whiteToMove !== window.studio.humanWhite
                        text: "Motor hamlesi iste"
                        onClicked: window.studio.requestReply()
                    }
                }

                ColumnLayout {
                    visible: window.studio.editing
                    Layout.fillWidth: true
                    spacing: 7
                    Label { text: "Konum kur"; font.family: "DejaVu Serif"; font.pixelSize: 27 }
                    Label { text: "Taşı seç, ardından kareye tıkla."; color: window.muted }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 6
                        columnSpacing: 4
                        rowSpacing: 4
                        Repeater {
                            model: window.palettePieces
                            delegate: AbstractButton {
                                id: picker
                                required property string modelData
                                objectName: "piece_" + modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: 42
                                Accessible.name: (modelData === modelData.toUpperCase() ? "Beyaz " : "Siyah ")
                                    + ({k: "şah", q: "vezir", r: "kale", b: "fil", n: "at", p: "piyon"})[modelData.toLowerCase()]
                                onClicked: window.brush = modelData
                                background: Rectangle {
                                    color: "#788974"
                                    radius: 5
                                    border.width: window.brush === picker.modelData || picker.visualFocus ? 2 : 0
                                    border.color: window.gold
                                }
                                contentItem: PieceGlyph { piece: picker.modelData; size: 28 }
                            }
                        }
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 5
                        Button {
                            text: "Silgi"
                            highlighted: window.brush === "-"
                            onClicked: window.brush = "-"
                        }
                        Button {
                            text: "Boşalt"
                            objectName: "clearBoard"
                            onClicked: {
                                window.studio.clearDraft(false)
                                window.setRights("")
                                epField.clear()
                            }
                        }
                        Button {
                            text: "Başlangıç dizilimi"
                            onClicked: {
                                window.studio.clearDraft(true)
                                window.setRights("KQkq")
                                editWhite.currentIndex = 0
                                epField.clear()
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: "Hamle sırası"; Layout.fillWidth: true; color: window.muted }
                        ComboBox { id: editWhite; objectName: "editWhite"; model: ["Beyaz", "Siyah"] }
                    }
                    Label { text: "Rok hakları"; color: window.muted }
                    GridLayout {
                        columns: 2
                        CheckBox { id: shortWhite; text: "Beyaz kısa" }
                        CheckBox { id: longWhite; text: "Beyaz uzun" }
                        CheckBox { id: shortBlack; text: "Siyah kısa" }
                        CheckBox { id: longBlack; text: "Siyah uzun" }
                    }
                    TextField {
                        id: epField
                        Layout.fillWidth: true
                        placeholderText: "Geçerken alma karesi (isteğe bağlı)"
                        maximumLength: 2
                    }
                    RowLayout {
                        Button { text: "Vazgeç"; onClicked: window.studio.cancelEdit() }
                        AtlasButton {
                            objectName: "applyPosition"
                            text: "Konumu kullan"
                            highlighted: true
                            onClicked: window.studio.applyDraft(editWhite.currentIndex === 0, window.rights(), epField.text)
                        }
                    }
                }

                ColumnLayout {
                    visible: !window.studio.playing && !window.studio.editing
                    Layout.fillWidth: true
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: "Konum analizi"; font.family: "DejaVu Serif"; font.pixelSize: 25; Layout.fillWidth: true }
                        Button { objectName: "editPosition"; text: "Konumu kur"; onClicked: window.editPosition() }
                    }
                    RowLayout {
                        ComboBox {
                            id: searchTime
                            Accessible.name: "Analiz süresi"
                            model: ["1 saniye", "3 saniye", "8 saniye"]
                            currentIndex: 1
                        }
                        AtlasButton {
                            objectName: "analyze"
                            Layout.fillWidth: true
                            text: window.studio.activity === "Konum analiz ediliyor" ? "Durdur" : "Analiz et"
                            highlighted: true
                            enabled: text === "Durdur" || (!window.studio.busy && !window.studio.finished)
                            onClicked: {
                                if (window.studio.busy)
                                    window.studio.stopAnalysis()
                                else
                                    window.studio.analyze([1000, 3000, 8000][searchTime.currentIndex])
                            }
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        text: window.studio.variations.length
                              ? "Skor beyaz açısından. Devam yolları motorun öngörüsü."
                              : "Motor, sırası gelen taraf için en iyi hamleleri ve olası yanıtları arar."
                        color: window.muted
                        wrapMode: Text.WordWrap
                    }
                    Repeater {
                        model: window.studio.variations
                        delegate: Rectangle {
                            id: variation
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            implicitHeight: linePanel.implicitHeight + 26
                            color: window.surface
                            radius: 9
                            border.color: index === 0 ? "#a58046" : window.borderColor

                            ColumnLayout {
                                id: linePanel
                                anchors.fill: parent
                                anchors.margins: 13
                                spacing: 7

                                RowLayout {
                                    Layout.fillWidth: true
                                    Label {
                                        text: variation.modelData.move
                                        font.family: "DejaVu Serif"
                                        font.pixelSize: 24
                                        font.weight: Font.DemiBold
                                        Layout.fillWidth: true
                                    }
                                    Label { color: window.gold; text: variation.modelData.score; font.pixelSize: 17 }
                                }
                                Label {
                                    text: variation.modelData.reply ? "Olası yanıt  " + variation.modelData.reply : "Derinlik  " + variation.modelData.depth
                                    color: window.muted
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: variation.modelData.line
                                    font.family: "monospace"
                                    color: window.gold
                                    wrapMode: Text.WordWrap
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: (window.studio.whiteToMove ? "Beyazın planı" : "Siyahın planı")
                                    font.weight: Font.DemiBold
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: variation.modelData.plan
                                    wrapMode: Text.WordWrap
                                }
                                Label {
                                    visible: variation.modelData.replyPlan.length > 0
                                    Layout.fillWidth: true
                                    text: (window.studio.whiteToMove ? "Siyahın planı" : "Beyazın planı")
                                    font.weight: Font.DemiBold
                                }
                                Label {
                                    visible: variation.modelData.replyPlan.length > 0
                                    Layout.fillWidth: true
                                    text: variation.modelData.replyPlan
                                    wrapMode: Text.WordWrap
                                }
                                Button {
                                    text: "Bu hamleyi dene"
                                    flat: true
                                    enabled: !window.studio.busy
                                    onClicked: window.studio.playCandidate(variation.modelData.uci)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
