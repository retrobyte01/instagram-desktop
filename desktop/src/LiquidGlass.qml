import QtQuick

// Reusable frosted Liquid Glass panel that stays fast on integrated GPUs.
// Uses layered translucent tint, diagonal specular sheen, and soft shadow
// halos so depth and refraction read cleanly on both dark and light themes.
Item {
    id: root
    property real cornerRadius: 20
    readonly property real radius: cornerRadius
    property real glassOpacity: theme.light ? 0.62 : 0.42
    property bool elevated: true
    property bool accented: false
    property color tintColor: accented
        ? theme.accent
        : (theme.light ? "#FFFFFF" : "#181A24")
    property color rimColor: theme.light
        ? Qt.rgba(1, 1, 1, 0.85)
        : Qt.rgba(1, 1, 1, 0.22)
    property color rimFadeColor: theme.light
        ? Qt.rgba(0, 0, 0, 0.08)
        : Qt.rgba(1, 1, 1, 0.05)
    property int contentMargin: 0
    default property alias contentData: inner.data

    // Soft outer ambient shadow layers for floating glass elevation.
    Rectangle {
        visible: root.elevated
        anchors.fill: parent
        anchors.margins: -1
        anchors.topMargin: 5
        anchors.bottomMargin: -7
        radius: root.cornerRadius + 2
        color: theme.light ? Qt.rgba(0.08, 0.1, 0.18, 0.06) : Qt.rgba(0, 0, 0, 0.26)
    }

    Rectangle {
        visible: root.elevated
        anchors.fill: parent
        anchors.topMargin: 2
        anchors.bottomMargin: -3
        radius: root.cornerRadius + 1
        color: theme.light ? Qt.rgba(0.08, 0.1, 0.18, 0.04) : Qt.rgba(0, 0, 0, 0.18)
    }

    // Translucent glass body with diagonal specular sheen.
    Rectangle {
        id: body
        anchors.fill: parent
        radius: root.cornerRadius
        color: Qt.rgba(root.tintColor.r, root.tintColor.g, root.tintColor.b,
                       root.accented ? (theme.light ? 0.22 : 0.26) : root.glassOpacity)
        border.width: 1
        border.color: root.accented
            ? Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.52)
            : (theme.light ? Qt.rgba(1, 1, 1, 0.72) : Qt.rgba(1, 1, 1, 0.14))
        clip: true

        // Top-left catch light simulating liquid glass refraction.
        Rectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop {
                    position: 0.0
                    color: theme.light
                        ? Qt.rgba(1, 1, 1, 0.44)
                        : Qt.rgba(1, 1, 1, 0.12)
                }
                GradientStop {
                    position: 0.35
                    color: Qt.rgba(1, 1, 1, 0.02)
                }
                GradientStop {
                    position: 1.0
                    color: theme.light
                        ? Qt.rgba(0.82, 0.86, 0.96, 0.08)
                        : Qt.rgba(0, 0, 0, 0.14)
                }
            }
        }

        // Crisp 1px top specular hairline.
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 1
            anchors.leftMargin: Math.min(root.cornerRadius, 18)
            anchors.rightMargin: Math.min(root.cornerRadius, 18)
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.28; color: root.rimColor }
                GradientStop { position: 0.72; color: root.rimFadeColor }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Item {
            id: inner
            anchors.fill: parent
            anchors.margins: root.contentMargin
        }
    }
}
