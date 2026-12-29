import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: 1280
    height: 820
    minimumWidth: 880
    minimumHeight: 600
    visible: true
    title: qsTr("Instagram")
    color: "#000000"

    Material.theme: Material.Dark
    Material.accent: "#0095F6"
    Material.background: "#000000"
    Material.foreground: "#F5F5F5"

    readonly property bool rightToLeft: Qt.application.layoutDirection === Qt.RightToLeft
    readonly property bool wideSidebar: win.width >= 1180 && !win.showSearchDrawer
    readonly property int sidebarWidth: wideSidebar ? 244 : 72

    // 0: Home (Feed + Stories tray), 1: Reels, 2: Messages, 3: Saved, 4: Profile
    property int tab: 0
    property int profileSubTab: 0
    property bool showSearchDrawer: false
    property bool showHelp: false
    property bool showSettings: false
    property bool storyOverlayOpen: false
    property bool showPassword: false
    property bool useSmsOtp: false
    property string replyToId: ""
    property string replyToPreview: ""
    property string editingMessageId: ""
    property var detailPost: null

    readonly property bool typing: activeFocusItem instanceof TextInput
        || activeFocusItem instanceof TextEdit
        || commentsPopup.opened
        || detailPopup.opened
        || showSettings
        || showSearchDrawer

    function formatNumber(n) {
        const v = Number(n || 0)
        if (v >= 1000000) return (v / 1000000).toFixed(1) + "M"
        if (v >= 1000) return (v / 1000).toFixed(1) + "K"
        return String(v)
    }

    function openProfileView(username) {
        win.showSearchDrawer = false
        win.profileSubTab = 0
        win.tab = 4
        backend.loadProfile(username)
    }

    function openCommentsSheet(mediaId) {
        backend.loadComments(mediaId)
        commentsPopup.open()
    }

    function openDetailSheet(postData) {
        win.detailPost = postData
        detailPopup.open()
    }

    function openStoriesFor(userId) {
        backend.openUserStories(userId)
        win.storyOverlayOpen = true
    }

    function openReelInViewer(mediaId) {
        win.showSearchDrawer = false
        win.tab = 1
        if (backend.reels.length === 0)
            backend.loadReels(false)
        if (mediaId !== "")
            Qt.callLater(function() { reelsView.focusReel(mediaId) })
    }

    // Keyboard shortcuts
    Shortcut { sequence: "1"; enabled: !win.typing && backend.authenticated; onActivated: { win.showSearchDrawer = false; win.tab = 0 } }
    Shortcut { sequence: "2"; enabled: !win.typing && backend.authenticated; onActivated: { win.showSearchDrawer = false; win.tab = 1; if (backend.reels.length === 0) backend.loadReels(false) } }
    Shortcut { sequence: "3"; enabled: !win.typing && backend.authenticated; onActivated: { win.showSearchDrawer = false; win.tab = 2 } }
    Shortcut { sequence: "4"; enabled: !win.typing && backend.authenticated; onActivated: { win.showSearchDrawer = false; win.tab = 3; backend.loadSaved() } }
    Shortcut { sequence: "5"; enabled: !win.typing && backend.authenticated; onActivated: { win.showSearchDrawer = false; win.tab = 4; backend.loadProfile("") } }
    Shortcut { sequence: "Up"; enabled: !win.typing && backend.authenticated && win.tab === 1 && !win.storyOverlayOpen; onActivated: reelsView.prevReel() }
    Shortcut { sequence: "Down"; enabled: !win.typing && backend.authenticated && win.tab === 1 && !win.storyOverlayOpen; onActivated: reelsView.nextReel() }
    Shortcut { sequence: "R"; enabled: !win.typing && backend.authenticated; onActivated: backend.refreshAll() }
    Shortcut { sequence: "?"; enabled: !win.typing; onActivated: win.showHelp = !win.showHelp }
    Shortcut { sequence: "Left"; enabled: win.storyOverlayOpen; onActivated: storyOverlay.prev() }
    Shortcut { sequence: "Right"; enabled: win.storyOverlayOpen; onActivated: storyOverlay.next() }
    Shortcut {
        sequence: "Escape"
        onActivated: {
            if (win.storyOverlayOpen) {
                win.storyOverlayOpen = false
                backend.closeStories()
            } else if (win.showSearchDrawer) {
                win.showSearchDrawer = false
            } else if (win.showSettings) {
                win.showSettings = false
            } else if (win.showHelp) {
                win.showHelp = false
            } else if (win.editingMessageId !== "" || win.replyToId !== "") {
                win.editingMessageId = ""
                win.replyToId = ""
                win.replyToPreview = ""
            }
        }
    }
    Shortcut { sequence: "Q"; enabled: !win.typing; onActivated: Qt.quit() }

    // Mirrored root for RTL languages.
    Item {
        anchors.fill: parent
        LayoutMirroring.enabled: win.rightToLeft
        LayoutMirroring.childrenInherit: true

        // =====================================================================
        // LOGIN / 2FA VIEW (AUTHENTIC INSTAGRAM DARK LOGIN CARD)
        // =====================================================================
        Item {
            anchors.fill: parent
            visible: !backend.authenticated

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 12
                width: Math.min(parent.width - 32, 350)

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: loginCol.implicitHeight + 64
                    color: "#000000"
                    border.width: 1
                    border.color: "#262626"
                    radius: 2

                    ColumnLayout {
                        id: loginCol
                        anchors.fill: parent
                        anchors.margins: 32
                        spacing: 14

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.bottomMargin: 8
                            spacing: 10

                            Image {
                                source: "qrc:/instagram-desktop.svg"
                                sourceSize: Qt.size(36, 36)
                                Layout.preferredWidth: 36
                                Layout.preferredHeight: 36
                            }

                            Label {
                                text: "Instagram"
                                font.family: "Adwaita Sans"
                                font.pixelSize: 28
                                font.weight: Font.Bold
                                font.letterSpacing: -0.6
                                color: "#F5F5F5"
                            }
                        }

                        Rectangle {
                            visible: backend.authError !== ""
                            Layout.fillWidth: true
                            Layout.preferredHeight: errLabel.implicitHeight + 16
                            radius: 4
                            color: Qt.rgba(1.0, 0.19, 0.25, 0.12)
                            border.width: 1
                            border.color: Qt.rgba(1.0, 0.19, 0.25, 0.45)

                            Label {
                                id: errLabel
                                anchors.fill: parent
                                anchors.margins: 8
                                text: backend.authError
                                font.family: "Adwaita Sans"
                                font.pixelSize: 12
                                color: "#FF6B77"
                                wrapMode: Text.Wrap
                            }
                        }

                        ColumnLayout {
                            visible: !backend.needsVerification
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                color: "#121212"
                                border.width: 1
                                border.color: "#363636"
                                radius: 3

                                TextInput {
                                    id: usernameField
                                    objectName: "usernameField"
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: "#F5F5F5"
                                    selectionColor: "#0095F6"
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 13
                                    clip: true
                                    onAccepted: passwordField.forceActiveFocus()

                                    Label {
                                        visible: usernameField.text.length === 0
                                        anchors.fill: parent
                                        verticalAlignment: Text.AlignVCenter
                                        text: qsTr("Username")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 13
                                        color: "#737373"
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                color: "#121212"
                                border.width: 1
                                border.color: "#363636"
                                radius: 3

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 6

                                    TextInput {
                                        id: passwordField
                                        objectName: "passwordField"
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: "#F5F5F5"
                                        selectionColor: "#0095F6"
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 13
                                        echoMode: win.showPassword ? TextInput.Normal : TextInput.Password
                                        clip: true
                                        onAccepted: backend.login(usernameField.text, passwordField.text, win.useSmsOtp)

                                        Label {
                                            visible: passwordField.text.length === 0
                                            anchors.fill: parent
                                            verticalAlignment: Text.AlignVCenter
                                            text: qsTr("Password")
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 13
                                            color: "#737373"
                                        }
                                    }

                                    Label {
                                        visible: passwordField.text.length > 0
                                        text: win.showPassword ? qsTr("Hide") : qsTr("Show")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        color: "#F5F5F5"
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.showPassword = !win.showPassword
                                        }
                                    }
                                }
                            }

                            CheckBox {
                                Layout.leftMargin: -8
                                text: qsTr("Request SMS code for 2FA")
                                font.family: "Adwaita Sans"
                                font.pixelSize: 12
                                checked: win.useSmsOtp
                                onToggled: win.useSmsOtp = checked
                            }

                            GlassButton {
                                Layout.fillWidth: true
                                Layout.topMargin: 4
                                primary: true
                                cornerRadius: 8
                                text: backend.authBusy ? qsTr("Signing in...") : qsTr("Log in")
                                onClicked: if (!backend.authBusy) backend.login(usernameField.text, passwordField.text, win.useSmsOtp)
                            }
                        }

                        ColumnLayout {
                            visible: backend.needsVerification
                            Layout.fillWidth: true
                            spacing: 10

                            Label {
                                Layout.fillWidth: true
                                text: backend.verificationMessage
                                font.family: "Adwaita Sans"
                                font.pixelSize: 12
                                color: "#F5F5F5"
                                wrapMode: Text.Wrap
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                color: "#121212"
                                border.width: 1
                                border.color: "#363636"
                                radius: 3

                                TextInput {
                                    id: otpField
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: "#F5F5F5"
                                    selectionColor: "#0095F6"
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 13
                                    clip: true
                                    onAccepted: backend.submitVerificationCode(otpField.text)

                                    Label {
                                        visible: otpField.text.length === 0
                                        anchors.fill: parent
                                        verticalAlignment: Text.AlignVCenter
                                        text: qsTr("6-digit code or backup code")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 13
                                        color: "#737373"
                                    }
                                }
                            }

                            GlassButton {
                                Layout.fillWidth: true
                                primary: true
                                text: backend.authBusy ? qsTr("Verifying...") : qsTr("Verify code")
                                onClicked: if (!backend.authBusy) backend.submitVerificationCode(otpField.text)
                            }
                        }

                        // OR divider
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            Layout.bottomMargin: 4
                            spacing: 14
                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#262626" }
                            Label {
                                text: qsTr("OR")
                                font.family: "Adwaita Sans"
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: "#A8A8A8"
                            }
                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#262626" }
                        }

                        Item {
                            objectName: "demoButton"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34

                            Label {
                                anchors.centerIn: parent
                                text: qsTr("Explore Demo Mode")
                                font.family: "Adwaita Sans"
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                                color: demoMouse.containsMouse ? "#E0F1FF" : "#0095F6"
                            }

                            MouseArea {
                                id: demoMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: backend.startMockDemo()
                            }
                        }
                    }
                }

                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: qsTr("Protocol baseline %1 · Unofficial client").arg(backend.appVersion)
                    font.family: "Adwaita Sans"
                    font.pixelSize: 11
                    color: "#737373"
                }
            }
        }

        // =====================================================================
        // AUTHENTICATED INSTAGRAM DESKTOP SHELL (LEFT SIDEBAR + CONTENT)
        // =====================================================================
        Item {
            anchors.fill: parent
            visible: backend.authenticated

            // Main content area to the right of the fixed sidebar
            StackLayout {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: sidebar.right
                anchors.right: parent.right
                currentIndex: win.tab

                // -------------------------------------------------------------
                // TAB 0: HOME FEED (STORIES TRAY + 470PX FEED + RIGHT SIDEBAR)
                // -------------------------------------------------------------
                Flickable {
                    id: feedScroll
                    contentWidth: width
                    contentHeight: Math.max(height, homeOuterRow.implicitHeight + 48)
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    RowLayout {
                        id: homeOuterRow
                        anchors.top: parent.top
                        anchors.topMargin: 24
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 64
                        width: Math.min(feedScroll.width - 40, win.width >= 1160 ? 1013 : 630)

                        // Center Feed Column (Stories strip + 470px posts)
                        ColumnLayout {
                            Layout.preferredWidth: Math.min(parent.width, 630)
                            Layout.maximumWidth: 630
                            Layout.alignment: Qt.AlignTop | Qt.AlignHCenter
                            spacing: 24

                            // Horizontal Instagram Stories Tray (NO boxes, bare gradient rings)
                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 98
                                visible: backend.storyTray.length > 0

                                ListView {
                                    id: storiesList
                                    anchors.fill: parent
                                    orientation: ListView.Horizontal
                                    spacing: 16
                                    clip: true
                                    leftMargin: 4
                                    rightMargin: 4
                                    model: backend.storyTray

                                    delegate: Item {
                                        required property var modelData
                                        width: 66
                                        height: 96

                                        Column {
                                            anchors.centerIn: parent
                                            spacing: 6

                                            AvatarBadge {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                size: 64
                                                showRing: true
                                                unseen: Boolean(modelData.hasUnseen)
                                                ringWidth: 2.5
                                                name: modelData.username || "?"
                                                imageUrl: modelData.profilePicUrl || ""
                                            }

                                            Label {
                                                width: 66
                                                horizontalAlignment: Text.AlignHCenter
                                                text: modelData.username || ""
                                                font.family: "Adwaita Sans"
                                                font.pixelSize: 12
                                                color: modelData.hasUnseen ? "#F5F5F5" : "#A8A8A8"
                                                elide: Text.ElideRight
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.openStoriesFor(String(modelData.pk))
                                        }
                                    }
                                }

                                // Subtle horizontal story scroll chevrons
                                Rectangle {
                                    visible: storiesList.contentWidth > storiesList.width && storiesList.contentX > 4
                                    anchors.left: parent.left
                                    anchors.leftMargin: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.verticalCenterOffset: -10
                                    width: 26; height: 26; radius: 13
                                    color: Qt.rgba(1, 1, 1, 0.90)
                                    IgIcon { anchors.centerIn: parent; name: "chevron_left"; size: 15; tint: "#000000" }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: storiesList.contentX = Math.max(0, storiesList.contentX - 240)
                                    }
                                }

                                Rectangle {
                                    visible: storiesList.contentWidth > storiesList.width && storiesList.contentX < storiesList.contentWidth - storiesList.width - 4
                                    anchors.right: parent.right
                                    anchors.rightMargin: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.verticalCenterOffset: -10
                                    width: 26; height: 26; radius: 13
                                    color: Qt.rgba(1, 1, 1, 0.90)
                                    IgIcon { anchors.centerIn: parent; name: "chevron_right"; size: 15; tint: "#000000" }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: storiesList.contentX = Math.min(storiesList.contentWidth - storiesList.width, storiesList.contentX + 240)
                                    }
                                }
                            }

                            // Integrated Reels shelf inside Home Feed
                            ColumnLayout {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: Math.min(parent.width, 470)
                                spacing: 10
                                visible: backend.reels.length > 0

                                RowLayout {
                                    Layout.fillWidth: true
                                    Label {
                                        text: qsTr("Reels")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 14
                                        font.weight: Font.DemiBold
                                        color: "#F5F5F5"
                                    }
                                    Item { Layout.fillWidth: true }
                                    Label {
                                        text: qsTr("See all")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: seeReelsMouse.containsMouse ? "#E0F1FF" : "#0095F6"
                                        MouseArea {
                                            id: seeReelsMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.openReelInViewer("")
                                        }
                                    }
                                }

                                ListView {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 210
                                    orientation: ListView.Horizontal
                                    spacing: 10
                                    clip: true
                                    model: backend.reels.slice(0, 6)

                                    delegate: Rectangle {
                                        required property var modelData
                                        width: 128
                                        height: 206
                                        radius: 8
                                        color: "#121212"
                                        border.width: 1
                                        border.color: "#262626"
                                        clip: true

                                        Image {
                                            id: shelfReelImg
                                            anchors.fill: parent
                                            source: modelData.imageUrl || ""
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            visible: status === Image.Ready
                                        }

                                        IgIcon {
                                            anchors.centerIn: parent
                                            visible: shelfReelImg.status !== Image.Ready
                                            name: "reels"
                                            size: 28
                                            tint: "#525252"
                                        }

                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.bottom: parent.bottom
                                            height: 68
                                            gradient: Gradient {
                                                GradientStop { position: 0.0; color: "transparent" }
                                                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.86) }
                                            }
                                        }

                                        ColumnLayout {
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.bottom: parent.bottom
                                            anchors.margins: 8
                                            spacing: 3

                                            Label {
                                                Layout.fillWidth: true
                                                text: modelData.username || ""
                                                font.family: "Adwaita Sans"
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                                color: "#FFFFFF"
                                                elide: Text.ElideRight
                                            }

                                            Row {
                                                spacing: 4
                                                IgIcon { name: "play"; size: 10; tint: "#E5E5E5"; anchors.verticalCenter: parent.verticalCenter }
                                                Label {
                                                    text: win.formatNumber(modelData.playCount || modelData.likeCount || 0)
                                                    font.family: "Adwaita Sans"
                                                    font.pixelSize: 10
                                                    color: "#E5E5E5"
                                                    anchors.verticalCenter: parent.verticalCenter
                                                }
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.openReelInViewer(String(modelData.id || ""))
                                        }
                                    }
                                }
                            }

                            // Single-column centered 470px Instagram posts list
                            Item {
                                id: feedList
                                objectName: "feedList"
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: Math.min(parent.width, 470)
                                implicitHeight: feedCol.implicitHeight

                                ColumnLayout {
                                    id: feedCol
                                    width: parent.width
                                    spacing: 12

                                    Repeater {
                                        model: backend.feedPosts
                                        PostCard {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            post: modelData
                                            onOpenComments: function(mediaId) { win.openCommentsSheet(mediaId) }
                                            onOpenProfile: function(username) { win.openProfileView(username) }
                                            onOpenDetail: function(postData) { win.openDetailSheet(postData) }
                                            onOpenReels: function(mediaId) { win.openReelInViewer(mediaId) }
                                        }
                                    }
                                }

                                Label {
                                    anchors.centerIn: parent
                                    visible: backend.feedPosts.length === 0
                                    text: backend.feedLoading ? qsTr("Loading feed...") : qsTr("No posts to display yet.")
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 14
                                    color: "#A8A8A8"
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: backend.feedHasMore ? 52 : 12

                                GlassButton {
                                    visible: backend.feedHasMore
                                    anchors.centerIn: parent
                                    compact: true
                                    text: backend.feedLoading ? qsTr("Loading...") : qsTr("Load more posts")
                                    onClicked: backend.loadFeed(true)
                                }
                            }
                        }

                        // Right Sidebar (exact Instagram web: own account + Suggested for you)
                        ColumnLayout {
                            visible: win.width >= 1160
                            Layout.preferredWidth: 319
                            Layout.alignment: Qt.AlignTop
                            Layout.topMargin: 16
                            spacing: 18

                            // Own profile row
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                AvatarBadge {
                                    size: 44
                                    name: backend.currentUsername || "?"
                                    imageUrl: backend.profile.profilePicUrl || ""
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.openProfileView("")
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Label {
                                        Layout.fillWidth: true
                                        text: backend.currentUsername || "user"
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 14
                                        font.weight: Font.DemiBold
                                        color: "#F5F5F5"
                                        elide: Text.ElideRight
                                    }
                                    Label {
                                        Layout.fillWidth: true
                                        text: backend.profile.fullName || (backend.mockMode ? qsTr("Demo mode") : qsTr("Live session"))
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 13
                                        color: "#A8A8A8"
                                        elide: Text.ElideRight
                                    }
                                }

                                Label {
                                    text: qsTr("Profile")
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    color: switchMouse.containsMouse ? "#E0F1FF" : "#0095F6"
                                    MouseArea {
                                        id: switchMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.openProfileView("")
                                    }
                                }
                            }

                            // Suggested for you header
                            RowLayout {
                                Layout.fillWidth: true
                                Label {
                                    text: qsTr("Suggested for you")
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                    color: "#A8A8A8"
                                }
                                Item { Layout.fillWidth: true }
                                Label {
                                    text: backend.mockMode ? "● " + qsTr("Demo") : "● " + qsTr("Live")
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 11
                                    color: backend.mockMode ? "#A8A8A8" : "#00BA7C"
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 14

                                Repeater {
                                    model: backend.storyTray.slice(0, 5)
                                    RowLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        spacing: 12

                                        AvatarBadge {
                                            size: 40
                                            name: modelData.username || "?"
                                            imageUrl: modelData.profilePicUrl || ""
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            Label {
                                                Layout.fillWidth: true
                                                text: modelData.username || ""
                                                font.family: "Adwaita Sans"
                                                font.pixelSize: 14
                                                font.weight: Font.DemiBold
                                                color: "#F5F5F5"
                                                elide: Text.ElideRight
                                            }
                                            Label {
                                                Layout.fillWidth: true
                                                text: modelData.hasUnseen ? qsTr("Active story") : qsTr("Viewed")
                                                font.family: "Adwaita Sans"
                                                font.pixelSize: 12
                                                color: "#A8A8A8"
                                                elide: Text.ElideRight
                                            }
                                        }

                                        Label {
                                            text: qsTr("View")
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                            color: viewUserMouse.containsMouse ? "#E0F1FF" : "#0095F6"
                                            MouseArea {
                                                id: viewUserMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: win.openProfileView(String(modelData.username || ""))
                                            }
                                        }
                                    }
                                }
                            }

                            Label {
                                Layout.fillWidth: true
                                Layout.topMargin: 12
                                text: qsTr("Protocol baseline %1 · Unofficial client").arg(backend.appVersion)
                                font.family: "Adwaita Sans"
                                font.pixelSize: 11
                                color: "#737373"
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }

                // -------------------------------------------------------------
                // TAB 1: REELS
                // -------------------------------------------------------------
                ReelsView {
                    id: reelsView
                    active: win.tab === 1 && backend.authenticated
                    onOpenComments: function(mediaId) { win.openCommentsSheet(mediaId) }
                    onOpenProfile: function(username) { win.openProfileView(username) }
                }

                // -------------------------------------------------------------
                // TAB 2: DIRECT MESSAGES (EXACT INSTAGRAM WEB INBOX)
                // -------------------------------------------------------------
                RowLayout {
                    spacing: 0

                    // Left Thread List Pane (350px)
                    Rectangle {
                        Layout.preferredWidth: 350
                        Layout.fillHeight: true
                        color: "#000000"

                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 0

                            // Thread header
                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 74

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 24
                                    anchors.rightMargin: 20
                                    spacing: 10

                                    Label {
                                        text: backend.currentUsername || qsTr("Messages")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 20
                                        font.weight: Font.Bold
                                        color: "#F5F5F5"
                                        elide: Text.ElideRight
                                    }

                                    Rectangle {
                                        width: 8; height: 8; radius: 4
                                        color: backend.realtimeStatus === "connected" ? "#00BA7C" : "#F59E0B"
                                    }

                                    Item { Layout.fillWidth: true }

                                    Rectangle {
                                        width: 32; height: 32; radius: 16
                                        color: refreshThreadMouse.containsMouse ? "#1A1A1A" : "transparent"
                                        IgIcon { anchors.centerIn: parent; name: "refresh"; size: 18; tint: "#F5F5F5" }
                                        MouseArea {
                                            id: refreshThreadMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: backend.loadThreads(false)
                                        }
                                    }
                                }
                            }

                            // Pill search input
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.leftMargin: 20
                                Layout.rightMargin: 20
                                Layout.bottomMargin: 16
                                Layout.preferredHeight: 38
                                radius: 10
                                color: "#262626"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 8

                                    IgIcon { name: "search"; size: 15; Layout.preferredWidth: 15; Layout.preferredHeight: 15; tint: "#A8A8A8" }

                                    TextInput {
                                        id: userSearchField
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: "#F5F5F5"
                                        selectionColor: "#0095F6"
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 14
                                        clip: true
                                        onTextChanged: backend.searchUsers(text)

                                        Label {
                                            visible: userSearchField.text.length === 0
                                            anchors.fill: parent
                                            verticalAlignment: Text.AlignVCenter
                                            text: qsTr("Search")
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 14
                                            color: "#A8A8A8"
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: 24
                                Layout.rightMargin: 24
                                Layout.bottomMargin: 8
                                Label {
                                    text: qsTr("Messages")
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 16
                                    font.weight: Font.Bold
                                    color: "#F5F5F5"
                                }
                                Item { Layout.fillWidth: true }
                            }

                            ListView {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                model: userSearchField.text.trim() !== "" ? backend.searchResults : backend.threads

                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property bool isSearch: userSearchField.text.trim() !== ""
                                    readonly property bool isActive: !isSearch && String(modelData.id) === backend.activeThreadId
                                    width: ListView.view.width
                                    height: 72
                                    color: isActive ? "#262626" : (threadMouse.containsMouse ? "#121212" : "transparent")

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 24
                                        anchors.rightMargin: 20
                                        spacing: 12

                                        AvatarBadge {
                                            size: 56
                                            name: isSearch ? (modelData.username || "?") : (modelData.title || "?")
                                            imageUrl: isSearch ? (modelData.profilePicUrl || "") : (modelData.avatarUrl || "")
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 3
                                            Label {
                                                Layout.fillWidth: true
                                                text: isSearch ? modelData.username : (modelData.title || "")
                                                font.family: "Adwaita Sans"
                                                font.pixelSize: 14
                                                font.weight: (!isSearch && modelData.unread) ? Font.DemiBold : Font.Normal
                                                color: "#F5F5F5"
                                                elide: Text.ElideRight
                                            }
                                            Label {
                                                Layout.fillWidth: true
                                                text: isSearch ? (modelData.fullName || "") : (modelData.preview || "")
                                                font.family: "Adwaita Sans"
                                                font.pixelSize: 12
                                                font.weight: (!isSearch && modelData.unread) ? Font.DemiBold : Font.Normal
                                                color: (!isSearch && modelData.unread) ? "#F5F5F5" : "#A8A8A8"
                                                elide: Text.ElideRight
                                            }
                                        }

                                        Rectangle {
                                            visible: !isSearch && Boolean(modelData.unread)
                                            Layout.preferredWidth: 8
                                            Layout.preferredHeight: 8
                                            radius: 4
                                            color: "#0095F6"
                                        }
                                    }

                                    MouseArea {
                                        id: threadMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (isSearch) {
                                                win.openProfileView(modelData.username)
                                                userSearchField.text = ""
                                            } else {
                                                backend.openThread(String(modelData.id), String(modelData.title), String(modelData.avatarUrl || ""))
                                            }
                                        }
                                    }
                                }

                                Label {
                                    anchors.centerIn: parent
                                    visible: backend.threads.length === 0 && userSearchField.text.trim() === ""
                                    text: backend.threadsLoading ? qsTr("Loading chats...") : qsTr("No conversations yet.")
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 13
                                    color: "#A8A8A8"
                                }
                            }
                        }

                        // Right hairline divider
                        Rectangle {
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.right: parent.right
                            width: 1
                            color: "#262626"
                        }
                    }

                    // Right Active Conversation Pane
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        color: "#000000"

                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 0

                            // Chat Header
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 74
                                color: "#000000"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 20
                                    anchors.rightMargin: 20
                                    spacing: 12

                                    AvatarBadge {
                                        size: 44
                                        name: backend.activeThreadTitle || "?"
                                        imageUrl: backend.activeThreadAvatarUrl
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                        spacing: 1
                                        Label {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignLeft
                                            text: backend.activeThreadTitle !== "" ? backend.activeThreadTitle : qsTr("Select a chat")
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 16
                                            font.weight: Font.DemiBold
                                            color: "#F5F5F5"
                                            elide: Text.ElideRight
                                        }
                                        Label {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignLeft
                                            visible: backend.activeThreadId !== ""
                                            text: backend.realtimeStatus === "connected" ? qsTr("Active via MQTT") : qsTr("Synced via API")
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 12
                                            color: "#A8A8A8"
                                        }
                                    }
                                }

                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    height: 1
                                    color: "#262626"
                                }
                            }

                            // Messages List (clean margins, zero right-edge clipping)
                            ListView {
                                id: msgList
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                topMargin: 16
                                bottomMargin: 16
                                spacing: 10
                                model: backend.messages
                                onCountChanged: Qt.callLater(positionViewAtEnd)

                                delegate: Item {
                                    id: msgDelegate
                                    required property var modelData
                                    readonly property bool outgoing: Boolean(modelData.isOutgoing)
                                    readonly property real sidePad: 20
                                    readonly property real maxBubbleW: Math.max(180, Math.min(520, (msgList.width - sidePad * 2) * 0.72))
                                    width: msgList.width
                                    height: bubbleCol.implicitHeight

                                    AvatarBadge {
                                        visible: !msgDelegate.outgoing
                                        anchors.left: parent.left
                                        anchors.leftMargin: msgDelegate.sidePad
                                        anchors.bottom: bubbleCol.bottom
                                        anchors.bottomMargin: 20
                                        size: 28
                                        name: msgDelegate.modelData.username || backend.activeThreadTitle || "?"
                                        imageUrl: backend.activeThreadAvatarFor(String(msgDelegate.modelData.userId || ""), String(msgDelegate.modelData.username || ""))
                                    }

                                    ColumnLayout {
                                        id: bubbleCol
                                        readonly property real maxW: Math.max(140, msgDelegate.maxBubbleW - (msgDelegate.outgoing ? 0 : 36))
                                        anchors.right: msgDelegate.outgoing ? parent.right : undefined
                                        anchors.rightMargin: msgDelegate.outgoing ? msgDelegate.sidePad : 0
                                        anchors.left: msgDelegate.outgoing ? undefined : parent.left
                                        anchors.leftMargin: msgDelegate.outgoing ? 0 : (msgDelegate.sidePad + 36)
                                        width: maxW
                                        spacing: 4

                                        // Reply quote bar
                                        Rectangle {
                                            visible: msgDelegate.modelData.repliedTo !== undefined && msgDelegate.modelData.repliedTo !== null
                                            Layout.alignment: msgDelegate.outgoing ? Qt.AlignRight : Qt.AlignLeft
                                            Layout.preferredWidth: Math.min(bubbleCol.maxW, replyLabel.implicitWidth + 20)
                                            Layout.preferredHeight: replyLabel.implicitHeight + 10
                                            radius: 12
                                            color: "#1A1A1A"
                                            border.width: 1
                                            border.color: "#262626"

                                            Label {
                                                id: replyLabel
                                                anchors.fill: parent
                                                anchors.leftMargin: 10
                                                anchors.rightMargin: 10
                                                verticalAlignment: Text.AlignVCenter
                                                text: msgDelegate.modelData.repliedTo
                                                    ? (msgDelegate.modelData.repliedTo.username + ": " + (msgDelegate.modelData.repliedTo.text || ""))
                                                    : ""
                                                font.family: "Adwaita Sans"
                                                font.pixelSize: 11
                                                color: "#A8A8A8"
                                                elide: Text.ElideRight
                                            }
                                        }

                                        // Message Bubble (Instagram #3797F0 outgoing / #262626 incoming)
                                        Rectangle {
                                            id: bubblePill
                                            readonly property real imgW: dmMediaImg.visible ? Math.min(240, bubbleCol.maxW - 28) : 0
                                            readonly property real contentW: Math.max(imgW, Math.min(bubbleCol.maxW - 28, bubbleText.implicitWidth))
                                            Layout.alignment: msgDelegate.outgoing ? Qt.AlignRight : Qt.AlignLeft
                                            Layout.preferredWidth: Math.min(bubbleCol.maxW, contentW + 28)
                                            Layout.preferredHeight: innerMsg.implicitHeight + 16
                                            radius: 20
                                            color: msgDelegate.outgoing ? "#3797F0" : "#262626"

                                            ColumnLayout {
                                                id: innerMsg
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.top: parent.top
                                                anchors.leftMargin: 14
                                                anchors.rightMargin: 14
                                                anchors.topMargin: 8
                                                spacing: 6

                                                Image {
                                                    id: dmMediaImg
                                                    visible: (msgDelegate.modelData.itemType === "media") && status === Image.Ready
                                                    Layout.preferredWidth: Math.min(240, bubbleCol.maxW - 28)
                                                    Layout.preferredHeight: 170
                                                    source: msgDelegate.modelData.imageUrl || ""
                                                    fillMode: Image.PreserveAspectCrop
                                                    asynchronous: true
                                                }

                                                Label {
                                                    id: bubbleText
                                                    Layout.fillWidth: true
                                                    text: {
                                                        const m = msgDelegate.modelData
                                                        if (m.itemType === "media_share" && m.sharedPost)
                                                            return qsTr("Shared post by @%1").arg(m.sharedPost.username)
                                                        if (m.itemType === "link")
                                                            return (m.text || m.url || "")
                                                        if (m.itemType === "media")
                                                            return m.mediaType === 2 ? qsTr("Video attachment") : qsTr("Photo attachment")
                                                        return m.text || ""
                                                    }
                                                    font.family: "Adwaita Sans"
                                                    font.pixelSize: 14
                                                    color: msgDelegate.outgoing ? "#FFFFFF" : "#F5F5F5"
                                                    wrapMode: Text.Wrap
                                                }
                                            }
                                        }

                                        // Reactions pill (wraps cleanly inside maxW so it never clips!)
                                        Flow {
                                            visible: (msgDelegate.modelData.reactions || []).length > 0
                                            Layout.maximumWidth: bubbleCol.maxW
                                            Layout.alignment: msgDelegate.outgoing ? Qt.AlignRight : Qt.AlignLeft
                                            spacing: 4

                                            Repeater {
                                                model: msgDelegate.modelData.reactions || []
                                                Rectangle {
                                                    required property var modelData
                                                    height: 20
                                                    width: reactTxt.implicitWidth + 10
                                                    radius: 10
                                                    color: "#262626"
                                                    border.width: 1
                                                    border.color: "#000000"
                                                    Label {
                                                        id: reactTxt
                                                        anchors.centerIn: parent
                                                        text: modelData.emoji || "♥"
                                                        font.pixelSize: 11
                                                    }
                                                }
                                            }
                                        }

                                        // Compact action row (always inside delegate bounds)
                                        RowLayout {
                                            id: actionsRow
                                            spacing: 10
                                            Layout.maximumWidth: bubbleCol.maxW
                                            Layout.alignment: msgDelegate.outgoing ? Qt.AlignRight : Qt.AlignLeft

                                            Label {
                                                text: "♥"
                                                font.pixelSize: 11
                                                color: "#737373"
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: backend.reactToMessage(String(msgDelegate.modelData.id), "❤️")
                                                }
                                            }

                                            Label {
                                                text: qsTr("Reply")
                                                font.family: "Adwaita Sans"
                                                font.pixelSize: 11
                                                color: "#737373"
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        win.replyToId = String(msgDelegate.modelData.id)
                                                        win.replyToPreview = String(msgDelegate.modelData.text || "")
                                                        msgInput.forceActiveFocus()
                                                    }
                                                }
                                            }

                                            Label {
                                                visible: msgDelegate.outgoing && msgDelegate.modelData.itemType === "text"
                                                text: qsTr("Edit")
                                                font.family: "Adwaita Sans"
                                                font.pixelSize: 11
                                                color: "#737373"
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        win.editingMessageId = String(msgDelegate.modelData.id)
                                                        msgInput.text = String(msgDelegate.modelData.text || "")
                                                        msgInput.forceActiveFocus()
                                                    }
                                                }
                                            }

                                            Label {
                                                visible: msgDelegate.outgoing
                                                text: qsTr("Unsend")
                                                font.family: "Adwaita Sans"
                                                font.pixelSize: 11
                                                color: "#FF6B77"
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: backend.unsendMessage(String(msgDelegate.modelData.id))
                                                }
                                            }
                                        }
                                    }
                                }

                                Label {
                                    anchors.centerIn: parent
                                    visible: backend.messages.length === 0
                                    text: backend.messagesLoading ? qsTr("Loading messages...") : qsTr("No messages yet.")
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 14
                                    color: "#A8A8A8"
                                }
                            }

                            // Replying / Editing indicator bar
                            Rectangle {
                                visible: win.replyToId !== "" || win.editingMessageId !== ""
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                color: "#121212"

                                Rectangle {
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    height: 1
                                    color: "#262626"
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 20
                                    anchors.rightMargin: 20
                                    Label {
                                        Layout.fillWidth: true
                                        text: win.editingMessageId !== ""
                                            ? qsTr("Editing message")
                                            : qsTr("Replying to: %1").arg(win.replyToPreview)
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 12
                                        color: "#A8A8A8"
                                        elide: Text.ElideRight
                                    }
                                    IgIcon {
                                        name: "close"
                                        size: 16
                                        tint: "#A8A8A8"
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                win.editingMessageId = ""
                                                win.replyToId = ""
                                                win.replyToPreview = ""
                                            }
                                        }
                                    }
                                }
                            }

                            // Instagram pill-shaped DM composer with inline blue Send
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.leftMargin: 16
                                Layout.rightMargin: 16
                                Layout.topMargin: 8
                                Layout.bottomMargin: 16
                                Layout.preferredHeight: 44
                                radius: 22
                                color: "#000000"
                                border.width: 1
                                border.color: msgInput.activeFocus ? "#555555" : "#363636"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 18
                                    anchors.rightMargin: 18
                                    spacing: 12

                                    TextInput {
                                        id: msgInput
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: "#F5F5F5"
                                        selectionColor: "#0095F6"
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 14
                                        clip: true
                                        onAccepted: {
                                            if (text.trim() === "") return
                                            if (win.editingMessageId !== "") {
                                                backend.editMessage(win.editingMessageId, text)
                                                win.editingMessageId = ""
                                            } else {
                                                backend.sendMessage(text, win.replyToId)
                                                win.replyToId = ""
                                                win.replyToPreview = ""
                                            }
                                            text = ""
                                        }

                                        Label {
                                            visible: msgInput.text.length === 0
                                            anchors.fill: parent
                                            verticalAlignment: Text.AlignVCenter
                                            text: qsTr("Message...")
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 14
                                            color: "#A8A8A8"
                                        }
                                    }

                                    Label {
                                        visible: msgInput.text.trim().length > 0 || win.editingMessageId !== ""
                                        text: win.editingMessageId !== "" ? qsTr("Save") : qsTr("Send")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 14
                                        font.weight: Font.DemiBold
                                        color: sendMouse.containsMouse ? "#E0F1FF" : "#0095F6"
                                        MouseArea {
                                            id: sendMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: msgInput.accepted()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // -------------------------------------------------------------
                // TAB 3: SAVED POSTS (3-COLUMN SQUARE GRID, 4PX GAPS)
                // -------------------------------------------------------------
                Item {
                    ColumnLayout {
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.topMargin: 32
                        anchors.bottomMargin: 24
                        width: Math.min(parent.width - 48, 935)
                        spacing: 20

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            Label {
                                text: qsTr("Saved")
                                font.family: "Adwaita Sans"
                                font.pixelSize: 20
                                font.weight: Font.Bold
                                color: "#F5F5F5"
                            }
                            Item { Layout.fillWidth: true }
                            GlassButton {
                                compact: true
                                iconName: "refresh"
                                text: qsTr("Refresh")
                                onClicked: backend.loadSaved()
                            }
                        }

                        GridView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            cellWidth: Math.floor(width / 3)
                            cellHeight: Math.floor(width / 3)
                            model: backend.savedPosts

                            delegate: Item {
                                required property var modelData
                                width: GridView.view.cellWidth
                                height: GridView.view.cellHeight

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    color: "#121212"
                                    clip: true

                                    Image {
                                        id: savedImg
                                        anchors.fill: parent
                                        source: modelData.imageUrl || ""
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        visible: status === Image.Ready
                                    }

                                    IgIcon {
                                        anchors.centerIn: parent
                                        visible: savedImg.status !== Image.Ready
                                        name: "bookmark"
                                        size: 28
                                        tint: "#525252"
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        color: Qt.rgba(0, 0, 0, 0.45)
                                        opacity: savedTileMouse.containsMouse ? 1.0 : 0.0
                                        Behavior on opacity { NumberAnimation { duration: 120 } }

                                        Row {
                                            anchors.centerIn: parent
                                            spacing: 18
                                            Row {
                                                spacing: 5
                                                IgIcon { name: "heart_filled"; size: 16; tint: "#FFFFFF"; anchors.verticalCenter: parent.verticalCenter }
                                                Label { text: win.formatNumber(modelData.likeCount); font.family: "Adwaita Sans"; font.pixelSize: 14; font.weight: Font.Bold; color: "#FFFFFF"; anchors.verticalCenter: parent.verticalCenter }
                                            }
                                            Row {
                                                spacing: 5
                                                IgIcon { name: "comment"; size: 16; tint: "#FFFFFF"; anchors.verticalCenter: parent.verticalCenter }
                                                Label { text: win.formatNumber(modelData.commentCount); font.family: "Adwaita Sans"; font.pixelSize: 14; font.weight: Font.Bold; color: "#FFFFFF"; anchors.verticalCenter: parent.verticalCenter }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: savedTileMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.openDetailSheet(modelData)
                                    }
                                }
                            }

                            Label {
                                anchors.centerIn: parent
                                visible: backend.savedPosts.length === 0
                                text: backend.savedLoading ? qsTr("Loading saved posts...") : qsTr("No saved posts yet.")
                                font.family: "Adwaita Sans"
                                font.pixelSize: 14
                                color: "#A8A8A8"
                            }
                        }
                    }
                }

                // -------------------------------------------------------------
                // TAB 4: PROFILE (INSTAGRAM WEB 935PX CENTERED LAYOUT)
                // -------------------------------------------------------------
                Item {
                    ColumnLayout {
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.topMargin: 36
                        anchors.bottomMargin: 24
                        width: Math.min(parent.width - 48, 935)
                        spacing: 0

                        // Profile Header Row
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 36
                            Layout.rightMargin: 36
                            Layout.bottomMargin: 40
                            spacing: 64

                            AvatarBadge {
                                size: 150
                                showRing: true
                                unseen: true
                                ringWidth: 3.0
                                name: backend.profile.username || "?"
                                imageUrl: backend.profile.profilePicUrl || ""
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 18

                                RowLayout {
                                    spacing: 14

                                    Label {
                                        text: backend.profile.username || ""
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 20
                                        font.weight: Font.Normal
                                        color: "#F5F5F5"
                                    }

                                    IgIcon {
                                        visible: Boolean(backend.profile.isVerified)
                                        name: "verified"
                                        size: 16
                                        tint: "#0095F6"
                                    }

                                    GlassButton {
                                        visible: !Boolean(backend.profile.isOwnProfile) && (backend.profile.pk || "") !== ""
                                        compact: true
                                        primary: !Boolean(backend.profile.isFollowing)
                                        text: backend.profile.isFollowing
                                            ? qsTr("Following")
                                            : (backend.profile.isRequested ? qsTr("Requested") : qsTr("Follow"))
                                        onClicked: backend.toggleFollow()
                                    }

                                    GlassButton {
                                        visible: Boolean(backend.profile.isOwnProfile)
                                        compact: true
                                        text: qsTr("Refresh")
                                        onClicked: backend.loadProfile("")
                                    }
                                }

                                RowLayout {
                                    spacing: 36
                                    Text {
                                        textFormat: Text.StyledText
                                        text: "<b>" + win.formatNumber(backend.profile.mediaCount) + "</b> " + qsTr("posts")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 15
                                        color: "#F5F5F5"
                                    }
                                    Text {
                                        textFormat: Text.StyledText
                                        text: "<b>" + win.formatNumber(backend.profile.followerCount) + "</b> " + qsTr("followers")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 15
                                        color: "#F5F5F5"
                                    }
                                    Text {
                                        textFormat: Text.StyledText
                                        text: "<b>" + win.formatNumber(backend.profile.followingCount) + "</b> " + qsTr("following")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 15
                                        color: "#F5F5F5"
                                    }
                                }

                                ColumnLayout {
                                    spacing: 4
                                    Label {
                                        visible: (backend.profile.fullName || "") !== ""
                                        text: backend.profile.fullName || ""
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 14
                                        font.weight: Font.DemiBold
                                        color: "#F5F5F5"
                                    }
                                    Label {
                                        Layout.fillWidth: true
                                        visible: (backend.profile.biography || "") !== ""
                                        text: backend.profile.biography || ""
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 14
                                        color: "#F5F5F5"
                                        wrapMode: Text.Wrap
                                    }
                                }
                            }
                        }

                        // Horizontal divider + centered POSTS / SAVED tab strip
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            color: "#262626"
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 56
                            Layout.bottomMargin: 12

                            Item {
                                implicitWidth: postsTabRow.implicitWidth
                                implicitHeight: 48
                                Rectangle {
                                    visible: win.profileSubTab === 0
                                    anchors.top: parent.top
                                    anchors.topMargin: -1
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    height: 1
                                    color: "#F5F5F5"
                                }
                                Row {
                                    id: postsTabRow
                                    anchors.centerIn: parent
                                    spacing: 6
                                    IgIcon { name: "grid"; size: 12; tint: win.profileSubTab === 0 ? "#F5F5F5" : "#A8A8A8"; anchors.verticalCenter: parent.verticalCenter }
                                    Label {
                                        text: qsTr("POSTS")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        font.letterSpacing: 1.0
                                        color: win.profileSubTab === 0 ? "#F5F5F5" : "#A8A8A8"
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.profileSubTab = 0
                                }
                            }

                            Item {
                                visible: Boolean(backend.profile.isOwnProfile)
                                implicitWidth: savedTabRow.implicitWidth
                                implicitHeight: 48
                                Rectangle {
                                    visible: win.profileSubTab === 1
                                    anchors.top: parent.top
                                    anchors.topMargin: -1
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    height: 1
                                    color: "#F5F5F5"
                                }
                                Row {
                                    id: savedTabRow
                                    anchors.centerIn: parent
                                    spacing: 6
                                    IgIcon { name: "bookmark"; size: 12; tint: win.profileSubTab === 1 ? "#F5F5F5" : "#A8A8A8"; anchors.verticalCenter: parent.verticalCenter }
                                    Label {
                                        text: qsTr("SAVED")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        font.letterSpacing: 1.0
                                        color: win.profileSubTab === 1 ? "#F5F5F5" : "#A8A8A8"
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        win.profileSubTab = 1
                                        backend.loadSaved()
                                    }
                                }
                            }
                        }

                        // 3-column square photo grid (4px gap)
                        GridView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            cellWidth: Math.floor(width / 3)
                            cellHeight: Math.floor(width / 3)
                            model: win.profileSubTab === 0 ? (backend.profile.posts || []) : backend.savedPosts

                            delegate: Item {
                                required property var modelData
                                width: GridView.view.cellWidth
                                height: GridView.view.cellHeight

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    color: "#121212"
                                    clip: true

                                    Image {
                                        id: gridImg
                                        anchors.fill: parent
                                        source: modelData.imageUrl || ""
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        visible: status === Image.Ready
                                    }

                                    IgIcon {
                                        anchors.centerIn: parent
                                        visible: gridImg.status !== Image.Ready
                                        name: "camera"
                                        size: 28
                                        tint: "#525252"
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        color: Qt.rgba(0, 0, 0, 0.45)
                                        opacity: tileMouse.containsMouse ? 1.0 : 0.0
                                        Behavior on opacity { NumberAnimation { duration: 120 } }

                                        Row {
                                            anchors.centerIn: parent
                                            spacing: 18
                                            Row {
                                                spacing: 5
                                                IgIcon { name: "heart_filled"; size: 16; tint: "#FFFFFF"; anchors.verticalCenter: parent.verticalCenter }
                                                Label { text: win.formatNumber(modelData.likeCount); font.family: "Adwaita Sans"; font.pixelSize: 14; font.weight: Font.Bold; color: "#FFFFFF"; anchors.verticalCenter: parent.verticalCenter }
                                            }
                                            Row {
                                                spacing: 5
                                                IgIcon { name: "comment"; size: 16; tint: "#FFFFFF"; anchors.verticalCenter: parent.verticalCenter }
                                                Label { text: win.formatNumber(modelData.commentCount); font.family: "Adwaita Sans"; font.pixelSize: 14; font.weight: Font.Bold; color: "#FFFFFF"; anchors.verticalCenter: parent.verticalCenter }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: tileMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.openDetailSheet(modelData)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // SEARCH SLIDE-OUT DRAWER (INSTAGRAM WEB STYLE)
            // =================================================================
            Rectangle {
                visible: win.showSearchDrawer
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: sidebar.right
                width: 396
                color: "#000000"
                z: 45

                Rectangle {
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: 1
                    color: "#262626"
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.topMargin: 28
                    anchors.bottomMargin: 16
                    spacing: 18

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 24
                        Layout.rightMargin: 18
                        Label {
                            text: qsTr("Search")
                            font.family: "Adwaita Sans"
                            font.pixelSize: 24
                            font.weight: Font.Bold
                            color: "#F5F5F5"
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            width: 32; height: 32; radius: 16
                            color: closeSearchMouse.containsMouse ? "#1A1A1A" : "transparent"
                            IgIcon { anchors.centerIn: parent; name: "close"; size: 18; tint: "#A8A8A8" }
                            MouseArea {
                                id: closeSearchMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.showSearchDrawer = false
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 16
                        Layout.rightMargin: 16
                        Layout.preferredHeight: 40
                        radius: 8
                        color: "#262626"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 8

                            IgIcon { name: "search"; size: 15; tint: "#A8A8A8" }

                            TextInput {
                                id: drawerSearchInput
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: TextInput.AlignVCenter
                                color: "#F5F5F5"
                                selectionColor: "#0095F6"
                                font.family: "Adwaita Sans"
                                font.pixelSize: 14
                                clip: true
                                onTextChanged: backend.searchUsers(text)

                                Label {
                                    visible: drawerSearchInput.text.length === 0
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    text: qsTr("Search")
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 14
                                    color: "#A8A8A8"
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: "#262626"
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        model: drawerSearchInput.text.trim() !== "" ? backend.searchResults : backend.storyTray

                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width
                            height: 60
                            color: srMouse.containsMouse ? "#121212" : "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 24
                                anchors.rightMargin: 24
                                spacing: 12

                                AvatarBadge {
                                    size: 44
                                    name: modelData.username || "?"
                                    imageUrl: modelData.profilePicUrl || ""
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Label {
                                        Layout.fillWidth: true
                                        text: modelData.username || ""
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 14
                                        font.weight: Font.DemiBold
                                        color: "#F5F5F5"
                                        elide: Text.ElideRight
                                    }
                                    Label {
                                        Layout.fillWidth: true
                                        text: modelData.fullName || ""
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 13
                                        color: "#A8A8A8"
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            MouseArea {
                                id: srMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.openProfileView(String(modelData.username || ""))
                            }
                        }
                    }
                }
            }

            // =================================================================
            // LEFT VERTICAL INSTAGRAM NAVIGATION SIDEBAR
            // =================================================================
            Rectangle {
                id: sidebar
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                width: win.sidebarWidth
                color: "#000000"
                z: 40

                Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.topMargin: 28
                    anchors.bottomMargin: 20
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 6

                    // Brand Logo / Wordmark
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        Layout.bottomMargin: 16

                        RowLayout {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: win.wideSidebar ? 12 : 12
                            spacing: 12

                            Image {
                                source: "qrc:/instagram-desktop.svg"
                                sourceSize: Qt.size(26, 26)
                                Layout.preferredWidth: 26
                                Layout.preferredHeight: 26
                            }

                            Label {
                                visible: win.wideSidebar
                                text: "Instagram"
                                font.family: "Adwaita Sans"
                                font.pixelSize: 22
                                font.weight: Font.Bold
                                font.letterSpacing: -0.5
                                color: "#F5F5F5"
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                win.showSearchDrawer = false
                                win.tab = 0
                            }
                        }
                    }

                    // Nav Items (NO separate Stories tab!)
                    Repeater {
                        model: [
                            { name: "navHome", label: qsTr("Home"), icon: "home", activeIcon: "home_filled", idx: 0, badge: 0, isSearch: false },
                            { name: "navSearch", label: qsTr("Search"), icon: "search", activeIcon: "search", idx: -1, badge: 0, isSearch: true },
                            { name: "navReels", label: qsTr("Reels"), icon: "reels", activeIcon: "reels_filled", idx: 1, badge: 0, isSearch: false },
                            { name: "navMessages", label: qsTr("Messages"), icon: "messages", activeIcon: "messages_filled", idx: 2, badge: backend.unreadCount, isSearch: false },
                            { name: "navSaved", label: qsTr("Saved"), icon: "bookmark", activeIcon: "bookmark_filled", idx: 3, badge: 0, isSearch: false },
                            { name: "navProfile", label: qsTr("Profile"), icon: "user", activeIcon: "user", idx: 4, badge: 0, isSearch: false }
                        ]

                        Rectangle {
                            required property var modelData
                            objectName: modelData.name
                            readonly property bool selected: modelData.isSearch
                                ? win.showSearchDrawer
                                : (!win.showSearchDrawer && win.tab === modelData.idx)
                            Layout.fillWidth: true
                            Layout.preferredHeight: 48
                            radius: 8
                            color: navMouse.containsMouse ? "#1A1A1A" : "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 16

                                Item {
                                    Layout.preferredWidth: 24
                                    Layout.preferredHeight: 24

                                    IgIcon {
                                        visible: modelData.idx !== 4
                                        anchors.centerIn: parent
                                        name: selected ? modelData.activeIcon : modelData.icon
                                        size: 24
                                        tint: "#F5F5F5"
                                    }

                                    AvatarBadge {
                                        visible: modelData.idx === 4
                                        anchors.centerIn: parent
                                        size: 26
                                        showRing: selected
                                        unseen: true
                                        ringWidth: 1.5
                                        name: backend.currentUsername || "?"
                                        imageUrl: backend.profile.profilePicUrl || ""
                                    }

                                    // Unread red badge dot/pill on Messages icon
                                    Rectangle {
                                        visible: modelData.badge > 0
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.topMargin: -4
                                        anchors.rightMargin: -6
                                        height: 16
                                        width: Math.max(16, badgeTxt.implicitWidth + 6)
                                        radius: 8
                                        color: "#FF3040"
                                        border.width: 1.5
                                        border.color: "#000000"
                                        Label {
                                            id: badgeTxt
                                            anchors.centerIn: parent
                                            text: modelData.badge > 9 ? "9+" : String(modelData.badge)
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 9
                                            font.weight: Font.Bold
                                            color: "#FFFFFF"
                                        }
                                    }
                                }

                                Label {
                                    visible: win.wideSidebar
                                    Layout.fillWidth: true
                                    text: modelData.label
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 16
                                    font.weight: selected ? Font.Bold : Font.Normal
                                    color: "#F5F5F5"
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                id: navMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.isSearch) {
                                        win.showSearchDrawer = !win.showSearchDrawer
                                        if (win.showSearchDrawer) drawerSearchInput.forceActiveFocus()
                                    } else {
                                        win.showSearchDrawer = false
                                        win.tab = modelData.idx
                                        if (modelData.idx === 1 && backend.reels.length === 0) backend.loadReels(false)
                                        if (modelData.idx === 3) backend.loadSaved()
                                        if (modelData.idx === 4) { win.profileSubTab = 0; backend.loadProfile("") }
                                    }
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    // Bottom-pinned More menu button
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        radius: 8
                        color: moreMouse.containsMouse ? "#1A1A1A" : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 16

                            IgIcon {
                                Layout.preferredWidth: 24
                                Layout.preferredHeight: 24
                                name: "more"
                                size: 24
                                tint: "#F5F5F5"
                            }

                            Label {
                                visible: win.wideSidebar
                                Layout.fillWidth: true
                                text: qsTr("More")
                                font.family: "Adwaita Sans"
                                font.pixelSize: 16
                                font.weight: win.showSettings ? Font.Bold : Font.Normal
                                color: "#F5F5F5"
                            }
                        }

                        MouseArea {
                            id: moreMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.showSettings = !win.showSettings
                        }
                    }
                }

                // Right hairline separator
                Rectangle {
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: 1
                    color: "#262626"
                }
            }
        }

        StoryOverlay {
            id: storyOverlay
            anchors.fill: parent
            showing: win.storyOverlayOpen
            onClosed: {
                win.storyOverlayOpen = false
                backend.closeStories()
            }
        }

        // More / Settings popover overlay (anchored bottom-left above More button)
        Rectangle {
            visible: win.showSettings
            anchors.fill: parent
            color: "transparent"
            z: 65

            MouseArea {
                anchors.fill: parent
                onClicked: win.showSettings = false
            }

            SurfaceCard {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.bottomMargin: 76
                anchors.leftMargin: 12
                width: 266
                height: settingsCol.implicitHeight + 24
                cornerRadius: 16
                tintColor: "#262626"
                rimColor: "#363636"
                contentMargin: 12

                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    id: settingsCol
                    anchors.fill: parent
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.margins: 8
                        spacing: 10
                        AvatarBadge {
                            size: 36
                            name: backend.currentUsername || "?"
                            imageUrl: backend.profile.profilePicUrl || ""
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Label {
                                Layout.fillWidth: true
                                text: backend.currentUsername || "user"
                                font.family: "Adwaita Sans"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                color: "#F5F5F5"
                                elide: Text.ElideRight
                            }
                            Label {
                                text: (backend.mockMode ? qsTr("Demo") : qsTr("Live")) + " · "
                                      + (backend.realtimeStatus === "connected" ? qsTr("Realtime") : qsTr("Polling"))
                                font.family: "Adwaita Sans"
                                font.pixelSize: 11
                                color: backend.realtimeStatus === "connected" ? "#00BA7C" : "#F59E0B"
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: "#363636"
                    }

                    GlassButton {
                        Layout.fillWidth: true
                        ghost: true
                        iconName: "refresh"
                        text: qsTr("Refresh")
                        onClicked: {
                            backend.refreshAll()
                            win.showSettings = false
                        }
                    }

                    GlassButton {
                        Layout.fillWidth: true
                        ghost: true
                        iconName: "keyboard"
                        text: qsTr("Keyboard shortcuts")
                        onClicked: {
                            win.showSettings = false
                            win.showHelp = true
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: "#363636"
                    }

                    GlassButton {
                        Layout.fillWidth: true
                        danger: true
                        iconName: "logout"
                        text: qsTr("Log out")
                        onClicked: {
                            win.showSettings = false
                            backend.logout()
                        }
                    }
                }
            }
        }

        // Status toast
        SurfaceCard {
            visible: backend.statusMessage !== ""
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottomMargin: 24
            width: Math.min(parent.width - 80, toastRow.implicitWidth + 32)
            height: 40
            cornerRadius: 8
            tintColor: "#262626"
            rimColor: "#363636"
            z: 60

            RowLayout {
                id: toastRow
                anchors.centerIn: parent
                spacing: 12
                Label {
                    text: backend.statusMessage
                    font.family: "Adwaita Sans"
                    font.pixelSize: 13
                    color: "#F5F5F5"
                }
                IgIcon {
                    name: "close"
                    size: 14
                    tint: "#A8A8A8"
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: backend.dismissStatus()
                    }
                }
            }
        }

        // Shortcuts overlay
        Rectangle {
            objectName: "help"
            visible: win.showHelp
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.72)
            z: 70

            MouseArea {
                anchors.fill: parent
                onClicked: win.showHelp = false
            }

            SurfaceCard {
                anchors.centerIn: parent
                width: 380
                height: helpCol.implicitHeight + 48
                cornerRadius: 12
                tintColor: "#262626"
                rimColor: "#363636"
                contentMargin: 24

                ColumnLayout {
                    id: helpCol
                    anchors.fill: parent
                    spacing: 12

                    Label {
                        text: qsTr("Keyboard shortcuts")
                        font.family: "Adwaita Sans"
                        font.pixelSize: 16
                        font.weight: Font.Bold
                        color: "#F5F5F5"
                    }

                    Repeater {
                        model: [
                            ["1–5", qsTr("Switch tabs")],
                            ["R", qsTr("Refresh")],
                            ["← / →", qsTr("Previous / next story")],
                            ["↑ / ↓", qsTr("Previous / next reel")],
                            ["?", qsTr("Show or hide shortcuts")],
                            ["Esc", qsTr("Close overlay")],
                            ["Q", qsTr("Quit")]
                        ]
                        RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Label {
                                Layout.preferredWidth: 74
                                text: modelData[0]
                                font.family: "Adwaita Sans"
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: "#0095F6"
                            }
                            Label {
                                Layout.fillWidth: true
                                text: modelData[1]
                                font.family: "Adwaita Sans"
                                font.pixelSize: 13
                                color: "#F5F5F5"
                            }
                        }
                    }
                }
            }
        }
    }

    Dialog {
        id: commentsPopup
        anchors.centerIn: Overlay.overlay
        modal: true
        width: 460
        height: 520
        title: qsTr("Comments")
        Material.roundedScale: Material.SmallScale
        Material.elevation: 0
        background: SurfaceCard { cornerRadius: 12; tintColor: "#262626"; rimColor: "#363636" }
        onOpened: commentInput.forceActiveFocus()

        ColumnLayout {
            anchors.fill: parent
            spacing: 10
            LayoutMirroring.enabled: win.rightToLeft
            LayoutMirroring.childrenInherit: true

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 12
                model: backend.comments

                delegate: RowLayout {
                    required property var modelData
                    width: ListView.view.width
                    spacing: 10

                    AvatarBadge {
                        size: 32
                        name: modelData.username || "?"
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Label {
                            text: modelData.username || ""
                            font.family: "Adwaita Sans"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: "#F5F5F5"
                        }
                        Label {
                            Layout.fillWidth: true
                            text: modelData.text || ""
                            font.family: "Adwaita Sans"
                            font.pixelSize: 13
                            color: "#F5F5F5"
                            wrapMode: Text.Wrap
                        }
                    }
                }

                Label {
                    anchors.centerIn: parent
                    visible: backend.comments.length === 0
                    text: backend.commentsLoading ? qsTr("Loading comments...") : qsTr("No comments yet.")
                    font.family: "Adwaita Sans"
                    color: "#A8A8A8"
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                radius: 20
                color: "#121212"
                border.width: 1
                border.color: "#363636"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 8

                    TextInput {
                        id: commentInput
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        verticalAlignment: TextInput.AlignVCenter
                        color: "#F5F5F5"
                        selectionColor: "#0095F6"
                        font.family: "Adwaita Sans"
                        font.pixelSize: 13
                        clip: true
                        onAccepted: {
                            if (text.trim() === "") return
                            backend.addComment(backend.commentsMediaId, text)
                            text = ""
                        }

                        Label {
                            visible: commentInput.text.length === 0
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: qsTr("Add a comment...")
                            font.family: "Adwaita Sans"
                            font.pixelSize: 13
                            color: "#A8A8A8"
                        }
                    }

                    Label {
                        text: qsTr("Post")
                        font.family: "Adwaita Sans"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: commentInput.text.trim().length > 0 ? "#0095F6" : "#555555"
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: commentInput.accepted()
                        }
                    }
                }
            }
        }
    }

    Dialog {
        id: detailPopup
        anchors.centerIn: Overlay.overlay
        modal: true
        width: 520
        height: 660
        Material.roundedScale: Material.SmallScale
        Material.elevation: 0
        background: SurfaceCard { cornerRadius: 12; tintColor: "#000000"; rimColor: "#262626" }

        ScrollView {
            anchors.fill: parent
            clip: true
            LayoutMirroring.enabled: win.rightToLeft
            LayoutMirroring.childrenInherit: true

            PostCard {
                width: detailPopup.availableWidth
                visible: win.detailPost !== null
                post: win.detailPost || ({})
                showOpenButton: false
                showDivider: false
                onOpenComments: function(mediaId) {
                    detailPopup.close()
                    win.openCommentsSheet(mediaId)
                }
                onOpenProfile: function(username) {
                    detailPopup.close()
                    win.openProfileView(username)
                }
                onOpenReels: function(mediaId) {
                    detailPopup.close()
                    win.openReelInViewer(mediaId)
                }
            }
        }
    }
}
