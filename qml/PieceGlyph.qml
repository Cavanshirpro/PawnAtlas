import QtQuick

Text {
    required property string piece
    property real size: 40
    readonly property bool white: piece !== "" && piece !== "-" && piece === piece.toUpperCase()
    readonly property int glyphIndex: "kqrbnp".indexOf(piece.toLowerCase())

    text: glyphIndex < 0 ? "" : "♚♛♜♝♞♟".charAt(glyphIndex)
    color: white ? "#fff0d8" : "#202323"
    style: white ? Text.Outline : Text.Normal
    styleColor: "#574634"
    font.family: "DejaVu Sans"
    font.pixelSize: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
