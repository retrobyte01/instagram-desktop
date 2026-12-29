import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: 1220
    height: 800
    minimumWidth: 880
    minimumHeight: 580
    visible: true
    title: qsTr("Instagram")
    color: theme.light ? "#EDF1F8" : "#0B0D14"

    Material.theme: theme.light ? Material.Light : Material.Dark
    Material.accent: theme.accent
    Material.background: theme.background
    Material.foreground: theme.foreground

    readonly property bool rightToLeft: Qt.application.layoutDirection === Qt.RightToLeft

    // 0: Feed, 1: Stories, 2: Messages, 3: Profile, 4: Saved
    property int tab: 0
    property bool showHelp: false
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

    function formatNumber(n) {
        const v = Number(n || 0)
        if (v >= 1000000) return (v / 1000000).toFixed(1) + "M"
        if (v >= 1000) return (v / 1000).toFixed(1) + "K"
        return String(v)
    }

    function openProfileView(username) {
        win.tab = 3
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

    // Keyboard shortcuts (disabled while typing into fields or popups).
    Shortcut { sequence: "1"; enabled: !win.typing && backend.authenticated; onActivated: win.tab = 0 }
    Shortcut { sequence: "2"; enabled: !win.typing && backend.authenticated; onActivated: win.tab = 1 }
    Shortcut { sequence: "3"; enabled: !win.typing && backend.authenticated; onActivated: win.tab = 2 }
    Shortcut { sequence: "4"; enabled: !win.typing && backend.authenticated; onActivated: { win.tab = 3; backend.loadProfile("") } }
    Shortcut { sequence: "5"; enabled: !win.typing && backend.authenticated; onActivated: { win.tab = 4; backend.loadSaved() } }
    Shortcut { sequence: "R"; enabled: !win.typing && backend.authenticated; onActivated: backend.refreshAll() }
    Shortcut { sequence: "?"; enabled: !win.typing; onActivated: win.showHelp = !win.showHelp }
    Shortcut {
        sequence: "Left"
        enabled: win.storyOverlayOpen
        onActivated: storyOverlay.prev()
    }
    Shortcut {
        sequence: "Right"
        enabled: win.storyOverlayOpen
        onActivated: storyOverlay.next()
    }
    Shortcut {
        sequence: "Escape"
        onActivated: {
            if (win.storyOverlayOpen) {
                win.storyOverlayOpen = false
                backend.closeStories()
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

    // Ambient aurora backdrop so every Liquid Glass layer refracts rich depth.
    Item {
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: theme.light ? "#EEF2FA" : "#0A0C14" }
                GradientStop { position: 1.0; color: theme.light ? "#F7EFF6" : "#110F1D" }
            }
        }

        Rectangle {
            width: 560
            height: 560
            x: -140
            y: -180
            radius: 280
            gradient: Gradient {
                GradientStop { position: 0.0; color: theme.light ? Qt.rgba(0.95, 0.56, 0.72, 0.34) : Qt.rgba(0.84, 0.16, 0.46, 0.24) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Rectangle {
            width: 640
            height: 640
            x: parent.width - 420
            y: parent.height - 440
            radius: 320
            gradient: Gradient {
                GradientStop { position: 0.0; color: theme.light ? Qt.rgba(0.45, 0.62, 0.98, 0.30) : Qt.rgba(0.31, 0.36, 0.84, 0.26) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Rectangle {
            width: 480
            height: 480
            x: parent.width * 0.32
            y: parent.height * 0.18
            radius: 240
            gradient: Gradient {
                GradientStop { position: 0.0; color: theme.light ? Qt.rgba(0.99, 0.78, 0.48, 0.22) : Qt.rgba(0.96, 0.49, 0.12, 0.11) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
    }

    // Mirrored root for RTL languages.
    Item {
        anchors.fill: parent
        LayoutMirroring.enabled: win.rightToLeft
        LayoutMirroring.childrenInherit: true

        // LOGIN / 2FA LIQUID GLASS VIEW
        Item {
            anchors.fill: parent
            visible: !backend.authenticated

            LiquidGlass {
                anchors.centerIn: parent
                width: Math.min(parent.width - 48, 430)
                height: loginCol.implicitHeight + 64
                cornerRadius: 30
                contentMargin: 32

                ColumnLayout {
                    id: loginCol
                    anchors.fill: parent
                    spacing: 16

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 12

                        Image {
                            source: "qrc:/instagram-desktop.svg"
                            sourceSize: Qt.size(44, 44)
                            Layout.preferredWidth: 44
                            Layout.preferredHeight: 44
                        }

                        ColumnLayout {
                            spacing: 0
                            Label {
                                text: qsTr("Instagram")
                                font.pixelSize: 24
                                font.weight: Font.Bold
                                color: theme.foreground
                            }
                            Label {
                                text: qsTr("Liquid Glass for Linux")
                                font.pixelSize: 12
                                color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.62)
                            }
                        }
                    }

                    Rectangle {
                        visible: backend.authError !== ""
                        Layout.fillWidth: true
                        Layout.preferredHeight: errLabel.implicitHeight + 18
                        radius: 14
                        color: Qt.rgba(0.95, 0.26, 0.36, theme.light ? 0.12 : 0.20)
                        border.width: 1
                        border.color: Qt.rgba(0.95, 0.26, 0.36, 0.45)

                        Label {
                            id: errLabel
                            anchors.fill: parent
                            anchors.margins: 9
                            text: backend.authError
                            font.pixelSize: 12
                            color: theme.light ? "#B91C1C" : "#FCA5A5"
                            wrapMode: Text.Wrap
                        }
                    }

                    ColumnLayout {
                        visible: !backend.needsVerification
                        Layout.fillWidth: true
                        spacing: 12

                        TextField {
                            id: usernameField
                            objectName: "usernameField"
                            Layout.fillWidth: true
                            placeholderText: qsTr("Username")
                            Material.roundedScale: theme.radius
                            onAccepted: passwordField.forceActiveFocus()
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            TextField {
                                id: passwordField
                                objectName: "passwordField"
                                Layout.fillWidth: true
                                placeholderText: qsTr("Password")
                                echoMode: win.showPassword ? TextInput.Normal : TextInput.Password
                                Material.roundedScale: theme.radius
                                onAccepted: backend.login(usernameField.text, passwordField.text, win.useSmsOtp)
                            }

                            GlassButton {
                                compact: true
                                iconText: win.showPassword ? "◉" : "○"
                                onClicked: win.showPassword = !win.showPassword
                            }
                        }

                        CheckBox {
                            text: qsTr("Request SMS code for 2FA")
                            checked: win.useSmsOtp
                            onToggled: win.useSmsOtp = checked
                        }

                        GlassButton {
                            Layout.fillWidth: true
                            primary: true
                            text: backend.authBusy ? qsTr("Signing in...") : qsTr("Sign in")
                            onClicked: if (!backend.authBusy) backend.login(usernameField.text, passwordField.text, win.useSmsOtp)
                        }
                    }

                    ColumnLayout {
                        visible: backend.needsVerification
                        Layout.fillWidth: true
                        spacing: 12

                        Label {
                            Layout.fillWidth: true
                            text: backend.verificationMessage
                            font.pixelSize: 12
                            color: theme.foreground
                            wrapMode: Text.Wrap
                        }

                        TextField {
                            id: otpField
                            Layout.fillWidth: true
                            placeholderText: qsTr("6-digit code or backup code")
                            Material.roundedScale: theme.radius
                            onAccepted: backend.submitVerificationCode(otpField.text)
                        }

                        GlassButton {
                            Layout.fillWidth: true
                            primary: true
                            text: backend.authBusy ? qsTr("Verifying...") : qsTr("Verify code")
                            onClicked: if (!backend.authBusy) backend.submitVerificationCode(otpField.text)
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.12)
                    }

                    GlassButton {
                        objectName: "demoButton"
                        Layout.fillWidth: true
                        iconText: "✦"
                        text: qsTr("Explore Demo Mode")
                        onClicked: backend.startMockDemo()
                    }

                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("Protocol baseline %1 · Unofficial client").arg(backend.appVersion)
                        font.pixelSize: 10
                        color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.45)
                    }
                }
            }
        }

        // AUTHENTICATED MAIN SHELL
        RowLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 16
            visible: backend.authenticated

            LiquidGlass {
                Layout.preferredWidth: 224
                Layout.fillHeight: true
                cornerRadius: 26
                contentMargin: 16

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.bottomMargin: 10
                        spacing: 10

                        Image {
                            source: "qrc:/instagram-desktop.svg"
                            sourceSize: Qt.size(34, 34)
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Label {
                                text: qsTr("Instagram")
                                font.pixelSize: 17
                                font.weight: Font.Bold
                                color: theme.foreground
                            }
                            Label {
                                text: backend.mockMode ? qsTr("Demo mode") : qsTr("Live session")
                                font.pixelSize: 10
                                color: backend.mockMode ? theme.accent : "#10B981"
                            }
                        }
                    }

                    GlassButton {
                        objectName: "navFeed"
                        Layout.fillWidth: true
                        iconText: "⌂"
                        text: qsTr("Feed")
                        active: win.tab === 0
                        onClicked: win.tab = 0
                    }

                    GlassButton {
                        objectName: "navStories"
                        Layout.fillWidth: true
                        iconText: "◎"
                        text: qsTr("Stories")
                        active: win.tab === 1
                        onClicked: win.tab = 1
                    }

                    GlassButton {
                        objectName: "navMessages"
                        Layout.fillWidth: true
                        iconText: "✉"
                        text: qsTr("Messages")
                        active: win.tab === 2
                        badgeCount: backend.unreadCount
                        onClicked: win.tab = 2
                    }

                    GlassButton {
                        objectName: "navProfile"
                        Layout.fillWidth: true
                        iconText: "◉"
                        text: qsTr("Profile")
                        active: win.tab === 3
                        onClicked: {
                            win.tab = 3
                            backend.loadProfile("")
                        }
                    }

                    GlassButton {
                        objectName: "navSaved"
                        Layout.fillWidth: true
                        iconText: "★"
                        text: qsTr("Saved")
                        active: win.tab === 4
                        onClicked: {
                            win.tab = 4
                            backend.loadSaved()
                        }
                    }

                    Item { Layout.fillHeight: true }

                    LiquidGlass {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 54
                        cornerRadius: 16
                        elevated: false
                        contentMargin: 10

                        RowLayout {
                            anchors.fill: parent
                            spacing: 9
                            AvatarBadge {
                                size: 32
                                name: backend.currentUsername || "?"
                                imageUrl: backend.profile.profilePicUrl || ""
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Label {
                                    Layout.fillWidth: true
                                    text: "@" + (backend.currentUsername || "user")
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    color: theme.foreground
                                    elide: Text.ElideRight
                                }
                                RowLayout {
                                    spacing: 4
                                    Rectangle {
                                        Layout.preferredWidth: 6
                                        Layout.preferredHeight: 6
                                        radius: 3
                                        color: backend.realtimeStatus === "connected" ? "#10B981" : "#F59E0B"
                                    }
                                    Label {
                                        text: backend.realtimeStatus === "connected" ? qsTr("Realtime") : qsTr("Polling")
                                        font.pixelSize: 10
                                        color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.58)
                                    }
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        GlassButton {
                            Layout.fillWidth: true
                            compact: true
                            iconText: "↻"
                            text: qsTr("Refresh")
                            onClicked: backend.refreshAll()
                        }

                        GlassButton {
                            compact: true
                            iconText: "?"
                            onClicked: win.showHelp = !win.showHelp
                        }
                    }

                    GlassButton {
                        Layout.fillWidth: true
                        compact: true
                        danger: true
                        text: qsTr("Sign out")
                        onClicked: backend.logout()
                    }
                }
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: win.tab

                // TAB 0: HOME FEED + STORIES TRAY
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 14

                        LiquidGlass {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 106
                            cornerRadius: 24
                            contentMargin: 14

                            ListView {
                                anchors.fill: parent
                                orientation: ListView.Horizontal
                                spacing: 14
                                clip: true
                                model: backend.storyTray

                                delegate: Column {
                                    required property var modelData
                                    width: 66
                                    spacing: 5
                                    anchors.verticalCenter: parent.verticalCenter

                                    AvatarBadge {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        size: 56
                                        showRing: true
                                        unseen: Boolean(modelData.hasUnseen)
                                        name: modelData.username || "?"
                                        imageUrl: modelData.profilePicUrl || ""

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.openStoriesFor(String(modelData.pk))
                                        }
                                    }

                                    Label {
                                        width: parent.width
                                        horizontalAlignment: Text.AlignHCenter
                                        text: modelData.username || ""
                                        font.pixelSize: 10
                                        color: theme.foreground
                                        elide: Text.ElideRight
                                    }
                                }

                                Label {
                                    anchors.centerIn: parent
                                    visible: backend.storyTray.length === 0
                                    text: qsTr("No active stories yet")
                                    font.pixelSize: 12
                                    color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.55)
                                }
                            }
                        }

                        ListView {
                            id: feedList
                            objectName: "feedList"
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 16
                            model: backend.feedPosts

                            delegate: Item {
                                required property var modelData
                                width: feedList.width
                                height: card.implicitHeight

                                PostCard {
                                    id: card
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: Math.min(parent.width - 12, 620)
                                    post: modelData
                                    onOpenComments: function(mediaId) { win.openCommentsSheet(mediaId) }
                                    onOpenProfile: function(username) { win.openProfileView(username) }
                                    onOpenDetail: function(postData) { win.openDetailSheet(postData) }
                                }
                            }

                            footer: Item {
                                width: feedList.width
                                height: backend.feedHasMore ? 68 : 16

                                GlassButton {
                                    visible: backend.feedHasMore
                                    anchors.centerIn: parent
                                    text: backend.feedLoading ? qsTr("Loading...") : qsTr("Load more posts")
                                    onClicked: backend.loadFeed(true)
                                }
                            }

                            Label {
                                anchors.centerIn: parent
                                visible: backend.feedPosts.length === 0
                                text: backend.feedLoading ? qsTr("Loading feed...") : qsTr("No posts to display yet.")
                                font.pixelSize: 14
                                color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.60)
                            }
                        }
                    }
                }

                // TAB 1: STORIES GRID
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 14

                        LiquidGlass {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 62
                            cornerRadius: 20
                            contentMargin: 16

                            RowLayout {
                                anchors.fill: parent
                                Label {
                                    text: qsTr("Stories")
                                    font.pixelSize: 18
                                    font.weight: Font.Bold
                                    color: theme.foreground
                                }
                                Item { Layout.fillWidth: true }
                                GlassButton {
                                    compact: true
                                    iconText: "↻"
                                    text: qsTr("Refresh")
                                    onClicked: backend.loadStoryTray()
                                }
                            }
                        }

                        GridView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            cellWidth: Math.max(170, Math.floor(width / Math.max(2, Math.floor(width / 190))))
                            cellHeight: 230
                            model: backend.storyTray

                            delegate: Item {
                                required property var modelData
                                width: GridView.view.cellWidth
                                height: GridView.view.cellHeight

                                LiquidGlass {
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    cornerRadius: 24
                                    contentMargin: 16

                                    ColumnLayout {
                                        anchors.centerIn: parent
                                        spacing: 12

                                        AvatarBadge {
                                            Layout.alignment: Qt.AlignHCenter
                                            size: 92
                                            showRing: true
                                            unseen: Boolean(modelData.hasUnseen)
                                            name: modelData.username || "?"
                                            imageUrl: modelData.profilePicUrl || ""
                                        }

                                        Label {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: "@" + (modelData.username || "")
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: theme.foreground
                                        }

                                        Label {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: modelData.hasUnseen ? qsTr("New story") : qsTr("Viewed")
                                            font.pixelSize: 11
                                            color: modelData.hasUnseen
                                                ? theme.accent
                                                : Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.55)
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.openStoriesFor(String(modelData.pk))
                                    }
                                }
                            }

                            Label {
                                anchors.centerIn: parent
                                visible: backend.storyTray.length === 0
                                text: qsTr("No active stories right now.")
                                color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.60)
                            }
                        }
                    }
                }

                // TAB 2: DIRECT MESSAGES
                Item {
                    RowLayout {
                        anchors.fill: parent
                        spacing: 14

                        LiquidGlass {
                            Layout.preferredWidth: 310
                            Layout.fillHeight: true
                            cornerRadius: 24
                            contentMargin: 14

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 10

                                RowLayout {
                                    Layout.fillWidth: true
                                    Label {
                                        text: qsTr("Messages")
                                        font.pixelSize: 18
                                        font.weight: Font.Bold
                                        color: theme.foreground
                                    }
                                    Item { Layout.fillWidth: true }
                                    Label {
                                        text: backend.realtimeStatus === "connected" ? "● " + qsTr("Live") : "○ " + qsTr("Sync")
                                        font.pixelSize: 11
                                        color: backend.realtimeStatus === "connected" ? "#10B981" : "#F59E0B"
                                    }
                                }

                                TextField {
                                    id: userSearchField
                                    Layout.fillWidth: true
                                    placeholderText: qsTr("Search people...")
                                    Material.roundedScale: theme.radius
                                    onTextChanged: backend.searchUsers(text)
                                }

                                ListView {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true
                                    spacing: 6
                                    model: userSearchField.text.trim() !== "" ? backend.searchResults : backend.threads

                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool isSearch: userSearchField.text.trim() !== ""
                                        readonly property bool isActive: !isSearch && String(modelData.id) === backend.activeThreadId
                                        width: ListView.view.width
                                        height: 66
                                        radius: 16
                                        color: isActive
                                            ? Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, theme.light ? 0.16 : 0.24)
                                            : (threadMouse.containsMouse
                                                ? (theme.light ? Qt.rgba(0, 0, 0, 0.05) : Qt.rgba(1, 1, 1, 0.08))
                                                : "transparent")

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            spacing: 10

                                            AvatarBadge {
                                                size: 42
                                                name: isSearch ? (modelData.username || "?") : (modelData.title || "?")
                                                imageUrl: isSearch ? (modelData.profilePicUrl || "") : (modelData.avatarUrl || "")
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 2
                                                Label {
                                                    Layout.fillWidth: true
                                                    text: isSearch ? ("@" + modelData.username) : (modelData.title || "")
                                                    font.pixelSize: 13
                                                    font.weight: (!isSearch && modelData.unread) ? Font.Bold : Font.DemiBold
                                                    color: theme.foreground
                                                    elide: Text.ElideRight
                                                }
                                                Label {
                                                    Layout.fillWidth: true
                                                    text: isSearch ? (modelData.fullName || "") : (modelData.preview || "")
                                                    font.pixelSize: 11
                                                    color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.62)
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            Rectangle {
                                                visible: !isSearch && Boolean(modelData.unread)
                                                Layout.preferredWidth: 8
                                                Layout.preferredHeight: 8
                                                radius: 4
                                                color: theme.accent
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
                                                    backend.openThread(String(modelData.id), String(modelData.title))
                                                }
                                            }
                                        }
                                    }

                                    Label {
                                        anchors.centerIn: parent
                                        visible: backend.threads.length === 0 && userSearchField.text.trim() === ""
                                        text: backend.threadsLoading ? qsTr("Loading chats...") : qsTr("No conversations yet.")
                                        font.pixelSize: 12
                                        color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.55)
                                    }
                                }
                            }
                        }

                        LiquidGlass {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            cornerRadius: 24
                            contentMargin: 0

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 0

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 62
                                    color: "transparent"

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 18
                                        anchors.rightMargin: 18
                                        spacing: 12

                                        AvatarBadge {
                                            size: 36
                                            name: backend.activeThreadTitle || "?"
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 0
                                            Label {
                                                text: backend.activeThreadTitle !== "" ? backend.activeThreadTitle : qsTr("Select a chat")
                                                font.pixelSize: 15
                                                font.weight: Font.DemiBold
                                                color: theme.foreground
                                                elide: Text.ElideRight
                                            }
                                            Label {
                                                visible: backend.activeThreadId !== ""
                                                text: backend.realtimeStatus === "connected" ? qsTr("Active via MQTT") : qsTr("Synced via API")
                                                font.pixelSize: 10
                                                color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.55)
                                            }
                                        }
                                    }

                                    Rectangle {
                                        anchors.bottom: parent.bottom
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        height: 1
                                        color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.08)
                                    }
                                }

                                ListView {
                                    id: msgList
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true
                                    leftMargin: 18
                                    rightMargin: 18
                                    topMargin: 14
                                    bottomMargin: 14
                                    spacing: 10
                                    model: backend.messages
                                    onCountChanged: Qt.callLater(positionViewAtEnd)

                                    delegate: Item {
                                        id: msgDelegate
                                        required property var modelData
                                        readonly property bool outgoing: Boolean(modelData.isOutgoing)
                                        width: msgList.width - 36
                                        height: bubbleCol.implicitHeight

                                        ColumnLayout {
                                            id: bubbleCol
                                            anchors.right: msgDelegate.outgoing ? parent.right : undefined
                                            anchors.left: msgDelegate.outgoing ? undefined : parent.left
                                            width: Math.min(parent.width * 0.72, bubbleText.implicitWidth + 36)
                                            spacing: 4

                                            Rectangle {
                                                visible: msgDelegate.modelData.repliedTo !== undefined && msgDelegate.modelData.repliedTo !== null
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: replyLabel.implicitHeight + 10
                                                radius: 10
                                                color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.08)
                                                Label {
                                                    id: replyLabel
                                                    anchors.fill: parent
                                                    anchors.margins: 5
                                                    text: msgDelegate.modelData.repliedTo ? (msgDelegate.modelData.repliedTo.username + ": " + (msgDelegate.modelData.repliedTo.text || "")) : ""
                                                    font.pixelSize: 10
                                                    color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.70)
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            Rectangle {
                                                id: bubble
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: innerMsg.implicitHeight + 18
                                                radius: 18
                                                color: msgDelegate.outgoing
                                                    ? Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, theme.light ? 0.24 : 0.34)
                                                    : (theme.light ? Qt.rgba(1, 1, 1, 0.72) : Qt.rgba(1, 1, 1, 0.09))
                                                border.width: 1
                                                border.color: msgDelegate.outgoing
                                                    ? Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.45)
                                                    : Qt.rgba(1, 1, 1, theme.light ? 0.7 : 0.12)

                                                ColumnLayout {
                                                    id: innerMsg
                                                    anchors.fill: parent
                                                    anchors.margins: 10
                                                    spacing: 6

                                                    Image {
                                                        visible: (msgDelegate.modelData.itemType === "media") && (msgDelegate.modelData.imageUrl || "") !== ""
                                                        Layout.preferredWidth: 220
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
                                                        font.pixelSize: 13
                                                        color: theme.foreground
                                                        wrapMode: Text.Wrap
                                                    }
                                                }
                                            }

                                            RowLayout {
                                                spacing: 6
                                                Layout.alignment: msgDelegate.outgoing ? Qt.AlignRight : Qt.AlignLeft

                                                Repeater {
                                                    model: msgDelegate.modelData.reactions || []
                                                    Rectangle {
                                                        required property var modelData
                                                        height: 20
                                                        width: reactTxt.implicitWidth + 10
                                                        radius: 10
                                                        color: theme.light ? Qt.rgba(1, 1, 1, 0.7) : Qt.rgba(1, 1, 1, 0.10)
                                                        Label {
                                                            id: reactTxt
                                                            anchors.centerIn: parent
                                                            text: modelData.emoji || "♥"
                                                            font.pixelSize: 11
                                                        }
                                                    }
                                                }

                                                Label {
                                                    text: "♥"
                                                    font.pixelSize: 11
                                                    color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.45)
                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: backend.reactToMessage(String(msgDelegate.modelData.id), "❤️")
                                                    }
                                                }

                                                Label {
                                                    text: qsTr("Reply")
                                                    font.pixelSize: 10
                                                    color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.50)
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
                                                    font.pixelSize: 10
                                                    color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.50)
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
                                                    font.pixelSize: 10
                                                    color: "#FF5C72"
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
                                        color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.55)
                                    }
                                }

                                Rectangle {
                                    visible: win.replyToId !== "" || win.editingMessageId !== ""
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 16
                                    Layout.rightMargin: 16
                                    Layout.preferredHeight: 32
                                    radius: 10
                                    color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.14)

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 10
                                        Label {
                                            Layout.fillWidth: true
                                            text: win.editingMessageId !== ""
                                                ? qsTr("Editing message")
                                                : qsTr("Replying to: %1").arg(win.replyToPreview)
                                            font.pixelSize: 11
                                            color: theme.foreground
                                            elide: Text.ElideRight
                                        }
                                        Label {
                                            text: "✕"
                                            font.pixelSize: 11
                                            color: theme.foreground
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

                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.margins: 14
                                    spacing: 10

                                    TextField {
                                        id: msgInput
                                        Layout.fillWidth: true
                                        placeholderText: qsTr("Message...")
                                        Material.roundedScale: theme.radius
                                        onAccepted: {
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
                                    }

                                    GlassButton {
                                        primary: true
                                        text: win.editingMessageId !== "" ? qsTr("Save") : qsTr("Send")
                                        onClicked: msgInput.accepted()
                                    }
                                }
                            }
                        }
                    }
                }

                // TAB 3: PROFILE
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 16

                        LiquidGlass {
                            Layout.fillWidth: true
                            Layout.preferredHeight: profileHeaderRow.implicitHeight + 48
                            cornerRadius: 26
                            contentMargin: 24

                            RowLayout {
                                id: profileHeaderRow
                                anchors.fill: parent
                                spacing: 26

                                AvatarBadge {
                                    size: 108
                                    showRing: true
                                    unseen: true
                                    name: backend.profile.username || "?"
                                    imageUrl: backend.profile.profilePicUrl || ""
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 12

                                        Label {
                                            text: "@" + (backend.profile.username || "")
                                            font.pixelSize: 22
                                            font.weight: Font.Bold
                                            color: theme.foreground
                                        }

                                        Label {
                                            visible: Boolean(backend.profile.isVerified)
                                            text: "✓"
                                            font.pixelSize: 16
                                            font.weight: Font.Bold
                                            color: "#3B82F6"
                                        }

                                        Item { Layout.fillWidth: true }

                                        GlassButton {
                                            visible: !Boolean(backend.profile.isOwnProfile) && (backend.profile.pk || "") !== ""
                                            primary: !Boolean(backend.profile.isFollowing)
                                            text: backend.profile.isFollowing
                                                ? qsTr("Following")
                                                : (backend.profile.isRequested ? qsTr("Requested") : qsTr("Follow"))
                                            onClicked: backend.toggleFollow()
                                        }
                                    }

                                    RowLayout {
                                        spacing: 22
                                        Label {
                                            text: qsTr("%1 posts").arg(win.formatNumber(backend.profile.mediaCount))
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: theme.foreground
                                        }
                                        Label {
                                            text: qsTr("%1 followers").arg(win.formatNumber(backend.profile.followerCount))
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: theme.foreground
                                        }
                                        Label {
                                            text: qsTr("%1 following").arg(win.formatNumber(backend.profile.followingCount))
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: theme.foreground
                                        }
                                    }

                                    Label {
                                        visible: (backend.profile.fullName || "") !== ""
                                        text: backend.profile.fullName || ""
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: theme.foreground
                                    }

                                    Label {
                                        Layout.fillWidth: true
                                        visible: (backend.profile.biography || "") !== ""
                                        text: backend.profile.biography || ""
                                        font.pixelSize: 13
                                        color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.80)
                                        wrapMode: Text.Wrap
                                    }
                                }
                            }
                        }

                        GridView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            cellWidth: Math.floor(width / 3)
                            cellHeight: Math.floor(width / 3) * 0.85
                            model: backend.profile.posts || []

                            delegate: Item {
                                required property var modelData
                                width: GridView.view.cellWidth
                                height: GridView.view.cellHeight

                                LiquidGlass {
                                    anchors.fill: parent
                                    anchors.margins: 7
                                    cornerRadius: 20
                                    contentMargin: 0

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 20
                                        clip: true
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: theme.light ? "#E2E8F0" : "#1F2233" }
                                            GradientStop { position: 1.0; color: theme.light ? "#FCE7F3" : "#2D1E36" }
                                        }

                                        Image {
                                            id: gridImg
                                            anchors.fill: parent
                                            source: modelData.imageUrl || ""
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            visible: status === Image.Ready
                                        }

                                        Label {
                                            anchors.centerIn: parent
                                            visible: gridImg.status !== Image.Ready
                                            text: "◈"
                                            font.pixelSize: 28
                                            color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.45)
                                        }

                                        Rectangle {
                                            anchors.fill: parent
                                            color: Qt.rgba(0, 0, 0, 0.45)
                                            opacity: tileMouse.containsMouse ? 1.0 : 0.0
                                            Behavior on opacity { NumberAnimation { duration: 140 } }

                                            Label {
                                                anchors.centerIn: parent
                                                text: "♥ " + win.formatNumber(modelData.likeCount) + "   💬 " + win.formatNumber(modelData.commentCount)
                                                font.pixelSize: 13
                                                font.weight: Font.DemiBold
                                                color: "white"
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

                // TAB 4: SAVED POSTS
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 14

                        LiquidGlass {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 62
                            cornerRadius: 20
                            contentMargin: 16

                            RowLayout {
                                anchors.fill: parent
                                Label {
                                    text: qsTr("Saved posts")
                                    font.pixelSize: 18
                                    font.weight: Font.Bold
                                    color: theme.foreground
                                }
                                Item { Layout.fillWidth: true }
                                GlassButton {
                                    compact: true
                                    iconText: "↻"
                                    text: qsTr("Refresh")
                                    onClicked: backend.loadSaved()
                                }
                            }
                        }

                        GridView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            cellWidth: Math.floor(width / 3)
                            cellHeight: Math.floor(width / 3) * 0.85
                            model: backend.savedPosts

                            delegate: Item {
                                required property var modelData
                                width: GridView.view.cellWidth
                                height: GridView.view.cellHeight

                                LiquidGlass {
                                    anchors.fill: parent
                                    anchors.margins: 7
                                    cornerRadius: 20
                                    contentMargin: 0

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 20
                                        clip: true
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: theme.light ? "#E2E8F0" : "#1F2233" }
                                            GradientStop { position: 1.0; color: theme.light ? "#DBEAFE" : "#1E293B" }
                                        }

                                        Image {
                                            id: savedImg
                                            anchors.fill: parent
                                            source: modelData.imageUrl || ""
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            visible: status === Image.Ready
                                        }

                                        Label {
                                            anchors.centerIn: parent
                                            visible: savedImg.status !== Image.Ready
                                            text: "★"
                                            font.pixelSize: 28
                                            color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.45)
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.openDetailSheet(modelData)
                                        }
                                    }
                                }
                            }

                            Label {
                                anchors.centerIn: parent
                                visible: backend.savedPosts.length === 0
                                text: backend.savedLoading ? qsTr("Loading saved posts...") : qsTr("No saved posts yet.")
                                color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.55)
                            }
                        }
                    }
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

        // Floating status toast
        LiquidGlass {
            visible: backend.statusMessage !== ""
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottomMargin: 24
            width: Math.min(parent.width - 80, toastRow.implicitWidth + 32)
            height: 44
            cornerRadius: 22
            z: 60

            RowLayout {
                id: toastRow
                anchors.centerIn: parent
                spacing: 12
                Label {
                    text: backend.statusMessage
                    font.pixelSize: 12
                    color: theme.foreground
                }
                Label {
                    text: "✕"
                    font.pixelSize: 11
                    color: theme.foreground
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
            color: Qt.rgba(0, 0, 0, 0.45)
            z: 70

            MouseArea {
                anchors.fill: parent
                onClicked: win.showHelp = false
            }

            LiquidGlass {
                anchors.centerIn: parent
                width: 380
                height: helpCol.implicitHeight + 52
                cornerRadius: 26
                contentMargin: 26

                ColumnLayout {
                    id: helpCol
                    anchors.fill: parent
                    spacing: 10

                    Label {
                        text: qsTr("Keyboard shortcuts")
                        font.pixelSize: 18
                        font.weight: Font.Bold
                        color: theme.foreground
                    }

                    Repeater {
                        model: [
                            ["1–5", qsTr("Switch tabs")],
                            ["R", qsTr("Refresh")],
                            ["← / →", qsTr("Previous / next story")],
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
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: theme.accent
                            }
                            Label {
                                Layout.fillWidth: true
                                text: modelData[1]
                                font.pixelSize: 12
                                color: theme.foreground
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
        Material.roundedScale: theme.radius
        Material.elevation: 0
        background: LiquidGlass { cornerRadius: 24; glassOpacity: 0.90 }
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
                spacing: 10
                model: backend.comments

                delegate: RowLayout {
                    required property var modelData
                    width: ListView.view.width
                    spacing: 10

                    AvatarBadge {
                        size: 30
                        name: modelData.username || "?"
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Label {
                            text: "@" + (modelData.username || "")
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: theme.foreground
                        }
                        Label {
                            Layout.fillWidth: true
                            text: modelData.text || ""
                            font.pixelSize: 12
                            color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.85)
                            wrapMode: Text.Wrap
                        }
                    }
                }

                Label {
                    anchors.centerIn: parent
                    visible: backend.comments.length === 0
                    text: backend.commentsLoading ? qsTr("Loading comments...") : qsTr("No comments yet.")
                    color: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.55)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                TextField {
                    id: commentInput
                    Layout.fillWidth: true
                    placeholderText: qsTr("Add a comment...")
                    Material.roundedScale: theme.radius
                    onAccepted: {
                        backend.addComment(backend.commentsMediaId, text)
                        text = ""
                    }
                }
                GlassButton {
                    primary: true
                    compact: true
                    text: qsTr("Post")
                    onClicked: commentInput.accepted()
                }
            }
        }
    }

    Dialog {
        id: detailPopup
        anchors.centerIn: Overlay.overlay
        modal: true
        width: 560
        height: 600
        Material.roundedScale: theme.radius
        Material.elevation: 0
        background: LiquidGlass { cornerRadius: 26; glassOpacity: 0.90 }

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
                onOpenComments: function(mediaId) {
                    detailPopup.close()
                    win.openCommentsSheet(mediaId)
                }
                onOpenProfile: function(username) {
                    detailPopup.close()
                    win.openProfileView(username)
                }
            }
        }
    }
}
