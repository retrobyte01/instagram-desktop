import QtQuick

// Reusable warm translucent surface card with subtle ivory hairline border.
Item {
    id: root
    property real cornerRadius: 18
    readonly property real radius: cornerRadius
    property real surfaceOpacity: 0.72
    property bool elevated: true
    property bool accented: false
    property color tintColor: accented ? "#D97757" : "#1C1815"
    property color rimColor: Qt.rgba(0.96, 0.94, 0.90, accented ? 0.42 : 0.14)
    property int contentMargin: 0
    default property alias contentData: inner.data

    // Soft ambient grounding shadow.
    Rectangle {
        visible: root.elevated
        anchors.fill: parent
        anchors.margins: -1
        anchors.topMargin: 6
        anchors.bottomMargin: -8
        radius: root.cornerRadius + 2
        color: Qt.rgba(0, 0, 0, 0.30)
    }

    Rectangle {
        id: fillRect
        anchors.fill: parent
        radius: root.cornerRadius
        color: Qt.rgba(root.tintColor.r, root.tintColor.g, root.tintColor.b, root.surfaceOpacity)
        border.width: 1
        border.color: root.rimColor
        clip: true

        // Subtle warm top sheen.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: Math.min(parent.height * 0.45, 72)
            radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 0.97, 0.93, 0.06) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.contentMargin
    }
}
