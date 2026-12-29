import QtQuick
import QtQuick.Controls

// Circular avatar with warm terracotta/amber story ring and crisp monogram fallback.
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
        const palette = ["#C86A4B", "#A65D4E", "#7C6354", "#8D6B4A", "#5F6F65", "#6B5B6E"]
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
                color: root.unseen ? "#F2A679" : "#443D38"
            }
            GradientStop {
                position: 0.5
                color: root.unseen ? "#D97757" : "#443D38"
            }
            GradientStop {
                position: 1.0
                color: root.unseen ? "#A45339" : "#38322D"
            }
        }
    }

    Rectangle {
        id: circle
        anchors.centerIn: parent
        width: root.showRing ? root.size - 5 : root.size
        height: width
        radius: width / 2
        color: root.fallbackTint
        border.width: root.showRing ? 2 : 1
        border.color: root.showRing
            ? "#161311"
            : Qt.rgba(0.96, 0.94, 0.90, 0.22)
        clip: true

        Label {
            anchors.centerIn: parent
            text: root.name.length > 0 ? root.name.charAt(0).toUpperCase() : "?"
            font.family: "Adwaita Sans"
            font.pixelSize: Math.max(11, Math.round(circle.width * 0.42))
            font.weight: Font.Bold
            color: "#F8F3EC"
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
