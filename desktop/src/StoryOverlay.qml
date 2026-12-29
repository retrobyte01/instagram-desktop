import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Immersive warm-tinted overlay for viewing active stories.
Rectangle {
    id: root
    property bool showing: false
    property int storyIndex: 0
    signal closed()

    visible: showing
    color: Qt.rgba(0.05, 0.04, 0.03, 0.88)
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

    SurfaceCard {
        anchors.centerIn: parent
        width: Math.min(parent.width - 64, 420)
        height: Math.min(parent.height - 64, 720)
        cornerRadius: 24
        surfaceOpacity: 0.90
        contentMargin: 0

        MouseArea { anchors.fill: parent }

        Rectangle {
            anchors.fill: parent
            radius: 24
            clip: true
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: "#2A211D" }
                GradientStop { position: 0.5; color: "#3A2820" }
                GradientStop { position: 1.0; color: "#151210" }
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

            Column {
                anchors.centerIn: parent
                spacing: 10
                visible: storyImg.status !== Image.Ready

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: backend.storiesLoading ? "◌" : "✦"
                    font.pixelSize: 40
                    color: "#D97757"
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: backend.storiesLoading
                        ? qsTr("Loading story...")
                        : (root.currentStory ? "@" + root.currentStory.username : qsTr("No active stories"))
                    font.family: "Adwaita Sans"
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    color: "#F5EFE6"
                }
            }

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
                                ? theme.accent
                                : Qt.rgba(0.96, 0.94, 0.90, 0.25)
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
                        font.family: "Adwaita Sans"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: "#F5EFE6"
                        elide: Text.ElideRight
                    }

                    GlassButton {
                        compact: true
                        iconText: "✕"
                        cornerRadius: 17
                        onClicked: root.closed()
                    }
                }
            }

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
