import QtQuick
import QtQuick.Controls
import Instagram 1.0

// Circular avatar with authentic Instagram story gradient ring and anti-aliased CircleImage.
Item {
    id: root
    property string imageUrl: ""
    property string name: "?"
    property real size: 42
    property bool showRing: false
    property bool unseen: true
    property real ringWidth: size >= 60 ? 2.5 : 2.0

    width: size
    height: size
    implicitWidth: size
    implicitHeight: size

    readonly property real innerSize: root.showRing ? Math.max(16, root.size - Math.max(8, root.ringWidth * 4)) : root.size

    readonly property color fallbackTint: {
        let hash = 0
        for (let i = 0; i < name.length; ++i)
            hash = ((hash << 5) - hash) + name.charCodeAt(i)
        const palette = ["#2E3440", "#3B4252", "#434C5E", "#4C566A", "#374151", "#3F3F46"]
        return palette[Math.abs(hash) % palette.length]
    }

    // Authentic Instagram gradient ring (static SVG resource for zero-warning crisp sweep).
    Image {
        visible: root.showRing && root.unseen
        anchors.fill: parent
        sourceSize: Qt.size(Math.round(root.size * 2), Math.round(root.size * 2))
        source: "qrc:/story-ring.svg"
        smooth: true
    }

    // Seen muted ring
    Rectangle {
        visible: root.showRing && !root.unseen
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: Math.max(1.5, root.ringWidth - 0.5)
        border.color: "#363636"
    }

    // Monogram circle fallback (visible while loading or when URL is empty)
    Rectangle {
        id: circle
        anchors.centerIn: parent
        width: root.innerSize
        height: root.innerSize
        radius: width / 2
        color: root.fallbackTint
        border.width: root.showRing ? 0 : 1
        border.color: "#262626"
        visible: !photo.ready

        Label {
            anchors.centerIn: parent
            text: root.name.length > 0 ? root.name.charAt(0).toUpperCase() : "?"
            font.family: "Adwaita Sans"
            font.pixelSize: Math.max(11, Math.round(circle.width * 0.42))
            font.weight: Font.DemiBold
            color: "#F5F5F5"
        }
    }

    // Crisp anti-aliased circular photo (works on all GPU, software, and offscreen backends)
    CircleImage {
        id: photo
        anchors.centerIn: parent
        width: root.innerSize
        height: root.innerSize
        source: root.imageUrl
        visible: ready
    }
}
