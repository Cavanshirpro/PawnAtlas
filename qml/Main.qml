// SPDX-FileCopyrightText: 2026 Cavanshirpro
// SPDX-License-Identifier: GPL-3.0-only

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Dialogs

ApplicationWindow {
    id: window
    required property var studio

    width: 1220
    height: 850
    minimumWidth: 850
    minimumHeight: 650
    visible: true
    title: "PawnAtlas"
    color: "#101826"

    Material.theme: Material.Dark
    Material.accent: "#8cded8"
    Material.background: "#101826"
    Material.foreground: "#eff5ff"

    readonly property color ink: "#eff5ff"
    readonly property color muted: "#b7c6db"
    readonly property color accent: "#8cded8"
    readonly property color surface: "#192638"
    readonly property color borderColor: "#33445b"
    readonly property var palettePieces: ["K", "Q", "R", "B", "N", "P", "k", "q", "r", "b", "n", "p"]
    property bool flipped: false
    property bool nextGameWhite: true
    property string brush: "P"

    function startGame(white) {
        flipped = !white
        nextGameWhite = white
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
        title: qsTr("Select a UCI engine executable")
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
        title: qsTr("Pawn promotion")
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
                    Accessible.name: ({q: qsTr("Queen"), r: qsTr("Rook"), b: qsTr("Bishop"), n: qsTr("Knight")})[modelData]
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
            color: "#141f30"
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
                color: window.accent
                Image { anchors.fill: parent; anchors.margins: 7; source: "icons/chess-knight.svg"; fillMode: Image.PreserveAspectFit }
            }
            Label {
                text: "PawnAtlas"
                color: window.ink
                font.family: "DejaVu Serif"
                font.pixelSize: 27
                font.weight: Font.DemiBold
            }
            Item { Layout.fillWidth: true }
            AtlasButton {
                objectName: "gameTab"
                icon.source: "icons/play.svg"
                text: qsTr("Play")
                highlighted: window.studio.playing
                onClicked: {
                    if (!window.studio.playing)
                        window.startGame(window.studio.humanWhite)
                }
            }
            AtlasButton {
                objectName: "studyTab"
                icon.source: "icons/chart-line.svg"
                text: qsTr("Analyze")
                highlighted: !window.studio.playing
                onClicked: {
                    if (window.studio.scenarioOpen)
                        window.studio.closeScenario()
                    else if (!window.studio.editing)
                        window.studio.startStudy()
                }
            }
            ComboBox {
                id: languageMenu
                objectName: "languageMenu"
                Accessible.name: qsTr("Language")
                Layout.preferredWidth: 126
                ToolTip.visible: hovered
                ToolTip.text: Accessible.name
                model: ["English", "Türkçe"]
                currentIndex: window.studio.language === "tr" ? 1 : 0
                onActivated: index => window.studio.language = index === 1 ? "tr" : "en"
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
                    color: window.studio.shownWhiteToMove ? "#f9f4e7" : "#111b2a"
                    border.color: "#b7c6db"
                }
                Label {
                    Layout.fillWidth: true
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    text: (window.studio.scenarioOpen ? qsTr("Scenario · ") : window.studio.reviewing ? qsTr("History · ") : "") + window.studio.status
                    elide: Text.ElideRight
                }
                AtlasButton {
                    icon.source: "icons/refresh.svg"
                    text: qsTr("Flip board")
                    ToolTip.visible: hovered
                    ToolTip.text: text + " · Ctrl+F"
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
                suggestions: analysis.visible && !window.studio.reviewing ? analysis.visibleSuggestions : []
                suggestionColors: analysis.visibleColors
                activeSuggestion: analysis.visibleSelectedIndex
                flipped: window.flipped
                onSquareClicked: function(index) { window.studio.clickSquare(index, window.brush) }
                onSuggestionClicked: function(index) { analysis.selectVisibleSuggestion(index) }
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
                    AtlasButton {
                        objectName: "previousMove"
                        text: "‹"
                        Accessible.name: qsTr("Previous move")
                        leftPadding: 0
                        rightPadding: 0
                        font.pixelSize: 22
                        Layout.preferredWidth: 42
                        enabled: window.studio.moveIndex > 0
                        onClicked: window.studio.seekMove(window.studio.moveIndex - 1)
                        ToolTip.visible: hovered
                        ToolTip.text: Accessible.name
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        ListView {
                            id: moveStrip
                            anchors.fill: parent
                            model: window.studio.history
                            currentIndex: window.studio.moveIndex - 1
                            orientation: ListView.Horizontal
                            clip: true
                            spacing: 5
                            boundsBehavior: Flickable.StopAtBounds
                            highlightRangeMode: ListView.ApplyRange
                            preferredHighlightBegin: 0
                            preferredHighlightEnd: width
                            ScrollBar.horizontal: ScrollBar { }

                            delegate: AtlasButton {
                                required property string modelData
                                required property int index
                                readonly property int ply: window.studio.firstPly + index
                                anchors.verticalCenter: parent.verticalCenter
                                text: (ply % 2 === 0 ? (Math.floor(ply / 2) + 1) + ". "
                                      : index === 0 ? (Math.floor(ply / 2) + 1) + "… " : "") + modelData
                                highlighted: ListView.isCurrentItem
                                onClicked: window.studio.seekMove(index + 1)
                            }
                        }
                        Label {
                            anchors.centerIn: parent
                            visible: window.studio.history.length === 0
                            text: qsTr("No moves yet")
                            color: window.muted
                        }
                    }
                    AtlasButton {
                        objectName: "nextMove"
                        text: "›"
                        Accessible.name: qsTr("Next move")
                        leftPadding: 0
                        rightPadding: 0
                        font.pixelSize: 22
                        Layout.preferredWidth: 42
                        enabled: window.studio.moveIndex < window.studio.history.length
                        onClicked: window.studio.seekMove(window.studio.moveIndex + 1)
                        ToolTip.visible: hovered
                        ToolTip.text: Accessible.name
                    }
                    Button {
                        text: qsTr("Latest")
                        enabled: window.studio.reviewing
                        onClicked: window.studio.seekMove(window.studio.history.length)
                    }
                }
            }
        }

        ScrollView {
            id: sidebar
            Layout.preferredWidth: Math.min(424, window.width * 0.40)
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded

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

                        Label {
                            text: qsTr("Chess engine")
                            color: window.muted
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            ComboBox {
                                id: engineSelector
                                objectName: "engineSelector"
                                Layout.fillWidth: true
                                textRole: "name"
                                model: window.studio.engines
                                currentIndex: window.studio.engineIndex
                                displayText: currentIndex < 0 ? qsTr("Select an engine") : currentText
                                ToolTip.visible: hovered && currentIndex >= 0
                                ToolTip.text: currentIndex < 0 ? "" : window.studio.engines[currentIndex].path
                                enabled: count > 0 && !window.studio.busy && !window.studio.scenarioOpen
                                onActivated: index => window.studio.selectEngine(index)
                            }
                            AtlasButton {
                                objectName: "addEngine"
                                text: qsTr("Add")
                                enabled: !window.studio.busy && !window.studio.scenarioOpen
                                onClicked: engineFile.open()
                            }
                            ToolButton {
                                text: "×"
                                Accessible.name: qsTr("Remove the selected engine")
                                enabled: engineSelector.currentIndex >= 0 && !window.studio.busy && !window.studio.scenarioOpen
                                onClicked: window.studio.removeEngine()
                                ToolTip.visible: hovered
                                ToolTip.text: Accessible.name
                            }
                        }
                        Label {
                            Layout.fillWidth: true
                            visible: !analysis.visible && window.studio.engineIndex >= 0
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
                            Label { text: window.studio.activity; color: window.accent }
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

                Rectangle {
                    visible: window.studio.playing
                    Layout.fillWidth: true
                    implicitHeight: gamePanel.implicitHeight + 32
                    color: window.surface
                    border.color: window.borderColor
                    radius: 12

                    ColumnLayout {
                        id: gamePanel
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 8

                        Label {
                            text: qsTr("Play the engine")
                            font.family: "DejaVu Serif"
                            font.pixelSize: 27
                        }
                        Label { text: qsTr("Play as"); color: window.muted }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Repeater {
                                model: [true, false]
                                delegate: AtlasButton {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    text: modelData ? qsTr("White") : qsTr("Black")
                                    highlighted: window.nextGameWhite === modelData
                                    Accessible.description: highlighted ? qsTr("Selected side") : ""
                                    onClicked: window.nextGameWhite = modelData
                                }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            visible: window.studio.eloMin > 0
                            Label { text: qsTr("Engine Elo"); color: window.muted; Layout.fillWidth: true }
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
                            text: qsTr("Full strength")
                            objectName: "fullStrength"
                            checked: window.studio.elo === 0
                            onToggled: window.studio.elo = checked ? 0 : Math.max(window.studio.eloMin, 1500)
                        }
                        Label {
                            visible: window.studio.engineIndex >= 0 && window.studio.eloMin === 0
                            Layout.fillWidth: true
                            text: qsTr("This engine does not support UCI Elo.")
                            wrapMode: Text.WordWrap
                            color: window.muted
                        }
                        AtlasButton {
                            objectName: "newGame"
                            Layout.fillWidth: true
                            highlighted: true
                            text: qsTr("New game")
                            onClicked: window.startGame(window.nextGameWhite)
                        }
                        Button {
                            Layout.fillWidth: true
                            visible: !window.studio.busy && !window.studio.finished
                                     && window.studio.whiteToMove !== window.studio.humanWhite
                            text: qsTr("Request engine move")
                            onClicked: window.studio.requestReply()
                        }
                    }
                }

                ColumnLayout {
                    visible: window.studio.editing
                    Layout.fillWidth: true
                    spacing: 7
                    Label { text: qsTr("Set up a position"); font.family: "DejaVu Serif"; font.pixelSize: 27 }
                    Label { text: qsTr("Choose a piece, then click a square."); color: window.muted }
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
                                Accessible.name: (modelData === modelData.toUpperCase() ? qsTr("White ") : qsTr("Black "))
                                    + ({k: qsTr("king"), q: qsTr("queen"), r: qsTr("rook"), b: qsTr("bishop"), n: qsTr("knight"), p: qsTr("pawn")})[modelData.toLowerCase()]
                                onClicked: window.brush = modelData
                                background: Rectangle {
                                    color: "#748ba7"
                                    radius: 5
                                    border.width: window.brush === picker.modelData || picker.visualFocus ? 2 : 0
                                    border.color: window.accent
                                }
                                contentItem: PieceGlyph { piece: picker.modelData; size: 28 }
                            }
                        }
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 5
                        Button {
                            text: qsTr("Eraser")
                            highlighted: window.brush === "-"
                            onClicked: window.brush = "-"
                        }
                        Button {
                            text: qsTr("Clear board")
                            objectName: "clearBoard"
                            onClicked: {
                                window.studio.clearDraft(false)
                                window.setRights("")
                                epField.clear()
                            }
                        }
                        Button {
                            text: qsTr("Starting position")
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
                        Label { text: qsTr("Side to move"); Layout.fillWidth: true; color: window.muted }
                        ComboBox { id: editWhite; objectName: "editWhite"; model: [qsTr("White"), qsTr("Black")] }
                    }
                    Label { text: qsTr("Castling rights"); color: window.muted }
                    GridLayout {
                        columns: 2
                        CheckBox { id: shortWhite; text: qsTr("White O-O") }
                        CheckBox { id: longWhite; text: qsTr("White O-O-O") }
                        CheckBox { id: shortBlack; text: qsTr("Black O-O") }
                        CheckBox { id: longBlack; text: qsTr("Black O-O-O") }
                    }
                    TextField {
                        id: epField
                        Layout.fillWidth: true
                        placeholderText: qsTr("En passant square (optional)")
                        maximumLength: 2
                    }
                    RowLayout {
                        Button { text: qsTr("Cancel"); onClicked: window.studio.cancelEdit() }
                        AtlasButton {
                            objectName: "applyPosition"
                            text: qsTr("Use position")
                            highlighted: true
                            onClicked: window.studio.applyDraft(editWhite.currentIndex === 0, window.rights(), epField.text)
                        }
                    }
                }

                AnalysisPanel {
                    id: analysis
                    visible: !window.studio.playing && !window.studio.editing && !window.studio.scenarioOpen
                    Layout.fillWidth: true
                    studio: window.studio
                    onEditRequested: window.editPosition()
                }
                ScenarioPanel {
                    visible: window.studio.scenarioOpen
                    Layout.fillWidth: true
                    studio: window.studio
                }
            }
        }
    }
}
