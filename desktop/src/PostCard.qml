import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

LiquidGlass {
    id: root
    required property var post
    property bool showOpenButton: true
    signal openComments(string mediaId)
    signal openProfile(string username)
    signal openDetail(var postData)

    property int carouselIndex: 0
    property bool videoActive: false
    property real heartPopScale: 0.0
    property real heartPopOpacity: 0.0

    readonly property var activeMedia: {
        const list = post.carousel || []
        if (list.length > 0 && carouselIndex < list.length)
            return list[carouselIndex]
        return {
            mediaType: post.mediaType || 1,
            imageUrl: post.imageUrl || "",
            videoUrl: post.videoUrl || ""
        }
    }

    cornerRadius: 24
    contentMargin: 0
    implicitHeight: cardCol.implicitHeight

    function formatCount(n) {
        const num = Number(n || 0)
        if (num >= 1000000) return (num / 1000000).toFixed(1) + "M"
        if (num >= 1000) return (num / 1000).toFixed(1) + "K"
        return String(num)
    }

    function triggerHeartPop() {
        heartAnim.restart()
        if (!post.hasLiked)
            backend.toggleLike(String(post.id))
    }

    ColumnLayout {
        id: cardCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 0

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 16
            Layout.bottomMargin: 12
            spacing: 12

            AvatarBadge {
                size: 38
                name: root.post.username || "?"
                imageUrl: root.post.profilePicUrl || ""
                showRing: true
                unseen: true
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openProfile(root.post.username || "")
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Label {
                    Layout.fillWidth: true
                    text: "@" + (root.post.username || "")
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: theme.foreground
                    elide: Text.ElideRight

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openProfile(root.post.username || "")
                    }
                }

                Label {
                    Layout.fillWidth: true
                    visible: (root.post.location || "") !== ""
                    text: root.post.location || ""
                    font.pixelSize: 11
                    color: theme.colors.muted || Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.65)
                    elide: Text.ElideRight
                }
            }

            GlassButton {
                visible: root.showOpenButton
                compact: true
                iconText: "↗"
                cornerRadius: 12
                onClicked: root.openDetail(root.post)
            }
        }

        // Media stage
        Rectangle {
            id: mediaFrame
            Layout.fillWidth: true
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            Layout.preferredHeight: 380
            radius: 18
            clip: true

            // Atmospheric gradient backing while images load or when offline.
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: theme.light ? "#E2E8F0" : "#1F2233" }
                GradientStop { position: 0.5; color: theme.light ? "#FCE7F3" : "#2D1E36" }
                GradientStop { position: 1.0; color: theme.light ? "#DBEAFE" : "#172033" }
            }

            Image {
                id: postImage
                anchors.fill: parent
                source: root.activeMedia.imageUrl || ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                visible: !root.videoActive && status === Image.Ready
            }

            // Clean placeholder shown when media URL is unavailable or loading offline.
            Column {
                anchors.centerIn: parent
                spacing: 8
                visible: !root.videoActive && postImage.status !== Image.Ready

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.activeMedia.mediaType === 2 ? "▶" : "◈"
                    font.pixelSize: 34
                    color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.45)
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.activeMedia.mediaType === 2 ? qsTr("Video post") : qsTr("Photo")
                    font.pixelSize: 12
                    color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.55)
                }
            }

            // Lazy video loader (keeps startup instant without probing GPU decoders).
            Loader {
                anchors.fill: parent
                active: root.videoActive && (root.activeMedia.videoUrl || "") !== ""
                sourceComponent: Item {
                    anchors.fill: parent
                    Label {
                        anchors.centerIn: parent
                        text: qsTr("Video playback active")
                        color: "white"
                    }
                }
            }

            // Video badge
            Rectangle {
                visible: root.activeMedia.mediaType === 2 && !root.videoActive
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 12
                height: 26
                width: videoPill.implicitWidth + 16
                radius: 13
                color: Qt.rgba(0, 0, 0, 0.55)
                Label {
                    id: videoPill
                    anchors.centerIn: parent
                    text: "▶ " + qsTr("Reel")
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: "white"
                }
            }

            // Carousel indicator pill
            Rectangle {
                visible: (root.post.carousel || []).length > 1
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 12
                height: 26
                width: carouselText.implicitWidth + 16
                radius: 13
                color: Qt.rgba(0, 0, 0, 0.55)
                Label {
                    id: carouselText
                    anchors.centerIn: parent
                    text: (root.carouselIndex + 1) + "/" + (root.post.carousel || []).length
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: "white"
                }
            }

            // Carousel arrows
            GlassButton {
                visible: (root.post.carousel || []).length > 1 && root.carouselIndex > 0
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                compact: true
                iconText: "‹"
                cornerRadius: 17
                onClicked: --root.carouselIndex
            }
            GlassButton {
                visible: (root.post.carousel || []).length > 1 && root.carouselIndex < (root.post.carousel || []).length - 1
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                compact: true
                iconText: "›"
                cornerRadius: 17
                onClicked: ++root.carouselIndex
            }

            // Double-click heart pop
            Label {
                anchors.centerIn: parent
                text: "♥"
                font.pixelSize: 84
                color: "#FF3B5C"
                scale: root.heartPopScale
                opacity: root.heartPopOpacity
            }

            ParallelAnimation {
                id: heartAnim
                NumberAnimation {
                    target: root; property: "heartPopScale"
                    from: 0.3; to: 1.25; duration: 240; easing.type: Easing.OutBack
                }
                SequentialAnimation {
                    NumberAnimation {
                        target: root; property: "heartPopOpacity"
                        from: 0.0; to: 0.95; duration: 120
                    }
                    PauseAnimation { duration: 260 }
                    NumberAnimation {
                        target: root; property: "heartPopOpacity"
                        to: 0.0; duration: 260
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                onDoubleClicked: root.triggerHeartPop()
            }
        }

        // Action row
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.topMargin: 12
            Layout.bottomMargin: 8
            spacing: 8

            GlassButton {
                compact: true
                iconText: root.post.hasLiked ? "♥" : "♡"
                text: root.formatCount(root.post.likeCount)
                active: Boolean(root.post.hasLiked)
                onClicked: backend.toggleLike(String(root.post.id))
            }

            GlassButton {
                compact: true
                iconText: "💬"
                text: root.formatCount(root.post.commentCount)
                onClicked: root.openComments(String(root.post.id))
            }

            Item { Layout.fillWidth: true }

            GlassButton {
                compact: true
                iconText: root.post.hasSaved ? "★" : "☆"
                text: root.post.hasSaved ? qsTr("Saved") : qsTr("Save")
                active: Boolean(root.post.hasSaved)
                onClicked: backend.toggleSave(String(root.post.id))
            }
        }

        // Caption
        Label {
            Layout.fillWidth: true
            Layout.leftMargin: 18
            Layout.rightMargin: 18
            Layout.bottomMargin: 16
            visible: (root.post.caption || "") !== ""
            text: "@" + (root.post.username || "") + "  " + (root.post.caption || "")
            font.pixelSize: 13
            color: theme.foreground
            wrapMode: Text.Wrap
        }
    }
}
