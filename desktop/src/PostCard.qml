import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Authentic Instagram web single-column feed post on pure #000000 background.
Item {
    id: root
    required property var post
    property bool showOpenButton: true
    property bool showDivider: true
    signal openComments(string mediaId)
    signal openProfile(string username)
    signal openDetail(var postData)
    signal openReels(string mediaId)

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

    implicitHeight: cardCol.implicitHeight

    function formatCount(n) {
        return Number(n || 0).toLocaleString()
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

        // Post Header (avatar, bold username, location, more button)
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 12
            Layout.bottomMargin: 12
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            spacing: 12

            AvatarBadge {
                size: 38
                name: root.post.username || "?"
                imageUrl: root.post.profilePicUrl || ""
                showRing: true
                unseen: true
                ringWidth: 2.0
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openProfile(root.post.username || "")
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                RowLayout {
                    spacing: 5
                    Label {
                        text: root.post.username || ""
                        font.family: "Adwaita Sans"
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        color: "#F5F5F5"
                        elide: Text.ElideRight

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openProfile(root.post.username || "")
                        }
                    }

                    IgIcon {
                        visible: Boolean(root.post.isVerified)
                        name: "verified"
                        size: 13
                        tint: "#0095F6"
                    }

                    Label {
                        visible: root.activeMedia.mediaType === 2
                        text: "• " + qsTr("Watch in Reels")
                        font.family: "Adwaita Sans"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: reelJumpMouse.containsMouse ? "#E0F1FF" : "#0095F6"

                        MouseArea {
                            id: reelJumpMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openReels(String(root.post.id || ""))
                        }
                    }
                }

                Label {
                    Layout.fillWidth: true
                    visible: (root.post.location || "") !== ""
                    text: root.post.location || ""
                    font.family: "Adwaita Sans"
                    font.pixelSize: 12
                    color: "#F5F5F5"
                    opacity: 0.85
                    elide: Text.ElideRight
                }
            }

            Rectangle {
                visible: root.showOpenButton
                width: 30
                height: 30
                radius: 15
                color: dotsMouse.containsMouse ? "#1A1A1A" : "transparent"

                IgIcon {
                    anchors.centerIn: parent
                    name: "dots"
                    size: 18
                    tint: "#F5F5F5"
                }

                MouseArea {
                    id: dotsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openDetail(root.post)
                }
            }
        }

        // Edge-to-edge Media Frame (subtle 4px rounding + 1px #262626 border)
        Rectangle {
            id: mediaFrame
            Layout.fillWidth: true
            Layout.preferredHeight: 468
            radius: 4
            color: "#121212"
            border.width: 1
            border.color: "#262626"
            clip: true

            Image {
                id: postImage
                anchors.fill: parent
                source: root.activeMedia.imageUrl || ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                visible: !root.videoActive && status === Image.Ready
            }

            // Neutral placeholder when image is unavailable or loading offline.
            Column {
                anchors.centerIn: parent
                spacing: 8
                visible: !root.videoActive && postImage.status !== Image.Ready

                IgIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: root.activeMedia.mediaType === 2 ? "reels" : "camera"
                    size: 36
                    tint: "#525252"
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.activeMedia.mediaType === 2 ? qsTr("Video post") : qsTr("Photo")
                    font.family: "Adwaita Sans"
                    font.pixelSize: 12
                    color: "#737373"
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
                        color: "#F5F5F5"
                    }
                }
            }

            // Carousel counter pill
            Rectangle {
                visible: (root.post.carousel || []).length > 1
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 12
                height: 22
                width: carouselText.implicitWidth + 14
                radius: 11
                color: Qt.rgba(0, 0, 0, 0.72)

                Label {
                    id: carouselText
                    anchors.centerIn: parent
                    text: (root.carouselIndex + 1) + "/" + (root.post.carousel || []).length
                    font.family: "Adwaita Sans"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: "#FFFFFF"
                }
            }

            // Carousel prev/next buttons (Instagram style translucent white circle)
            Rectangle {
                visible: (root.post.carousel || []).length > 1 && root.carouselIndex > 0
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 28; height: 28; radius: 14
                color: Qt.rgba(1, 1, 1, 0.85)
                IgIcon {
                    anchors.centerIn: parent
                    name: "chevron_left"
                    size: 16
                    tint: "#000000"
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: --root.carouselIndex
                }
            }

            Rectangle {
                visible: (root.post.carousel || []).length > 1 && root.carouselIndex < (root.post.carousel || []).length - 1
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 28; height: 28; radius: 14
                color: Qt.rgba(1, 1, 1, 0.85)
                IgIcon {
                    anchors.centerIn: parent
                    name: "chevron_right"
                    size: 16
                    tint: "#000000"
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ++root.carouselIndex
                }
            }

            // Carousel dot indicator row
            Row {
                visible: (root.post.carousel || []).length > 1
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 5
                Repeater {
                    model: (root.post.carousel || []).length
                    Rectangle {
                        required property int index
                        width: 6; height: 6; radius: 3
                        color: index === root.carouselIndex
                            ? "#FFFFFF"
                            : Qt.rgba(1, 1, 1, 0.42)
                    }
                }
            }

            // Double-click heart pop
            IgIcon {
                anchors.centerIn: parent
                name: "heart_filled"
                size: 88
                tint: "#FFFFFF"
                scale: root.heartPopScale
                opacity: root.heartPopOpacity
            }

            ParallelAnimation {
                id: heartAnim
                NumberAnimation {
                    target: root; property: "heartPopScale"
                    from: 0.35; to: 1.18; duration: 220; easing.type: Easing.OutBack
                }
                SequentialAnimation {
                    NumberAnimation {
                        target: root; property: "heartPopOpacity"
                        from: 0.0; to: 0.94; duration: 100
                    }
                    PauseAnimation { duration: 260 }
                    NumberAnimation {
                        target: root; property: "heartPopOpacity"
                        to: 0.0; duration: 240
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                onDoubleClicked: root.triggerHeartPop()
            }
        }

        // Bare Instagram Icon Action Row
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 10
            Layout.bottomMargin: 6
            Layout.leftMargin: 2
            Layout.rightMargin: 2
            spacing: 14

            Item {
                width: 26; height: 26
                IgIcon {
                    anchors.centerIn: parent
                    name: root.post.hasLiked ? "heart_filled" : "heart"
                    size: 24
                    tint: root.post.hasLiked ? "#FF3040" : (likeMouse.containsMouse ? "#A8A8A8" : "#F5F5F5")
                }
                MouseArea {
                    id: likeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: backend.toggleLike(String(root.post.id))
                }
            }

            Item {
                width: 26; height: 26
                IgIcon {
                    anchors.centerIn: parent
                    name: "comment"
                    size: 23
                    tint: cmtMouse.containsMouse ? "#A8A8A8" : "#F5F5F5"
                }
                MouseArea {
                    id: cmtMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openComments(String(root.post.id))
                }
            }

            Item {
                visible: root.showOpenButton
                width: 26; height: 26
                IgIcon {
                    anchors.centerIn: parent
                    name: "messages"
                    size: 22
                    tint: shareMouse.containsMouse ? "#A8A8A8" : "#F5F5F5"
                }
                MouseArea {
                    id: shareMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openDetail(root.post)
                }
            }

            Item { Layout.fillWidth: true }

            Item {
                width: 26; height: 26
                IgIcon {
                    anchors.centerIn: parent
                    name: root.post.hasSaved ? "bookmark_filled" : "bookmark"
                    size: 23
                    tint: saveMouse.containsMouse ? "#A8A8A8" : "#F5F5F5"
                }
                MouseArea {
                    id: saveMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: backend.toggleSave(String(root.post.id))
                }
            }
        }

        // Likes count
        Label {
            Layout.fillWidth: true
            Layout.leftMargin: 2
            Layout.rightMargin: 2
            Layout.bottomMargin: 6
            text: qsTr("%1 likes").arg(root.formatCount(root.post.likeCount))
            font.family: "Adwaita Sans"
            font.pixelSize: 14
            font.weight: Font.DemiBold
            color: "#F5F5F5"
        }

        // Inline bold username + caption
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: 2
            Layout.rightMargin: 2
            Layout.bottomMargin: 6
            visible: (root.post.caption || "") !== ""
            textFormat: Text.StyledText
            text: "<b>" + (root.post.username || "").replace(/</g, "&lt;") + "</b> "
                  + (root.post.caption || "").replace(/</g, "&lt;")
            font.family: "Adwaita Sans"
            font.pixelSize: 14
            color: "#F5F5F5"
            wrapMode: Text.Wrap
        }

        // View all comments link
        Label {
            Layout.leftMargin: 2
            Layout.bottomMargin: 16
            visible: Number(root.post.commentCount || 0) > 0
            text: qsTr("View all %1 comments").arg(root.formatCount(root.post.commentCount))
            font.family: "Adwaita Sans"
            font.pixelSize: 14
            color: "#A8A8A8"

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.openComments(String(root.post.id))
            }
        }

        Item {
            visible: Number(root.post.commentCount || 0) === 0
            Layout.preferredHeight: 10
        }

        // Instagram bottom hairline divider
        Rectangle {
            visible: root.showDivider
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: "#262626"
        }
    }
}
