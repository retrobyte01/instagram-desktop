import QtQuick
import QtQuick.Controls

// Crisp Instagram web action button (#0095F6 primary, #363636 secondary).
Item {
    id: root
    property string text: ""
    property string iconText: ""
    property string iconName: ""
    property bool active: false
    property bool primary: false
    property bool danger: false
    property bool compact: false
    property bool ghost: false
    property real cornerRadius: 8
    property int badgeCount: 0
    signal clicked()

    readonly property color igBlue: "#0095F6"
    readonly property color igBlueHover: "#1877F2"
    readonly property color igSecondary: "#363636"
    readonly property color igSecondaryHover: "#454545"
    readonly property color igRed: "#FF3040"
    readonly property color ink: "#F5F5F5"

    implicitHeight: compact ? 32 : 34
    implicitWidth: compact
        ? Math.max(32, row.implicitWidth + 24)
        : Math.max(44, row.implicitWidth + 32)

    Rectangle {
        anchors.fill: parent
        radius: root.cornerRadius
        color: {
            if (root.primary || root.active)
                return mouse.pressed
                    ? Qt.darker(root.igBlue, 1.12)
                    : (mouse.containsMouse ? root.igBlueHover : root.igBlue)
            if (root.ghost)
                return mouse.containsMouse ? "#1A1A1A" : "transparent"
            if (root.danger)
                return mouse.containsMouse ? Qt.rgba(1.0, 0.19, 0.25, 0.18) : "transparent"
            return mouse.containsMouse ? root.igSecondaryHover : root.igSecondary
        }
        border.width: root.danger ? 1 : 0
        border.color: root.danger ? Qt.rgba(1.0, 0.19, 0.25, 0.35) : "transparent"
        Behavior on color { ColorAnimation { duration: 100 } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: ((root.iconName !== "" || root.iconText !== "") && root.text !== "") ? 6 : 0

        IgIcon {
            visible: root.iconName !== ""
            name: root.iconName
            size: root.compact ? 14 : 16
            tint: (root.primary || root.active)
                ? "#FFFFFF"
                : (root.danger ? "#FF6B77" : root.ink)
            anchors.verticalCenter: parent.verticalCenter
        }

        Label {
            visible: root.iconName === "" && root.iconText !== ""
            text: root.iconText
            font.family: "Adwaita Sans"
            font.pixelSize: root.compact ? 12 : 13
            color: (root.primary || root.active)
                ? "#FFFFFF"
                : (root.danger ? "#FF6B77" : root.ink)
            anchors.verticalCenter: parent.verticalCenter
        }

        Label {
            visible: root.text !== ""
            text: root.text
            font.family: "Adwaita Sans"
            font.pixelSize: root.compact ? 13 : 14
            font.weight: Font.DemiBold
            color: (root.primary || root.active)
                ? "#FFFFFF"
                : (root.danger ? "#FF6B77" : root.ink)
            anchors.verticalCenter: parent.verticalCenter
        }

        Rectangle {
            visible: root.badgeCount > 0
            anchors.verticalCenter: parent.verticalCenter
            height: 16
            width: Math.max(16, badgeLabel.implicitWidth + 8)
            radius: 8
            color: root.igRed

            Label {
                id: badgeLabel
                anchors.centerIn: parent
                text: root.badgeCount > 99 ? "99+" : String(root.badgeCount)
                font.family: "Adwaita Sans"
                font.pixelSize: 10
                font.weight: Font.Bold
                color: "#FFFFFF"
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
