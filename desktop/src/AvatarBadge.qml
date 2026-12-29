import QtQuick
import QtQuick.Controls

// Circular avatar with optional Instagram story ring and clean monogram fallback.
Item {
    id: root
    property string imageUrl: ""
    property string name: "?"
    property real size: 42
    property bool showRing: false
    property bool unseen: true

    width: size
    height: size

    readonly property color fallbackTint: {
        let hash = 0
        for (let i = 0; i < name.length; ++i)
            hash = ((hash << 5) - hash) + name.charCodeAt(i)
        const palette = ["#E1306C", "#833AB4", "#405DE6", "#F56040", "#00A8E8", "#10B981"]
        return palette[Math.abs(hash) % palette.length]
    }

    Rectangle {
        visible: root.showRing
        anchors.fill: parent
        radius: width / 2
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop {
                position: 0.0
                color: root.unseen ? "#FEDA75" : (theme.light ? "#CBD5E1" : "#3F4354")
            }
            GradientStop {
                position: 0.5
                color: root.unseen ? "#D62976" : (theme.light ? "#CBD5E1" : "#3F4354")
            }
            GradientStop {
                position: 1.0
                color: root.unseen ? "#4F5BD5" : (theme.light ? "#CBD5E1" : "#3F4354")
            }
        }
    }

    Rectangle {
        id: circle
        anchors.centerIn: parent
        width: root.showRing ? root.size - 6 : root.size
        height: width
        radius: width / 2
        color: root.fallbackTint
        border.width: root.showRing ? 2 : 1
        border.color: root.showRing
            ? (theme.light ? "#F7F8FC" : "#12131A")
            : Qt.rgba(1, 1, 1, theme.light ? 0.65 : 0.20)
        clip: true

        Label {
            anchors.centerIn: parent
            text: root.name.length > 0 ? root.name.charAt(0).toUpperCase() : "?"
            font.pixelSize: Math.max(12, Math.round(circle.width * 0.42))
            font.weight: Font.Bold
            color: "white"
            visible: avatarImg.status !== Image.Ready
        }

        Image {
            id: avatarImg
            anchors.fill: parent
            source: root.imageUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            visible: status === Image.Ready
        }
    }
}
