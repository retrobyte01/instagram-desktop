import QtQuick

// Clean flat Instagram dark surface card with hairline #262626 border.
Item {
    id: root
    property real cornerRadius: 12
    readonly property real radius: cornerRadius
    property real surfaceOpacity: 1.0
    property bool elevated: false
    property bool accented: false
    property color tintColor: "#121212"
    property color rimColor: accented ? "#0095F6" : "#262626"
    property int contentMargin: 0
    default property alias contentData: inner.data

    Rectangle {
        id: fillRect
        anchors.fill: parent
        radius: root.cornerRadius
        color: Qt.rgba(root.tintColor.r, root.tintColor.g, root.tintColor.b, root.surfaceOpacity)
        border.width: 1
        border.color: root.rimColor
        clip: true
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.contentMargin
    }
}
