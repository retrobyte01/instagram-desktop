import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Immersive Liquid Glass overlay for viewing active stories.
Rectangle {
    id: root
    property bool showing: false
    property int storyIndex: 0
    signal closed()

    visible: showing
    color: Qt.rgba(0.03, 0.03, 0.06, 0.88)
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

    LiquidGlass {
        anchors.centerIn: parent
        width: Math.min(parent.width - 64, 420)
        height: Math.min(parent.height - 64, 720)
        cornerRadius: 28
        glassOpacity: 0.72
        contentMargin: 0

        MouseArea { anchors.fill: parent }

        Rectangle {
            anchors.fill: parent
            radius: 28
            clip: true
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: "#1A1B2E" }
                GradientStop { position: 0.5; color: "#321C3A" }
                GradientStop { position: 1.0; color: "#111827" }
            }

            Image {
                id: storyImg
                anchors.fill: parent
                source: root.currentStory ? (root.currentStory.imageUrl || "") : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                visible: status === Image.Ready
            }

            // Placeholder art when story image is still loading or offline.
            Column {
                anchors.centerIn: parent
                spacing: 10
                visible: storyImg.status !== Image.Ready

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: backend.storiesLoading ? "◌" : "✦"
                    font.pixelSize: 42
                    color: Qt.rgba(1, 1, 1, 0.72)
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: backend.storiesLoading
                        ? qsTr("Loading story...")
                        : (root.currentStory ? "@" + root.currentStory.username : qsTr("No active stories"))
                    font.pixelSize: 15
                    color: Qt.rgba(1, 1, 1, 0.85)
                }
            }

            // Top segmented progress bars + creator bar
            ColumnLayout {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 16
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Repeater {
                        model: Math.max(1, backend.activeStories.length)
                        Rectangle {
                            required property int index
                            Layout.fillWidth: true
                            Layout.preferredHeight: 3
                            radius: 1.5
                            color: index <= root.storyIndex
                                ? "white"
                                : Qt.rgba(1, 1, 1, 0.28)
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    AvatarBadge {
                        size: 34
                        name: root.currentStory ? (root.currentStory.username || "?") : "?"
                        imageUrl: root.currentStory ? (root.currentStory.profilePicUrl || "") : ""
                    }

                    Label {
                        Layout.fillWidth: true
                        text: root.currentStory ? "@" + root.currentStory.username : ""
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: "white"
                        elide: Text.ElideRight
                    }

                    GlassButton {
                        compact: true
                        iconText: "✕"
                        cornerRadius: 15
                        onClicked: root.closed()
                    }
                }
            }

            // Previous / Next story controls
            GlassButton {
                visible: root.storyIndex > 0
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                compact: true
                iconText: "‹"
                cornerRadius: 17
                onClicked: --root.storyIndex
            }
            GlassButton {
                visible: root.storyIndex < backend.activeStories.length - 1
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                compact: true
                iconText: "›"
                cornerRadius: 17
                onClicked: ++root.storyIndex
            }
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
