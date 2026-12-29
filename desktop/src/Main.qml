import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Effects
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: 1280
    height: 820
    minimumWidth: 900
    minimumHeight: 600
    visible: true
    title: qsTr("Instagram")
    color: "#14110F"

    Material.theme: Material.Dark
    Material.accent: "#D97757"
    Material.background: "#14110F"
    Material.foreground: "#F5EFE6"

    readonly property bool rightToLeft: Qt.application.layoutDirection === Qt.RightToLeft

    // 0: Feed, 1: Stories, 2: Messages, 3: Profile, 4: Saved
    property int tab: 0
    // 0: All, 1: Photos, 2: Videos, 3: Saved
    property int feedFilter: 0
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

    readonly property var heroPost: (backend.feedPosts && backend.feedPosts.length > 0)
        ? backend.feedPosts[0]
        : null

    readonly property string heroImageUrl: heroPost ? String(heroPost.imageUrl || "") : ""

    readonly property var filteredFeedPosts: {
        const list = backend.feedPosts || []
        if (feedFilter === 0) return list
        if (feedFilter === 1) return list.filter(p => Number(p.mediaType || 1) !== 2)
        if (feedFilter === 2) return list.filter(p => Number(p.mediaType || 1) === 2)
        if (feedFilter === 3) return list.filter(p => Boolean(p.hasSaved))
        return list
    }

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

    // Keyboard shortcuts
    Shortcut { sequence: "1"; enabled: !win.typing && backend.authenticated; onActivated: win.tab = 0 }
    Shortcut { sequence: "2"; enabled: !win.typing && backend.authenticated; onActivated: win.tab = 1 }
    Shortcut { sequence: "3"; enabled: !win.typing && backend.authenticated; onActivated: win.tab = 2 }
    Shortcut { sequence: "4"; enabled: !win.typing && backend.authenticated; onActivated: { win.tab = 3; backend.loadProfile("") } }
    Shortcut { sequence: "5"; enabled: !win.typing && backend.authenticated; onActivated: { win.tab = 4; backend.loadSaved() } }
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

    // =========================================================================
    // FULL-BLEED ATMOSPHERIC BLURRED BACKDROP
    // =========================================================================
    Item {
        anchors.fill: parent

        // Rich warm espresso base with subtle dusk/amber atmosphere (fallback & blend base)
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: "#2A201A" }
                GradientStop { position: 0.42; color: "#1C1714" }
                GradientStop { position: 1.0; color: "#13100E" }
            }
        }

        // Silky warm ambient glow layer (blurred so zero hard edges show).
        Item {
            id: ambientShapes
            anchors.fill: parent
            visible: false

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: "#34241C" }
                    GradientStop { position: 0.45; color: "#1F1915" }
                    GradientStop { position: 1.0; color: "#13100E" }
                }
            }

            Rectangle {
                width: parent.width * 0.55
                height: parent.height * 0.55
                x: parent.width * 0.42
                y: -parent.height * 0.12
                radius: width / 2
                color: Qt.rgba(0.85, 0.47, 0.34, 0.42)
            }

            Rectangle {
                width: parent.width * 0.48
                height: parent.height * 0.52
                x: -parent.width * 0.12
                y: parent.height * 0.48
                radius: width / 2
                color: Qt.rgba(0.56, 0.44, 0.28, 0.28)
            }
        }

        MultiEffect {
            anchors.fill: parent
            anchors.margins: -40
            source: ambientShapes
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            autoPaddingEnabled: false
        }

        // Real blurred image backdrop echo when hero image is loaded.
        Image {
            id: bgSource
            anchors.fill: parent
            source: win.heroImageUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            visible: false
        }

        MultiEffect {
            anchors.fill: parent
            anchors.margins: -36
            source: bgSource
            visible: bgSource.status === Image.Ready
            blurEnabled: true
            blur: 0.92
            blurMax: 64
            brightness: -0.22
            saturation: 0.18
            autoPaddingEnabled: false
            opacity: 0.62
        }

        // Warm dark readability wash over the blurred backdrop.
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: Qt.rgba(0.08, 0.06, 0.05, 0.42) }
                GradientStop { position: 0.55; color: Qt.rgba(0.08, 0.07, 0.06, 0.68) }
                GradientStop { position: 1.0; color: Qt.rgba(0.07, 0.06, 0.05, 0.86) }
            }
        }
    }

    // Mirrored root for RTL languages.
    Item {
        anchors.fill: parent
        LayoutMirroring.enabled: win.rightToLeft
        LayoutMirroring.childrenInherit: true

        // =====================================================================
        // LOGIN / 2FA VIEW
        // =====================================================================
        Item {
            anchors.fill: parent
            visible: !backend.authenticated

            SurfaceCard {
                anchors.centerIn: parent
                width: Math.min(parent.width - 48, 430)
                height: loginCol.implicitHeight + 68
                cornerRadius: 24
                surfaceOpacity: 0.82
                contentMargin: 34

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
                                text: "instagram"
                                font.family: "Adwaita Sans"
                                font.pixelSize: 25
                                font.weight: Font.Bold
                                font.letterSpacing: -0.5
                                color: "#F5EFE6"
                            }
                            Label {
                                text: qsTr("Desktop client for Linux")
                                font.family: "Adwaita Sans"
                                font.pixelSize: 12
                                color: "#A59A90"
                            }
                        }
                    }

                    Rectangle {
                        visible: backend.authError !== ""
                        Layout.fillWidth: true
                        Layout.preferredHeight: errLabel.implicitHeight + 18
                        radius: 12
                        color: Qt.rgba(0.88, 0.32, 0.32, 0.18)
                        border.width: 1
                        border.color: Qt.rgba(0.92, 0.42, 0.42, 0.48)

                        Label {
                            id: errLabel
                            anchors.fill: parent
                            anchors.margins: 9
                            text: backend.authError
                            font.family: "Adwaita Sans"
                            font.pixelSize: 12
                            color: "#F8B4B4"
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
                            font.family: "Adwaita Sans"
                            Material.roundedScale: Material.SmallScale
                            onAccepted: passwordField.forceActiveFocus()
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            TextField {
                                id: passwordField
                                objectName: "passwordField"
                                Layout.fillWidth: true
                                placeholderText: qsTr("Password")
                                font.family: "Adwaita Sans"
                                echoMode: win.showPassword ? TextInput.Normal : TextInput.Password
                                Material.roundedScale: Material.SmallScale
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
                            font.family: "Adwaita Sans"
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
                            font.family: "Adwaita Sans"
                            font.pixelSize: 12
                            color: "#F5EFE6"
                            wrapMode: Text.Wrap
                        }

                        TextField {
                            id: otpField
                            Layout.fillWidth: true
                            placeholderText: qsTr("6-digit code or backup code")
                            font.family: "Adwaita Sans"
                            Material.roundedScale: Material.SmallScale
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
                        color: Qt.rgba(0.96, 0.94, 0.90, 0.12)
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
                        font.family: "Adwaita Sans"
                        font.pixelSize: 10
                        color: "#8A8077"
                    }
                }
            }
        }

        // =====================================================================
        // AUTHENTICATED MAIN SHELL (TOP FLOATING PILL NAV + CONTENT STACK)
        // =====================================================================
        Item {
            anchors.fill: parent
            visible: backend.authenticated

            StackLayout {
                anchors.fill: parent
                currentIndex: win.tab

                // -------------------------------------------------------------
                // TAB 0: FEED (HERO BANNER + FILTER PILLS + | STORIES + | FEED)
                // -------------------------------------------------------------
                Flickable {
                    id: feedScroll
                    contentWidth: width
                    contentHeight: feedPageCol.implicitHeight + 48
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: feedPageCol
                        width: feedScroll.width
                        spacing: 0

                        // Full-width atmospheric Hero Banner
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 410

                            // Hero background image or rich warm dusk art
                            Rectangle {
                                anchors.fill: parent
                                gradient: Gradient {
                                    orientation: Gradient.Vertical
                                    GradientStop { position: 0.0; color: "#3A2B22" }
                                    GradientStop { position: 0.55; color: "#28221D" }
                                    GradientStop { position: 1.0; color: "#1A1512" }
                                }

                                // Soft sunlit terracotta horizon glow (blurred via MultiEffect)
                                Item {
                                    id: heroGlowSrc
                                    anchors.fill: parent
                                    visible: false
                                    Rectangle {
                                        width: parent.width * 0.52
                                        height: 340
                                        anchors.right: parent.right
                                        anchors.rightMargin: -60
                                        anchors.verticalCenter: parent.verticalCenter
                                        radius: 170
                                        color: Qt.rgba(0.85, 0.47, 0.34, 0.42)
                                    }
                                    Rectangle {
                                        width: parent.width * 0.38
                                        height: 260
                                        anchors.right: parent.right
                                        anchors.rightMargin: parent.width * 0.18
                                        anchors.top: parent.top
                                        anchors.topMargin: -40
                                        radius: 130
                                        color: Qt.rgba(0.62, 0.52, 0.36, 0.28)
                                    }
                                }
                                MultiEffect {
                                    anchors.fill: parent
                                    source: heroGlowSrc
                                    blurEnabled: true
                                    blur: 1.0
                                    blurMax: 64
                                    autoPaddingEnabled: false
                                }

                                Image {
                                    id: heroImg
                                    anchors.fill: parent
                                    source: win.heroImageUrl
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: true
                                    visible: status === Image.Ready
                                }

                                // Left & bottom cinematic gradient scrim
                                Rectangle {
                                    anchors.fill: parent
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: Qt.rgba(0.08, 0.07, 0.06, 0.84) }
                                        GradientStop { position: 0.55; color: Qt.rgba(0.08, 0.07, 0.06, 0.42) }
                                        GradientStop { position: 1.0; color: Qt.rgba(0.08, 0.07, 0.06, 0.16) }
                                    }
                                }

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    height: 190
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: "transparent" }
                                        GradientStop { position: 1.0; color: Qt.rgba(0.08, 0.07, 0.06, 0.94) }
                                    }
                                }
                            }

                            // Hero text & primary actions (bottom-left, matching reference)
                            ColumnLayout {
                                anchors.left: parent.left
                                anchors.leftMargin: 36
                                anchors.right: parent.right
                                anchors.rightMargin: 36
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 38
                                spacing: 14
                                visible: win.heroPost !== null

                                Label {
                                    Layout.maximumWidth: 680
                                    text: win.heroPost ? ("@" + (win.heroPost.username || "")) : ""
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 40
                                    font.weight: Font.Bold
                                    font.letterSpacing: -0.8
                                    color: "#F8F3EC"
                                    elide: Text.ElideRight
                                }

                                Label {
                                    Layout.maximumWidth: 620
                                    visible: win.heroPost && (win.heroPost.caption || "") !== ""
                                    text: win.heroPost ? String(win.heroPost.caption || "") : ""
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 15
                                    color: Qt.rgba(0.96, 0.94, 0.90, 0.84)
                                    elide: Text.ElideRight
                                    maximumLineCount: 2
                                    wrapMode: Text.Wrap
                                }

                                // Metadata pills row
                                RowLayout {
                                    spacing: 8

                                    Label {
                                        text: win.heroPost && (win.heroPost.location || "") !== ""
                                            ? win.heroPost.location
                                            : (backend.mockMode ? qsTr("Demo mode") : qsTr("Live session"))
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                        color: Qt.rgba(0.96, 0.94, 0.90, 0.86)
                                    }

                                    Rectangle {
                                        width: 1; height: 12
                                        color: Qt.rgba(0.96, 0.94, 0.90, 0.32)
                                    }

                                    Rectangle {
                                        height: 24
                                        width: heroTypeLbl.implicitWidth + 16
                                        radius: 12
                                        color: Qt.rgba(0.10, 0.09, 0.08, 0.52)
                                        border.width: 1
                                        border.color: Qt.rgba(0.96, 0.94, 0.90, 0.28)
                                        Label {
                                            id: heroTypeLbl
                                            anchors.centerIn: parent
                                            text: win.heroPost && Number(win.heroPost.mediaType || 1) === 2 ? qsTr("Reel") : qsTr("Photo")
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            color: "#F5EFE6"
                                        }
                                    }

                                    Rectangle {
                                        height: 24
                                        width: heroLikeLbl.implicitWidth + 16
                                        radius: 12
                                        color: Qt.rgba(0.85, 0.47, 0.34, 0.26)
                                        border.width: 1
                                        border.color: Qt.rgba(0.85, 0.47, 0.34, 0.62)
                                        Label {
                                            id: heroLikeLbl
                                            anchors.centerIn: parent
                                            text: "♥ " + win.formatNumber(win.heroPost ? win.heroPost.likeCount : 0)
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                            color: "#F6C5B2"
                                        }
                                    }

                                    Rectangle {
                                        height: 24
                                        width: heroCmtLbl.implicitWidth + 16
                                        radius: 12
                                        color: Qt.rgba(0.10, 0.09, 0.08, 0.52)
                                        border.width: 1
                                        border.color: Qt.rgba(0.96, 0.94, 0.90, 0.28)
                                        Label {
                                            id: heroCmtLbl
                                            anchors.centerIn: parent
                                            text: "◉ " + win.formatNumber(win.heroPost ? win.heroPost.commentCount : 0)
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            color: "#F5EFE6"
                                        }
                                    }
                                }

                                // Action buttons row: solid terracotta Open + outlined Details + circular +
                                RowLayout {
                                    Layout.topMargin: 6
                                    spacing: 10

                                    GlassButton {
                                        primary: true
                                        iconText: "▶"
                                        text: qsTr("Open")
                                        onClicked: if (win.heroPost) win.openDetailSheet(win.heroPost)
                                    }

                                    GlassButton {
                                        iconText: "ⓘ"
                                        text: qsTr("Details")
                                        onClicked: if (win.heroPost) win.openCommentsSheet(String(win.heroPost.id))
                                    }

                                    GlassButton {
                                        iconText: win.heroPost && win.heroPost.hasSaved ? "★" : "+"
                                        onClicked: if (win.heroPost) backend.toggleSave(String(win.heroPost.id))
                                    }
                                }
                            }
                        }

                        // Lower section over blurred warm atmospheric backdrop
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 36
                            Layout.rightMargin: 36
                            Layout.topMargin: 20
                            spacing: 22

                            // Filter pill row (All / Photos / Videos / Saved)
                            RowLayout {
                                spacing: 10

                                Repeater {
                                    model: [
                                        { label: qsTr("Posts"), idx: 0 },
                                        { label: qsTr("Photos"), idx: 1 },
                                        { label: qsTr("Videos"), idx: 2 },
                                        { label: qsTr("Saved"), idx: 3 }
                                    ]
                                    GlassButton {
                                        required property var modelData
                                        compact: true
                                        text: modelData.label
                                        active: win.feedFilter === modelData.idx
                                        onClicked: win.feedFilter = modelData.idx
                                    }
                                }
                            }

                            // | Stories section header + horizontal tray
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 14

                                RowLayout {
                                    spacing: 10
                                    Rectangle {
                                        width: 3; height: 18; radius: 1.5
                                        color: "#D97757"
                                    }
                                    Label {
                                        text: qsTr("Stories")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 18
                                        font.weight: Font.Bold
                                        color: "#F5EFE6"
                                    }
                                }

                                ListView {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 104
                                    orientation: ListView.Horizontal
                                    spacing: 14
                                    clip: true
                                    model: backend.storyTray

                                    delegate: SurfaceCard {
                                        required property var modelData
                                        width: 96
                                        height: 100
                                        cornerRadius: 16
                                        surfaceOpacity: 0.56
                                        elevated: false
                                        contentMargin: 10

                                        ColumnLayout {
                                            anchors.centerIn: parent
                                            spacing: 6

                                            AvatarBadge {
                                                Layout.alignment: Qt.AlignHCenter
                                                size: 52
                                                showRing: true
                                                unseen: Boolean(modelData.hasUnseen)
                                                name: modelData.username || "?"
                                                imageUrl: modelData.profilePicUrl || ""
                                            }

                                            Label {
                                                Layout.preferredWidth: 78
                                                horizontalAlignment: Text.AlignHCenter
                                                text: modelData.username || ""
                                                font.family: "Adwaita Sans"
                                                font.pixelSize: 10
                                                font.weight: modelData.hasUnseen ? Font.DemiBold : Font.Normal
                                                color: "#F5EFE6"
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
                            }

                            // | Feed section header + responsive cards
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 14

                                RowLayout {
                                    spacing: 10
                                    Rectangle {
                                        width: 3; height: 18; radius: 1.5
                                        color: "#D97757"
                                    }
                                    Label {
                                        text: qsTr("Feed")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 18
                                        font.weight: Font.Bold
                                        color: "#F5EFE6"
                                    }
                                }

                                // Hidden marker keeping objectName "feedList" for tests
                                Item {
                                    id: feedList
                                    objectName: "feedList"
                                    Layout.fillWidth: true
                                    implicitHeight: feedGrid.implicitHeight

                                    GridLayout {
                                        id: feedGrid
                                        width: parent.width
                                        columns: win.width >= 1120 ? 2 : 1
                                        columnSpacing: 18
                                        rowSpacing: 18

                                        Repeater {
                                            model: win.filteredFeedPosts
                                            PostCard {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                Layout.alignment: Qt.AlignTop
                                                post: modelData
                                                onOpenComments: function(mediaId) { win.openCommentsSheet(mediaId) }
                                                onOpenProfile: function(username) { win.openProfileView(username) }
                                                onOpenDetail: function(postData) { win.openDetailSheet(postData) }
                                            }
                                        }
                                    }

                                    Column {
                                        anchors.centerIn: parent
                                        spacing: 10
                                        visible: win.filteredFeedPosts.length === 0

                                        Label {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: backend.feedLoading
                                                ? qsTr("Loading feed...")
                                                : (win.feedFilter === 0 ? qsTr("No posts to display yet.") : qsTr("No matching posts."))
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 14
                                            color: "#A59A90"
                                        }

                                        GlassButton {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            visible: win.feedFilter !== 0
                                            compact: true
                                            text: qsTr("Clear filters")
                                            onClicked: win.feedFilter = 0
                                        }
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: backend.feedHasMore ? 56 : 8

                                    GlassButton {
                                        visible: backend.feedHasMore
                                        anchors.centerIn: parent
                                        text: backend.feedLoading ? qsTr("Loading...") : qsTr("Load more posts")
                                        onClicked: backend.loadFeed(true)
                                    }
                                }
                            }
                        }
                    }
                }

                // -------------------------------------------------------------
                // TAB 1: STORIES GRID
                // -------------------------------------------------------------
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.topMargin: 86
                        anchors.leftMargin: 36
                        anchors.rightMargin: 36
                        anchors.bottomMargin: 24
                        spacing: 18

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            Rectangle { width: 3; height: 18; radius: 1.5; color: "#D97757" }
                            Label {
                                text: qsTr("Stories")
                                font.family: "Adwaita Sans"
                                font.pixelSize: 20
                                font.weight: Font.Bold
                                color: "#F5EFE6"
                            }
                            Item { Layout.fillWidth: true }
                            GlassButton {
                                compact: true
                                iconText: "↻"
                                text: qsTr("Refresh")
                                onClicked: backend.loadStoryTray()
                            }
                        }

                        GridView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            cellWidth: Math.max(180, Math.floor(width / Math.max(2, Math.floor(width / 200))))
                            cellHeight: 230
                            model: backend.storyTray

                            delegate: Item {
                                required property var modelData
                                width: GridView.view.cellWidth
                                height: GridView.view.cellHeight

                                SurfaceCard {
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    cornerRadius: 20
                                    surfaceOpacity: 0.68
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
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: "#F5EFE6"
                                        }

                                        Label {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: modelData.hasUnseen ? qsTr("New story") : qsTr("Viewed")
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 11
                                            color: modelData.hasUnseen ? "#D97757" : "#A59A90"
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
                                font.family: "Adwaita Sans"
                                color: "#A59A90"
                            }
                        }
                    }
                }

                // -------------------------------------------------------------
                // TAB 2: DIRECT MESSAGES
                // -------------------------------------------------------------
                Item {
                    RowLayout {
                        anchors.fill: parent
                        anchors.topMargin: 86
                        anchors.leftMargin: 36
                        anchors.rightMargin: 36
                        anchors.bottomMargin: 24
                        spacing: 16

                        SurfaceCard {
                            Layout.preferredWidth: 320
                            Layout.fillHeight: true
                            cornerRadius: 20
                            surfaceOpacity: 0.72
                            contentMargin: 16

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 12

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    Rectangle { width: 3; height: 16; radius: 1.5; color: "#D97757" }
                                    Label {
                                        text: qsTr("Messages")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 17
                                        font.weight: Font.Bold
                                        color: "#F5EFE6"
                                    }
                                    Item { Layout.fillWidth: true }
                                    Label {
                                        text: backend.realtimeStatus === "connected" ? "● " + qsTr("Live") : "○ " + qsTr("Sync")
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 11
                                        color: backend.realtimeStatus === "connected" ? "#52B788" : "#E5B567"
                                    }
                                }

                                TextField {
                                    id: userSearchField
                                    Layout.fillWidth: true
                                    placeholderText: qsTr("Search people...")
                                    font.family: "Adwaita Sans"
                                    Material.roundedScale: Material.SmallScale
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
                                        height: 64
                                        radius: 14
                                        color: isActive
                                            ? Qt.rgba(0.85, 0.47, 0.34, 0.22)
                                            : (threadMouse.containsMouse ? Qt.rgba(0.96, 0.94, 0.90, 0.08) : "transparent")
                                        border.width: isActive ? 1 : 0
                                        border.color: Qt.rgba(0.85, 0.47, 0.34, 0.46)

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            spacing: 10

                                            AvatarBadge {
                                                size: 40
                                                name: isSearch ? (modelData.username || "?") : (modelData.title || "?")
                                                imageUrl: isSearch ? (modelData.profilePicUrl || "") : (modelData.avatarUrl || "")
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 2
                                                Label {
                                                    Layout.fillWidth: true
                                                    text: isSearch ? ("@" + modelData.username) : (modelData.title || "")
                                                    font.family: "Adwaita Sans"
                                                    font.pixelSize: 13
                                                    font.weight: (!isSearch && modelData.unread) ? Font.Bold : Font.DemiBold
                                                    color: "#F5EFE6"
                                                    elide: Text.ElideRight
                                                }
                                                Label {
                                                    Layout.fillWidth: true
                                                    text: isSearch ? (modelData.fullName || "") : (modelData.preview || "")
                                                    font.family: "Adwaita Sans"
                                                    font.pixelSize: 11
                                                    color: "#A59A90"
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            Rectangle {
                                                visible: !isSearch && Boolean(modelData.unread)
                                                Layout.preferredWidth: 8
                                                Layout.preferredHeight: 8
                                                radius: 4
                                                color: "#D97757"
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
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 12
                                        color: "#A59A90"
                                    }
                                }
                            }
                        }

                        SurfaceCard {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            cornerRadius: 20
                            surfaceOpacity: 0.72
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
                                                font.family: "Adwaita Sans"
                                                font.pixelSize: 15
                                                font.weight: Font.DemiBold
                                                color: "#F5EFE6"
                                                elide: Text.ElideRight
                                            }
                                            Label {
                                                visible: backend.activeThreadId !== ""
                                                text: backend.realtimeStatus === "connected" ? qsTr("Active via MQTT") : qsTr("Synced via API")
                                                font.family: "Adwaita Sans"
                                                font.pixelSize: 10
                                                color: "#A59A90"
                                            }
                                        }
                                    }

                                    Rectangle {
                                        anchors.bottom: parent.bottom
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        height: 1
                                        color: Qt.rgba(0.96, 0.94, 0.90, 0.10)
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
                                                color: Qt.rgba(0.96, 0.94, 0.90, 0.08)
                                                Label {
                                                    id: replyLabel
                                                    anchors.fill: parent
                                                    anchors.margins: 5
                                                    text: msgDelegate.modelData.repliedTo ? (msgDelegate.modelData.repliedTo.username + ": " + (msgDelegate.modelData.repliedTo.text || "")) : ""
                                                    font.family: "Adwaita Sans"
                                                    font.pixelSize: 10
                                                    color: "#B9AEA4"
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            Rectangle {
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: innerMsg.implicitHeight + 18
                                                radius: 16
                                                color: msgDelegate.outgoing
                                                    ? Qt.rgba(0.85, 0.47, 0.34, 0.28)
                                                    : Qt.rgba(0.96, 0.94, 0.90, 0.08)
                                                border.width: 1
                                                border.color: msgDelegate.outgoing
                                                    ? Qt.rgba(0.85, 0.47, 0.34, 0.50)
                                                    : Qt.rgba(0.96, 0.94, 0.90, 0.14)

                                                ColumnLayout {
                                                    id: innerMsg
                                                    anchors.fill: parent
                                                    anchors.margins: 10
                                                    spacing: 6

                                                    Image {
                                                        id: dmMediaImg
                                                        visible: (msgDelegate.modelData.itemType === "media") && status === Image.Ready
                                                        Layout.preferredWidth: 220
                                                        Layout.preferredHeight: 160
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
                                                        font.pixelSize: 13
                                                        color: "#F5EFE6"
                                                        wrapMode: Text.Wrap
                                                    }
                                                }
                                            }

                                            RowLayout {
                                                spacing: 8
                                                Layout.alignment: msgDelegate.outgoing ? Qt.AlignRight : Qt.AlignLeft

                                                Repeater {
                                                    model: msgDelegate.modelData.reactions || []
                                                    Rectangle {
                                                        required property var modelData
                                                        height: 20
                                                        width: reactTxt.implicitWidth + 10
                                                        radius: 10
                                                        color: Qt.rgba(0.96, 0.94, 0.90, 0.12)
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
                                                    color: "#A59A90"
                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: backend.reactToMessage(String(msgDelegate.modelData.id), "❤️")
                                                    }
                                                }

                                                Label {
                                                    text: qsTr("Reply")
                                                    font.family: "Adwaita Sans"
                                                    font.pixelSize: 10
                                                    color: "#A59A90"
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
                                                    font.pixelSize: 10
                                                    color: "#A59A90"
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
                                                    font.pixelSize: 10
                                                    color: "#E06C65"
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
                                        color: "#A59A90"
                                    }
                                }

                                Rectangle {
                                    visible: win.replyToId !== "" || win.editingMessageId !== ""
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 16
                                    Layout.rightMargin: 16
                                    Layout.preferredHeight: 32
                                    radius: 10
                                    color: Qt.rgba(0.85, 0.47, 0.34, 0.16)

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 10
                                        Label {
                                            Layout.fillWidth: true
                                            text: win.editingMessageId !== ""
                                                ? qsTr("Editing message")
                                                : qsTr("Replying to: %1").arg(win.replyToPreview)
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 11
                                            color: "#F5EFE6"
                                            elide: Text.ElideRight
                                        }
                                        Label {
                                            text: "✕"
                                            font.pixelSize: 11
                                            color: "#F5EFE6"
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
                                        font.family: "Adwaita Sans"
                                        Material.roundedScale: Material.SmallScale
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

                // -------------------------------------------------------------
                // TAB 3: PROFILE
                // -------------------------------------------------------------
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.topMargin: 86
                        anchors.leftMargin: 36
                        anchors.rightMargin: 36
                        anchors.bottomMargin: 24
                        spacing: 18

                        SurfaceCard {
                            Layout.fillWidth: true
                            Layout.preferredHeight: profileHeaderRow.implicitHeight + 48
                            cornerRadius: 22
                            surfaceOpacity: 0.72
                            contentMargin: 24

                            RowLayout {
                                id: profileHeaderRow
                                anchors.fill: parent
                                spacing: 26

                                AvatarBadge {
                                    size: 106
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
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 24
                                            font.weight: Font.Bold
                                            color: "#F5EFE6"
                                        }

                                        Label {
                                            visible: Boolean(backend.profile.isVerified)
                                            text: "✓"
                                            font.pixelSize: 16
                                            font.weight: Font.Bold
                                            color: "#D97757"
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
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: "#F5EFE6"
                                        }
                                        Label {
                                            text: qsTr("%1 followers").arg(win.formatNumber(backend.profile.followerCount))
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: "#F5EFE6"
                                        }
                                        Label {
                                            text: qsTr("%1 following").arg(win.formatNumber(backend.profile.followingCount))
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: "#F5EFE6"
                                        }
                                    }

                                    Label {
                                        visible: (backend.profile.fullName || "") !== ""
                                        text: backend.profile.fullName || ""
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: "#F5EFE6"
                                    }

                                    Label {
                                        Layout.fillWidth: true
                                        visible: (backend.profile.biography || "") !== ""
                                        text: backend.profile.biography || ""
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 13
                                        color: "#B9AEA4"
                                        wrapMode: Text.Wrap
                                    }
                                }
                            }
                        }

                        RowLayout {
                            spacing: 10
                            Rectangle { width: 3; height: 18; radius: 1.5; color: "#D97757" }
                            Label {
                                text: qsTr("Posts")
                                font.family: "Adwaita Sans"
                                font.pixelSize: 18
                                font.weight: Font.Bold
                                color: "#F5EFE6"
                            }
                        }

                        GridView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            cellWidth: Math.floor(width / 3)
                            cellHeight: Math.floor(width / 3) * 0.78
                            model: backend.profile.posts || []

                            delegate: Item {
                                required property var modelData
                                width: GridView.view.cellWidth
                                height: GridView.view.cellHeight

                                SurfaceCard {
                                    anchors.fill: parent
                                    anchors.margins: 7
                                    cornerRadius: 16
                                    surfaceOpacity: 0.70
                                    contentMargin: 0

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 16
                                        clip: true
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: "#2A221E" }
                                            GradientStop { position: 1.0; color: "#191512" }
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
                                            color: Qt.rgba(0.85, 0.47, 0.34, 0.65)
                                        }

                                        Rectangle {
                                            anchors.fill: parent
                                            color: Qt.rgba(0.08, 0.07, 0.06, 0.55)
                                            opacity: tileMouse.containsMouse ? 1.0 : 0.0
                                            Behavior on opacity { NumberAnimation { duration: 140 } }

                                            Label {
                                                anchors.centerIn: parent
                                                text: "♥ " + win.formatNumber(modelData.likeCount) + "   ◉ " + win.formatNumber(modelData.commentCount)
                                                font.family: "Adwaita Sans"
                                                font.pixelSize: 13
                                                font.weight: Font.DemiBold
                                                color: "#F5EFE6"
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

                // -------------------------------------------------------------
                // TAB 4: SAVED POSTS
                // -------------------------------------------------------------
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.topMargin: 86
                        anchors.leftMargin: 36
                        anchors.rightMargin: 36
                        anchors.bottomMargin: 24
                        spacing: 18

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            Rectangle { width: 3; height: 18; radius: 1.5; color: "#D97757" }
                            Label {
                                text: qsTr("Saved posts")
                                font.family: "Adwaita Sans"
                                font.pixelSize: 20
                                font.weight: Font.Bold
                                color: "#F5EFE6"
                            }
                            Item { Layout.fillWidth: true }
                            GlassButton {
                                compact: true
                                iconText: "↻"
                                text: qsTr("Refresh")
                                onClicked: backend.loadSaved()
                            }
                        }

                        GridView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            cellWidth: Math.floor(width / 3)
                            cellHeight: Math.floor(width / 3) * 0.78
                            model: backend.savedPosts

                            delegate: Item {
                                required property var modelData
                                width: GridView.view.cellWidth
                                height: GridView.view.cellHeight

                                SurfaceCard {
                                    anchors.fill: parent
                                    anchors.margins: 7
                                    cornerRadius: 16
                                    surfaceOpacity: 0.70
                                    contentMargin: 0

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 16
                                        clip: true
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: "#2A221E" }
                                            GradientStop { position: 1.0; color: "#191512" }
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
                                            font.pixelSize: 26
                                            color: Qt.rgba(0.85, 0.47, 0.34, 0.68)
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
                                font.family: "Adwaita Sans"
                                color: "#A59A90"
                            }
                        }
                    }
                }
            }

            // =================================================================
            // FLOATING TOP HEADER BAR (MATCHING REFERENCE LAYOUT)
            // =================================================================
            Item {
                id: topBar
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 76
                z: 40

                // Subtle top scrim for floating nav readability
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(0.07, 0.06, 0.05, 0.72) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }

                // Left: pixel mascot + bold lowercase wordmark
                Item {
                    anchors.left: parent.left
                    anchors.leftMargin: 32
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: brandRow.implicitWidth
                    implicitHeight: brandRow.implicitHeight

                    RowLayout {
                        id: brandRow
                        spacing: 10

                        Image {
                            source: "qrc:/instagram-desktop.svg"
                            sourceSize: Qt.size(30, 30)
                            Layout.preferredWidth: 30
                            Layout.preferredHeight: 30
                        }

                        Label {
                            text: "instagram"
                            font.family: "Adwaita Sans"
                            font.pixelSize: 21
                            font.weight: Font.Bold
                            font.letterSpacing: -0.6
                            color: "#F8F3EC"
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.tab = 0
                    }
                }

                // Center: floating frosted pill nav bar
                Rectangle {
                    anchors.centerIn: parent
                    height: 46
                    width: navRow.implicitWidth + 12
                    radius: 23
                    color: Qt.rgba(0.11, 0.10, 0.09, 0.56)
                    border.width: 1
                    border.color: Qt.rgba(0.96, 0.94, 0.90, 0.24)

                    RowLayout {
                        id: navRow
                        anchors.centerIn: parent
                        spacing: 4

                        Repeater {
                            model: [
                                { name: "navFeed", label: qsTr("Feed"), idx: 0, badge: 0 },
                                { name: "navStories", label: qsTr("Stories"), idx: 1, badge: 0 },
                                { name: "navMessages", label: qsTr("Messages"), idx: 2, badge: backend.unreadCount },
                                { name: "navProfile", label: qsTr("Profile"), idx: 3, badge: 0 },
                                { name: "navSaved", label: qsTr("Saved"), idx: 4, badge: 0 }
                            ]

                            Rectangle {
                                required property var modelData
                                objectName: modelData.name
                                readonly property bool selected: win.tab === modelData.idx
                                height: 34
                                width: navItemRow.implicitWidth + 28
                                radius: 17
                                color: selected
                                    ? "#D97757"
                                    : (navMouse.containsMouse ? Qt.rgba(0.96, 0.94, 0.90, 0.10) : "transparent")

                                Behavior on color { ColorAnimation { duration: 150 } }

                                Row {
                                    id: navItemRow
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Label {
                                        text: modelData.label
                                        font.family: "Adwaita Sans"
                                        font.pixelSize: 13
                                        font.weight: selected ? Font.DemiBold : Font.Medium
                                        color: selected ? "#171311" : "#E6DDD3"
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    Rectangle {
                                        visible: modelData.badge > 0
                                        width: 16
                                        height: 16
                                        radius: 8
                                        color: selected ? "#171311" : "#D97757"
                                        anchors.verticalCenter: parent.verticalCenter
                                        Label {
                                            anchors.centerIn: parent
                                            text: modelData.badge > 9 ? "9+" : String(modelData.badge)
                                            font.family: "Adwaita Sans"
                                            font.pixelSize: 9
                                            font.weight: Font.Bold
                                            color: selected ? "#F5EFE6" : "#171311"
                                        }
                                    }
                                }

                                MouseArea {
                                    id: navMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        win.tab = modelData.idx
                                        if (modelData.idx === 3) backend.loadProfile("")
                                        if (modelData.idx === 4) backend.loadSaved()
                                    }
                                }
                            }
                        }
                    }
                }

                // Right: Live status pill + Settings pill
                RowLayout {
                    anchors.right: parent.right
                    anchors.rightMargin: 32
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Rectangle {
                        height: 36
                        width: statusPillRow.implicitWidth + 24
                        radius: 18
                        color: backend.mockMode
                            ? Qt.rgba(0.85, 0.47, 0.34, 0.24)
                            : Qt.rgba(0.32, 0.72, 0.53, 0.20)
                        border.width: 1
                        border.color: backend.mockMode
                            ? Qt.rgba(0.85, 0.47, 0.34, 0.52)
                            : Qt.rgba(0.32, 0.72, 0.53, 0.48)

                        Row {
                            id: statusPillRow
                            anchors.centerIn: parent
                            spacing: 6
                            Rectangle {
                                width: 7; height: 7; radius: 3.5
                                color: backend.mockMode ? "#D97757" : "#52B788"
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Label {
                                text: backend.mockMode ? qsTr("Demo") : qsTr("Live")
                                font.family: "Adwaita Sans"
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: backend.mockMode ? "#F6C5B2" : "#B8EBD2"
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }

                    GlassButton {
                        compact: true
                        iconText: "⚙"
                        text: qsTr("Settings")
                        onClicked: win.showSettings = !win.showSettings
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

        // Settings / Account popover overlay
        Rectangle {
            visible: win.showSettings
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.40)
            z: 65

            MouseArea {
                anchors.fill: parent
                onClicked: win.showSettings = false
            }

            SurfaceCard {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 72
                anchors.rightMargin: 32
                width: 280
                height: settingsCol.implicitHeight + 36
                cornerRadius: 20
                surfaceOpacity: 0.92
                contentMargin: 18

                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    id: settingsCol
                    anchors.fill: parent
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        AvatarBadge {
                            size: 38
                            name: backend.currentUsername || "?"
                            imageUrl: backend.profile.profilePicUrl || ""
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Label {
                                Layout.fillWidth: true
                                text: "@" + (backend.currentUsername || "user")
                                font.family: "Adwaita Sans"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                color: "#F5EFE6"
                                elide: Text.ElideRight
                            }
                            Label {
                                text: backend.realtimeStatus === "connected" ? qsTr("Realtime") : qsTr("Polling")
                                font.family: "Adwaita Sans"
                                font.pixelSize: 11
                                color: backend.realtimeStatus === "connected" ? "#52B788" : "#E5B567"
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Qt.rgba(0.96, 0.94, 0.90, 0.12)
                    }

                    GlassButton {
                        Layout.fillWidth: true
                        compact: true
                        iconText: "↻"
                        text: qsTr("Refresh")
                        onClicked: {
                            backend.refreshAll()
                            win.showSettings = false
                        }
                    }

                    GlassButton {
                        Layout.fillWidth: true
                        compact: true
                        iconText: "?"
                        text: qsTr("Keyboard shortcuts")
                        onClicked: {
                            win.showSettings = false
                            win.showHelp = true
                        }
                    }

                    GlassButton {
                        Layout.fillWidth: true
                        compact: true
                        danger: true
                        text: qsTr("Sign out")
                        onClicked: {
                            win.showSettings = false
                            backend.logout()
                        }
                    }
                }
            }
        }

        // Floating status toast
        SurfaceCard {
            visible: backend.statusMessage !== ""
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottomMargin: 24
            width: Math.min(parent.width - 80, toastRow.implicitWidth + 32)
            height: 42
            cornerRadius: 21
            surfaceOpacity: 0.90
            z: 60

            RowLayout {
                id: toastRow
                anchors.centerIn: parent
                spacing: 12
                Label {
                    text: backend.statusMessage
                    font.family: "Adwaita Sans"
                    font.pixelSize: 12
                    color: "#F5EFE6"
                }
                Label {
                    text: "✕"
                    font.pixelSize: 11
                    color: "#F5EFE6"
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

            SurfaceCard {
                anchors.centerIn: parent
                width: 380
                height: helpCol.implicitHeight + 52
                cornerRadius: 22
                surfaceOpacity: 0.92
                contentMargin: 26

                ColumnLayout {
                    id: helpCol
                    anchors.fill: parent
                    spacing: 10

                    RowLayout {
                        spacing: 8
                        Rectangle { width: 3; height: 18; radius: 1.5; color: "#D97757" }
                        Label {
                            text: qsTr("Keyboard shortcuts")
                            font.family: "Adwaita Sans"
                            font.pixelSize: 18
                            font.weight: Font.Bold
                            color: "#F5EFE6"
                        }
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
                                font.family: "Adwaita Sans"
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: "#D97757"
                            }
                            Label {
                                Layout.fillWidth: true
                                text: modelData[1]
                                font.family: "Adwaita Sans"
                                font.pixelSize: 12
                                color: "#F5EFE6"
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
        background: SurfaceCard { cornerRadius: 22; surfaceOpacity: 0.94 }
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
                            font.family: "Adwaita Sans"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: "#F5EFE6"
                        }
                        Label {
                            Layout.fillWidth: true
                            text: modelData.text || ""
                            font.family: "Adwaita Sans"
                            font.pixelSize: 12
                            color: "#DCD3C9"
                            wrapMode: Text.Wrap
                        }
                    }
                }

                Label {
                    anchors.centerIn: parent
                    visible: backend.comments.length === 0
                    text: backend.commentsLoading ? qsTr("Loading comments...") : qsTr("No comments yet.")
                    font.family: "Adwaita Sans"
                    color: "#A59A90"
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                TextField {
                    id: commentInput
                    Layout.fillWidth: true
                    placeholderText: qsTr("Add a comment...")
                    font.family: "Adwaita Sans"
                    Material.roundedScale: Material.SmallScale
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
        Material.roundedScale: Material.SmallScale
        Material.elevation: 0
        background: SurfaceCard { cornerRadius: 22; surfaceOpacity: 0.94 }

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
