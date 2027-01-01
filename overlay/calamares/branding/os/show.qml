import QtQuick 2.0
Rectangle {
    color: "#141d26"
    function onActivate() {}
    function onLeave() {}
    Column {
        anchors.centerIn: parent
        spacing: 24
        Image { source: "logo.png"; width: 140; height: 140; anchors.horizontalCenter: parent.horizontalCenter }
        Text { text: "@OS_NAME@ wird installiert"; color: "white"; font.pixelSize: 24; anchors.horizontalCenter: parent.horizontalCenter }
        Text { text: "Das dauert einige Minuten. Danach startest du den PC neu und ziehst den Stick ab."; color: "#b9c6d0"; font.pixelSize: 14; anchors.horizontalCenter: parent.horizontalCenter }
    }
}
