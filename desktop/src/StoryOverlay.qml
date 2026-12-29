import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Full-screen dark Instagram story viewer overlay.
Rectangle {
    id: root
    property bool showing: false
    property int storyIndex: 0
    signal closed()

    visible: showing
    color: "#1A1A1A"
    z: 50

    onShowingChanged: {
        if (showing)
            storyIndex = 0
    }

    readonly property var currentStory: (backend.activeStories && storyIndex < backend.activeStories.length)
        ? backend.activeStories[storyIndex]
        : null

    MouseArea {
        anchors.fill: parent
        onClicked: root.closed()
    }

    // Top-left Instagram wordmark
    Label {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.margins: 20
        text: "Instagram"
        font.family: "Adwaita Sans"
        font.pixelSize: 20
        font.weight: Font.Bold
        color: "#F5F5F5"
    }

    // Top-right close button
    Rectangle {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 20
        width: 36
        height: 36
        radius: 18
        color: closeMouse.containsMouse ? "#363636" : "transparent"

        IgIcon {
            anchors.centerIn: parent
            name: "close"
            size: 22
            tint: "#F5F5F5"
        }

        MouseArea {
            id: closeMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.closed()
        }
    }

    // Story frame
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - 140, Math.round(height * 0.5625))
        height: Math.min(parent.height - 48, 760)
        radius: 8
        color: "#000000"
        border.width: 1
        border.color: "#262626"
        clip: true

        MouseArea { anchors.fill: parent }

        Image {
            id: storyImg
            anchors.fill: parent
            source: root.currentStory ? (root.currentStory.imageUrl || "") : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            visible: status === Image.Ready
        }

        Column {
            anchors.centerIn: parent
            spacing: 12
            visible: storyImg.status !== Image.Ready

            IgIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: "camera"
                size: 42
                tint: "#737373"
            }

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: backend.storiesLoading
                    ? qsTr("Loading story...")
                    : (root.currentStory ? root.currentStory.username : qsTr("No active stories"))
                font.family: "Adwaita Sans"
                font.pixelSize: 15
                font.weight: Font.DemiBold
                color: "#F5F5F5"
            }
        }

        // Top gradient scrim
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 110
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.72) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        ColumnLayout {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 12
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                Repeater {
                    model: Math.max(1, backend.activeStories.length)
                    Rectangle {
                        required property int index
                        Layout.fillWidth: true
                        Layout.preferredHeight: 2
                        radius: 1
                        color: index <= root.storyIndex
                            ? "#FFFFFF"
                            : Qt.rgba(1, 1, 1, 0.35)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                AvatarBadge {
                    size: 32
                    name: root.currentStory ? (root.currentStory.username || "?") : "?"
                    imageUrl: root.currentStory ? (root.currentStory.profilePicUrl || "") : ""
                }

                Label {
                    Layout.fillWidth: true
                    text: root.currentStory ? root.currentStory.username : ""
                    font.family: "Adwaita Sans"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: "#FFFFFF"
                    elide: Text.ElideRight
                }
            }
        }
    }

    // Left / right chevron controls outside the frame
    Rectangle {
        visible: root.storyIndex > 0
        anchors.verticalCenter: parent.verticalCenter
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: -Math.min(parent.width / 2 - 40, 250)
        width: 32
        height: 32
        radius: 16
        color: Qt.rgba(1, 1, 1, 0.85)
        IgIcon {
            anchors.centerIn: parent
            name: "chevron_left"
            size: 18
            tint: "#000000"
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.prev()
        }
    }

    Rectangle {
        visible: root.storyIndex < backend.activeStories.length - 1
        anchors.verticalCenter: parent.verticalCenter
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: Math.min(parent.width / 2 - 40, 250)
        width: 32
        height: 32
        radius: 16
        color: Qt.rgba(1, 1, 1, 0.85)
        IgIcon {
            anchors.centerIn: parent
            name: "chevron_right"
            size: 18
            tint: "#000000"
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.next()
        }
    }

    function next() {
        if (storyIndex < backend.activeStories.length - 1)
            ++storyIndex
        else
            closed()
    }

    function prev() {
        if (storyIndex > 0)
            --storyIndex
    }
}
