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
    property real cornerRadius: compact ? 14 : 16
    property int badgeCount: 0
    signal clicked()

    implicitHeight: compact ? 34 : 42
    implicitWidth: compact ? Math.max(34, row.implicitWidth + 22) : Math.max(44, row.implicitWidth + 28)

    scale: mouse.pressed ? 0.96 : (mouse.containsMouse ? 1.015 : 1.0)
    Behavior on scale {
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.cornerRadius
        color: {
            if (root.primary)
                return mouse.pressed
                    ? Qt.darker(theme.accent, 1.15)
                    : (mouse.containsMouse ? Qt.lighter(theme.accent, 1.08) : theme.accent)
            if (root.active)
                return theme.light
                    ? Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.16)
                    : Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.24)
            if (root.danger && mouse.containsMouse)
                return Qt.rgba(0.95, 0.28, 0.35, 0.20)
            if (mouse.containsMouse)
                return theme.light ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.11)
            return theme.light ? Qt.rgba(1, 1, 1, 0.38) : Qt.rgba(1, 1, 1, 0.05)
        }
        border.width: root.primary ? 0 : 1
        border.color: root.active
            ? Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.48)
            : (theme.light ? Qt.rgba(1, 1, 1, 0.6) : Qt.rgba(1, 1, 1, 0.10))

        Behavior on color {
            ColorAnimation { duration: 140 }
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: (root.iconText !== "" && root.text !== "") ? 8 : 0

        Label {
            visible: root.iconText !== ""
            text: root.iconText
            font.pixelSize: root.compact ? 14 : 16
            color: root.primary
                ? theme.accentForeground
                : (root.active ? theme.accent : (root.danger ? "#FF5C72" : theme.foreground))
            anchors.verticalCenter: parent.verticalCenter
        }

        Label {
            visible: root.text !== ""
            text: root.text
            font.pixelSize: root.compact ? 12 : 13
            font.weight: (root.active || root.primary) ? Font.DemiBold : Font.Medium
            color: root.primary
                ? theme.accentForeground
                : (root.active ? (theme.light ? Qt.darker(theme.accent, 1.25) : theme.foreground)
                               : (root.danger ? "#FF5C72" : theme.foreground))
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // Unread notification pill when badgeCount > 0.
    Rectangle {
        visible: root.badgeCount > 0
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        height: 18
        width: Math.max(18, badgeLabel.implicitWidth + 10)
        radius: 9
        color: "#FF3B5C"

        Label {
            id: badgeLabel
            anchors.centerIn: parent
            text: root.badgeCount > 99 ? "99+" : String(root.badgeCount)
            font.pixelSize: 10
            font.weight: Font.Bold
            color: "white"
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
