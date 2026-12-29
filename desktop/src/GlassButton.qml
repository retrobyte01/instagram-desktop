import QtQuick
import QtQuick.Controls

Item {
    id: root
    property string text: ""
    property string iconText: ""
    property bool active: false
    property bool primary: false
    property bool danger: false
    property bool compact: false
    property real cornerRadius: height / 2
    property int badgeCount: 0
    signal clicked()

    readonly property color accentColor: theme.accent
    readonly property color cream: "#F5EFE6"
    readonly property color darkInk: "#171311"

    implicitHeight: compact ? 34 : 40
    implicitWidth: compact
        ? Math.max(34, row.implicitWidth + 24)
        : Math.max(44, row.implicitWidth + 30)

    scale: mouse.pressed ? 0.96 : (mouse.containsMouse ? 1.02 : 1.0)
    Behavior on scale {
        NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.cornerRadius
        color: {
            if (root.primary)
                return mouse.pressed
                    ? Qt.darker(root.accentColor, 1.12)
                    : (mouse.containsMouse ? Qt.lighter(root.accentColor, 1.08) : root.accentColor)
            if (root.active)
                return mouse.containsMouse
                    ? Qt.lighter(root.accentColor, 1.06)
                    : root.accentColor
            if (root.danger && mouse.containsMouse)
                return Qt.rgba(0.90, 0.32, 0.32, 0.24)
            if (mouse.containsMouse)
                return Qt.rgba(0.96, 0.94, 0.90, 0.14)
            return Qt.rgba(0.11, 0.10, 0.09, 0.56)
        }
        border.width: (root.primary || root.active) ? 0 : 1
        border.color: root.danger && mouse.containsMouse
            ? Qt.rgba(0.94, 0.42, 0.42, 0.55)
            : Qt.rgba(0.96, 0.94, 0.90, mouse.containsMouse ? 0.28 : 0.18)

        Behavior on color {
            ColorAnimation { duration: 140 }
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: (root.iconText !== "" && root.text !== "") ? 7 : 0

        Label {
            visible: root.iconText !== ""
            text: root.iconText
            font.family: "Adwaita Sans"
            font.pixelSize: root.compact ? 12 : 13
            color: (root.primary || root.active)
                ? root.darkInk
                : (root.danger ? "#F28B82" : root.cream)
            anchors.verticalCenter: parent.verticalCenter
        }

        Label {
            visible: root.text !== ""
            text: root.text
            font.family: "Adwaita Sans"
            font.pixelSize: root.compact ? 12 : 13
            font.weight: (root.active || root.primary) ? Font.DemiBold : Font.Medium
            color: (root.primary || root.active)
                ? root.darkInk
                : (root.danger ? "#F28B82" : root.cream)
            anchors.verticalCenter: parent.verticalCenter
        }

        Rectangle {
            visible: root.badgeCount > 0
            anchors.verticalCenter: parent.verticalCenter
            height: 17
            width: Math.max(17, badgeLabel.implicitWidth + 8)
            radius: 8.5
            color: (root.primary || root.active) ? root.darkInk : root.accentColor

            Label {
                id: badgeLabel
                anchors.centerIn: parent
                text: root.badgeCount > 99 ? "99+" : String(root.badgeCount)
                font.family: "Adwaita Sans"
                font.pixelSize: 10
                font.weight: Font.Bold
                color: (root.primary || root.active) ? root.cream : root.darkInk
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
