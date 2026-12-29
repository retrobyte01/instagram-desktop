import QtQuick
import QtQuick.Controls

// Circular avatar with authentic Instagram story gradient ring and dark inner gap.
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

    readonly property color fallbackTint: {
        let hash = 0
        for (let i = 0; i < name.length; ++i)
            hash = ((hash << 5) - hash) + name.charCodeAt(i)
        const palette = ["#2E3440", "#3B4252", "#434C5E", "#4C566A", "#374151", "#3F3F46"]
        return palette[Math.abs(hash) % palette.length]
    }

    // Authentic Instagram gradient ring (SVG for crisp diagonal sweep).
    Image {
        visible: root.showRing && root.unseen
        anchors.fill: parent
        sourceSize: Qt.size(Math.round(root.size * 2), Math.round(root.size * 2))
        source: "data:image/svg+xml;utf8,"
            + '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
            + '<defs><linearGradient id="r" x1="10%" y1="95%" x2="90%" y2="5%">'
            + '<stop offset="0%" stop-color="%23FEDA75"/>'
            + '<stop offset="25%" stop-color="%23FA7E1E"/>'
            + '<stop offset="50%" stop-color="%23D62976"/>'
            + '<stop offset="75%" stop-color="%23962FBF"/>'
            + '<stop offset="100%" stop-color="%234F5BD5"/>'
            + '</linearGradient></defs>'
            + '<circle cx="50" cy="50" r="47" fill="none" stroke="url(%23r)" stroke-width="5.2"/>'
            + '</svg>'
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

    Rectangle {
        id: circle
        anchors.centerIn: parent
        width: root.showRing ? Math.max(16, root.size - Math.max(8, root.ringWidth * 4)) : root.size
        height: width
        radius: width / 2
        color: root.fallbackTint
        border.width: root.showRing ? 0 : 1
        border.color: "#262626"
        clip: true

        Label {
            anchors.centerIn: parent
            text: root.name.length > 0 ? root.name.charAt(0).toUpperCase() : "?"
            font.family: "Adwaita Sans"
            font.pixelSize: Math.max(11, Math.round(circle.width * 0.42))
            font.weight: Font.DemiBold
            color: "#F5F5F5"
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
