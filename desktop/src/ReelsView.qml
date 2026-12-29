import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Vertical Instagram Reels player on pure #000000 with snap paging and bare side icon rail.
Item {
    id: root
    property bool active: false
    property bool muted: true
    signal openComments(string mediaId)
    signal openProfile(string username)

    readonly property int currentIndex: reelsList.currentIndex
    readonly property int count: backend.reels ? backend.reels.length : 0

    function formatCount(n) {
        const v = Number(n || 0)
        if (v >= 1000000) return (v / 1000000).toFixed(1) + "M"
        if (v >= 1000) return (v / 1000).toFixed(1) + "K"
        return String(v)
    }

    function nextReel() {
        if (reelsList.currentIndex < root.count - 1)
            reelsList.incrementCurrentIndex()
        else if (backend.reelsHasMore && !backend.reelsLoading)
            backend.loadReels(true)
    }

    function prevReel() {
        if (reelsList.currentIndex > 0)
            reelsList.decrementCurrentIndex()
    }

    function focusReel(mediaId) {
        const list = backend.reels || []
        for (let i = 0; i < list.length; ++i) {
            if (String(list[i].id || "") === String(mediaId)) {
                reelsList.currentIndex = i
                return
            }
        }
    }

    ListView {
        id: reelsList
        objectName: "reelsList"
        anchors.fill: parent
        anchors.topMargin: 16
        anchors.bottomMargin: 16
        clip: true
        orientation: ListView.Vertical
        snapMode: ListView.SnapOneItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlightMoveDuration: 260
        model: backend.reels

        onCurrentIndexChanged: {
            if (backend.reelsHasMore && !backend.reelsLoading && currentIndex >= root.count - 2)
                backend.loadReels(true)
        }

        delegate: Item {
            id: reelPage
            required property var modelData
            required property int index
            width: reelsList.width
            height: reelsList.height

            readonly property bool isCurrent: root.active && ListView.isCurrentItem
            property bool paused: false
            property real heartPopScale: 0.0
            property real heartPopOpacity: 0.0

            readonly property real cardHeight: Math.min(height - 16, 720)
            readonly property real cardWidth: Math.min(width - 140, Math.round(cardHeight * 0.5625))

            RowLayout {
                anchors.centerIn: parent
                spacing: 16

                // 9:16 Reel Video Stage
                Rectangle {
                    id: reelFrame
                    Layout.preferredWidth: Math.max(300, reelPage.cardWidth)
                    Layout.preferredHeight: Math.max(460, reelPage.cardHeight)
                    radius: 8
                    color: "#121212"
                    border.width: 1
                    border.color: "#262626"
                    clip: true

                    Image {
                        id: coverImg
                        anchors.fill: parent
                        source: reelPage.modelData.imageUrl || ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        visible: status === Image.Ready
                    }

                    // Placeholder / paused indicator
                    Column {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -20
                        spacing: 12
                        visible: !videoLoader.active || reelPage.paused

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 64; height: 64; radius: 32
                            color: Qt.rgba(0, 0, 0, 0.55)
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, 0.25)

                            IgIcon {
                                anchors.centerIn: parent
                                anchors.horizontalCenterOffset: 2
                                name: "play"
                                size: 26
                                tint: "#FFFFFF"
                            }
                        }

                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: (reelPage.modelData.videoUrl || "") !== ""
                                ? (reelPage.paused ? qsTr("Paused") : qsTr("Tap to play Reel"))
                                : qsTr("Video post")
                            font.family: "Adwaita Sans"
                            font.pixelSize: 12
                            color: "#A8A8A8"
                        }
                    }

                    // Lazy QtMultimedia playback (only loads when active and not offscreen)
                    Loader {
                        id: videoLoader
                        anchors.fill: parent
                        active: reelPage.isCurrent && !reelPage.paused
                                && (reelPage.modelData.videoUrl || "") !== ""
                                && Qt.platform.pluginName !== "offscreen"
                        sourceComponent: videoComponent
                    }

                    Component {
                        id: videoComponent
                        Item {
                            id: videoHost
                            anchors.fill: parent
                            property var playerObj: null
                            readonly property bool globalMuted: root.muted

                            onGlobalMutedChanged: {
                                if (playerObj)
                                    playerObj.muted = globalMuted
                            }

                            Component.onCompleted: {
                                const safeUrl = String(reelPage.modelData.videoUrl || "").replace(/"/g, "")
                                const qml = 'import QtMultimedia\n'
                                    + 'Video {\n'
                                    + '    anchors.fill: parent\n'
                                    + '    source: "' + safeUrl + '"\n'
                                    + '    fillMode: VideoOutput.PreserveAspectCrop\n'
                                    + '    loops: MediaPlayer.Infinite\n'
                                    + '    muted: ' + (root.muted ? 'true' : 'false') + '\n'
                                    + '    autoPlay: true\n'
                                    + '}'
                                try {
                                    playerObj = Qt.createQmlObject(qml, videoHost, "reelVideo")
                                } catch (e) {}
                            }
                        }
                    }

                    // Top-right mute button (Instagram Reels style)
                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 12
                        width: 32; height: 32; radius: 16
                        color: Qt.rgba(0, 0, 0, 0.55)
                        z: 3

                        IgIcon {
                            anchors.centerIn: parent
                            name: root.muted ? "volume_off" : "volume_on"
                            size: 16
                            tint: "#FFFFFF"
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.muted = !root.muted
                        }
                    }

                    // Bottom gradient scrim + creator info + caption + audio
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 200
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "transparent" }
                            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.88) }
                        }
                    }

                    ColumnLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 16
                        spacing: 8

                        Item {
                            Layout.fillWidth: true
                            implicitHeight: creatorRow.implicitHeight

                            RowLayout {
                                id: creatorRow
                                anchors.left: parent.left
                                anchors.right: parent.right
                                spacing: 10

                                AvatarBadge {
                                    size: 34
                                    showRing: false
                                    name: reelPage.modelData.username || "?"
                                    imageUrl: reelPage.modelData.profilePicUrl || ""
                                }

                                Label {
                                    text: reelPage.modelData.username || ""
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                    color: "#FFFFFF"
                                }

                                Item { Layout.fillWidth: true }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openProfile(String(reelPage.modelData.username || ""))
                            }
                        }

                        Label {
                            Layout.fillWidth: true
                            visible: (reelPage.modelData.caption || "") !== ""
                            text: reelPage.modelData.caption || ""
                            font.family: "Adwaita Sans"
                            font.pixelSize: 13
                            color: "#F5F5F5"
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        Label {
                            Layout.fillWidth: true
                            visible: (reelPage.modelData.audioTitle || "") !== ""
                            text: "♪  " + (reelPage.modelData.audioTitle || "")
                            font.family: "Adwaita Sans"
                            font.pixelSize: 12
                            color: "#E5E5E5"
                            elide: Text.ElideRight
                        }
                    }

                    // Double-click heart pop
                    IgIcon {
                        anchors.centerIn: parent
                        name: "heart_filled"
                        size: 92
                        tint: "#FF3040"
                        scale: reelPage.heartPopScale
                        opacity: reelPage.heartPopOpacity
                    }

                    ParallelAnimation {
                        id: heartAnim
                        NumberAnimation {
                            target: reelPage; property: "heartPopScale"
                            from: 0.3; to: 1.25; duration: 240; easing.type: Easing.OutBack
                        }
                        SequentialAnimation {
                            NumberAnimation {
                                target: reelPage; property: "heartPopOpacity"
                                from: 0.0; to: 0.95; duration: 120
                            }
                            PauseAnimation { duration: 260 }
                            NumberAnimation {
                                target: reelPage; property: "heartPopOpacity"
                                to: 0.0; duration: 260
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: reelPage.paused = !reelPage.paused
                        onDoubleClicked: {
                            heartAnim.restart()
                            if (!reelPage.modelData.hasLiked)
                                backend.toggleLike(String(reelPage.modelData.id))
                        }
                    }
                }

                // Right-side bare vertical Instagram Reels action rail
                ColumnLayout {
                    Layout.alignment: Qt.AlignBottom
                    Layout.bottomMargin: 8
                    spacing: 20

                    Column {
                        spacing: 4
                        Layout.alignment: Qt.AlignHCenter
                        IgIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            name: reelPage.modelData.hasLiked ? "heart_filled" : "heart"
                            size: 26
                            tint: reelPage.modelData.hasLiked ? "#FF3040" : "#F5F5F5"
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -6
                                cursorShape: Qt.PointingHandCursor
                                onClicked: backend.toggleLike(String(reelPage.modelData.id))
                            }
                        }
                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.formatCount(reelPage.modelData.likeCount)
                            font.family: "Adwaita Sans"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: "#F5F5F5"
                        }
                    }

                    Column {
                        spacing: 4
                        Layout.alignment: Qt.AlignHCenter
                        IgIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            name: "comment"
                            size: 25
                            tint: "#F5F5F5"
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -6
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openComments(String(reelPage.modelData.id))
                            }
                        }
                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.formatCount(reelPage.modelData.commentCount)
                            font.family: "Adwaita Sans"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: "#F5F5F5"
                        }
                    }

                    IgIcon {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 24
                        name: reelPage.modelData.hasSaved ? "bookmark_filled" : "bookmark"
                        size: 24
                        tint: "#F5F5F5"
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: backend.toggleSave(String(reelPage.modelData.id))
                        }
                    }

                    IgIcon {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        name: "chevron_up"
                        size: 22
                        tint: reelsList.currentIndex > 0 ? "#F5F5F5" : "#4A4A4A"
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.prevReel()
                        }
                    }

                    IgIcon {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        name: "chevron_down"
                        size: 22
                        tint: (reelsList.currentIndex < root.count - 1 || backend.reelsHasMore) ? "#F5F5F5" : "#4A4A4A"
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.nextReel()
                        }
                    }
                }
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: 12
            visible: root.count === 0

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: backend.reelsLoading ? qsTr("Loading reels...") : qsTr("No reels available yet.")
                font.family: "Adwaita Sans"
                font.pixelSize: 14
                color: "#A8A8A8"
            }

            GlassButton {
                anchors.horizontalCenter: parent.horizontalCenter
                compact: true
                text: qsTr("Refresh")
                onClicked: backend.loadReels(false)
            }
        }
    }
}
