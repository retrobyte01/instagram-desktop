import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SurfaceCard {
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

    cornerRadius: 20
    surfaceOpacity: 0.72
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
            Layout.margins: 14
            Layout.bottomMargin: 10
            spacing: 11

            AvatarBadge {
                size: 36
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
                    font.family: "Adwaita Sans"
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: "#F5EFE6"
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
                    font.family: "Adwaita Sans"
                    font.pixelSize: 11
                    color: "#A59A90"
                    elide: Text.ElideRight
                }
            }

            Rectangle {
                visible: root.activeMedia.mediaType === 2
                height: 22
                width: typeTag.implicitWidth + 14
                radius: 11
                color: Qt.rgba(0.85, 0.47, 0.34, 0.22)
                border.width: 1
                border.color: Qt.rgba(0.85, 0.47, 0.34, 0.48)
                Label {
                    id: typeTag
                    anchors.centerIn: parent
                    text: qsTr("Reel")
                    font.family: "Adwaita Sans"
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    color: "#F0A88E"
                }
            }

            GlassButton {
                visible: root.showOpenButton
                compact: true
                iconText: "↗"
                cornerRadius: 17
                onClicked: root.openDetail(root.post)
            }
        }

        // Media stage
        Rectangle {
            id: mediaFrame
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.preferredHeight: 370
            radius: 14
            clip: true

            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: "#2A221E" }
                GradientStop { position: 0.55; color: "#362721" }
                GradientStop { position: 1.0; color: "#1A1614" }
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

            // Warm placeholder when image URL is unavailable or loading offline.
            Column {
                anchors.centerIn: parent
                spacing: 8
                visible: !root.videoActive && postImage.status !== Image.Ready

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 48
                    height: 48
                    radius: 24
                    color: Qt.rgba(0.85, 0.47, 0.34, 0.16)
                    border.width: 1
                    border.color: Qt.rgba(0.85, 0.47, 0.34, 0.34)
                    Label {
                        anchors.centerIn: parent
                        text: root.activeMedia.mediaType === 2 ? "▶" : "◈"
                        font.pixelSize: 20
                        color: "#E39B81"
                    }
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.activeMedia.mediaType === 2 ? qsTr("Video post") : qsTr("Photo")
                    font.family: "Adwaita Sans"
                    font.pixelSize: 12
                    color: "#B9AEA4"
                }
            }

            // Lazy video loader
            Loader {
                anchors.fill: parent
                active: root.videoActive && (root.activeMedia.videoUrl || "") !== ""
                sourceComponent: Item {
                    anchors.fill: parent
                    Label {
                        anchors.centerIn: parent
                        text: qsTr("Video playback active")
                        color: "#F5EFE6"
                    }
                }
            }

            // Bottom subtle vignette for legibility
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 70
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 1.0; color: Qt.rgba(0.08, 0.07, 0.06, 0.45) }
                }
            }

            // Carousel indicator pill
            Rectangle {
                visible: (root.post.carousel || []).length > 1
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 10
                height: 24
                width: carouselText.implicitWidth + 16
                radius: 12
                color: Qt.rgba(0.09, 0.08, 0.07, 0.72)
                border.width: 1
                border.color: Qt.rgba(0.96, 0.94, 0.90, 0.18)
                Label {
                    id: carouselText
                    anchors.centerIn: parent
                    text: (root.carouselIndex + 1) + "/" + (root.post.carousel || []).length
                    font.family: "Adwaita Sans"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: "#F5EFE6"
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
                font.pixelSize: 82
                color: theme.accent
                scale: root.heartPopScale
                opacity: root.heartPopOpacity
            }

            ParallelAnimation {
                id: heartAnim
                NumberAnimation {
                    target: root; property: "heartPopScale"
                    from: 0.3; to: 1.24; duration: 240; easing.type: Easing.OutBack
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
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            Layout.topMargin: 11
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
                iconText: "◉"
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
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.bottomMargin: 14
            visible: (root.post.caption || "") !== ""
            text: "@" + (root.post.username || "") + "  " + (root.post.caption || "")
            font.family: "Adwaita Sans"
            font.pixelSize: 13
            color: "#ECE5DC"
            wrapMode: Text.Wrap
        }
    }
}
