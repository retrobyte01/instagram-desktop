import QtQuick

// Crisp 24x24 vector icon helper matching Instagram web iconography.
Image {
    id: root
    property string name: "home"
    property color tint: "#F5F5F5"
    property real size: 22

    width: size
    height: size
    implicitWidth: size
    implicitHeight: size
    sourceSize: Qt.size(Math.round(size * 2), Math.round(size * 2))
    fillMode: Image.PreserveAspectFit
    smooth: true
    mipmap: true

    readonly property string hex: String(tint)

    function buildSvg(iconName, c) {
        const stroke = 'fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"'
        const filled = 'fill="' + c + '"'
        let body = ""

        switch (iconName) {
        case "home":
            body = '<path ' + stroke + ' d="M9.005 16.545a2.997 2.997 0 0 1 2.997-2.997h0A2.997 2.997 0 0 1 15 16.545V22h7V11.543L12 2 2 11.543V22h7.005Z"/>'
            break
        case "home_filled":
            body = '<path ' + filled + ' d="M22 23h-6.001a1 1 0 0 1-1-1v-5.455a2.997 2.997 0 1 0-5.993 0V22a1 1 0 0 1-1 1H2a1 1 0 0 1-1-1V11.543a1.002 1.002 0 0 1 .31-.724l10-9.543a1.001 1.001 0 0 1 1.38 0l10 9.543a1.002 1.002 0 0 1 .31.724V22a1 1 0 0 1-1 1Z"/>'
            break
        case "search":
            body = '<circle ' + stroke + ' cx="10.5" cy="10.5" r="7.5"/><line ' + stroke + ' x1="16.5" y1="16.5" x2="22" y2="22"/>'
            break
        case "reels":
            body = '<rect ' + stroke + ' x="2" y="2" width="20" height="20" rx="5"/><line ' + stroke + ' x1="2" y1="7" x2="22" y2="7"/><line ' + stroke + ' x1="7" y1="2" x2="10" y2="7"/><line ' + stroke + ' x1="14" y1="2" x2="17" y2="7"/><polygon ' + filled + ' points="10,11 16,14.5 10,18"/>'
            break
        case "reels_filled":
            body = '<path ' + filled + ' d="M12.823 1 2.977 1a1.977 1.977 0 0 0-1.977 1.977V21.023A1.977 1.977 0 0 0 2.977 23h18.046A1.977 1.977 0 0 0 23 21.023V8.273H1V6.5h22V2.977A1.977 1.977 0 0 0 21.023 1Zm-2.974 10.618 5.217 3.012a.8.8 0 0 1 0 1.386l-5.217 3.012a.8.8 0 0 1-1.2-.693V12.31a.8.8 0 0 1 1.2-.692Z"/>'
            break
        case "messages":
            body = '<line ' + stroke + ' x1="22" y1="3" x2="9.218" y2="10.083"/><polygon ' + stroke + ' points="11.698 20.334 22 3.001 2 3.001 9.218 10.084 11.698 20.334"/>'
            break
        case "messages_filled":
            body = '<path ' + filled + ' d="M22.88 2.24a1 1 0 0 0-1.08-.18l-20 8.5a1 1 0 0 0 .1 1.88l7.32 2.29 2.29 7.32a1 1 0 0 0 .95.7h.05a1 1 0 0 0 .93-.63l8.5-18.8a1 1 0 0 0-.06-1.08Z"/>'
            break
        case "bookmark":
            body = '<polygon ' + stroke + ' points="20 21 12 13.44 4 21 4 3 20 3 20 21"/>'
            break
        case "bookmark_filled":
            body = '<path ' + filled + ' d="M20 22a.999.999 0 0 1-.687-.273L12 14.815l-7.313 6.912A1 1 0 0 1 3 21V3a1 1 0 0 1 1-1h16a1 1 0 0 1 1 1v18a1 1 0 0 1-1 1Z"/>'
            break
        case "heart":
            body = '<path ' + stroke + ' d="M16.792 3.904A4.989 4.989 0 0 1 21.5 9.122c0 3.072-2.652 4.959-5.197 7.222-2.512 2.243-3.865 3.469-4.303 3.752-.477-.309-2.143-1.823-4.303-3.752C5.141 14.072 2.5 12.167 2.5 9.122a4.989 4.989 0 0 1 4.708-5.218 4.21 4.21 0 0 1 3.675 1.941c.84 1.175.98 1.763 1.12 1.763s.278-.588 1.11-1.766a4.17 4.17 0 0 1 3.679-1.938Z"/>'
            break
        case "heart_filled":
            body = '<path ' + filled + ' d="M16.792 3.904A4.989 4.989 0 0 1 21.5 9.122c0 3.072-2.652 4.959-5.197 7.222-2.512 2.243-3.865 3.469-4.303 3.752-.477-.309-2.143-1.823-4.303-3.752C5.141 14.072 2.5 12.167 2.5 9.122a4.989 4.989 0 0 1 4.708-5.218 4.21 4.21 0 0 1 3.675 1.941c.84 1.175.98 1.763 1.12 1.763s.278-.588 1.11-1.766a4.17 4.17 0 0 1 3.679-1.938Z"/>'
            break
        case "comment":
            body = '<path ' + stroke + ' d="M20.656 17.008a9.993 9.993 0 1 0-3.59 3.615L22 22Z"/>'
            break
        case "more":
            body = '<line ' + stroke + ' x1="3" y1="6" x2="21" y2="6"/><line ' + stroke + ' x1="3" y1="12" x2="21" y2="12"/><line ' + stroke + ' x1="3" y1="18" x2="21" y2="18"/>'
            break
        case "dots":
            body = '<circle ' + filled + ' cx="12" cy="12" r="1.75"/><circle ' + filled + ' cx="5.5" cy="12" r="1.75"/><circle ' + filled + ' cx="18.5" cy="12" r="1.75"/>'
            break
        case "grid":
            body = '<rect ' + stroke + ' x="3" y="3" width="18" height="18"/><line ' + stroke + ' x1="9" y1="3" x2="9" y2="21"/><line ' + stroke + ' x1="15" y1="3" x2="15" y2="21"/><line ' + stroke + ' x1="3" y1="9" x2="21" y2="9"/><line ' + stroke + ' x1="3" y1="15" x2="21" y2="15"/>'
            break
        case "verified":
            body = '<circle ' + filled + ' cx="12" cy="12" r="10"/><polyline fill="none" stroke="#000000" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" points="7.5 12.2 10.6 15.3 16.5 9"/>'
            break
        case "user":
            body = '<circle ' + stroke + ' cx="12" cy="8" r="4.5"/><path ' + stroke + ' d="M4 20.5c0-4.1 3.6-6.5 8-6.5s8 2.4 8 6.5"/>'
            break
        case "close":
            body = '<line ' + stroke + ' x1="5" y1="5" x2="19" y2="19"/><line ' + stroke + ' x1="19" y1="5" x2="5" y2="19"/>'
            break
        case "refresh":
            body = '<path ' + stroke + ' d="M21 12a9 9 0 1 1-2.64-6.36"/><polyline ' + stroke + ' points="21 3 21 9 15 9"/>'
            break
        case "play":
            body = '<polygon ' + filled + ' points="6,4 20,12 6,20"/>'
            break
        case "volume_on":
            body = '<polygon ' + stroke + ' points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path ' + stroke + ' d="M15.54 8.46a5 5 0 0 1 0 7.07"/><path ' + stroke + ' d="M19.07 4.93a10 10 0 0 1 0 14.14"/>'
            break
        case "volume_off":
            body = '<polygon ' + stroke + ' points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><line ' + stroke + ' x1="22" y1="9" x2="16" y2="15"/><line ' + stroke + ' x1="16" y1="9" x2="22" y2="15"/>'
            break
        case "chevron_left":
            body = '<polyline ' + stroke + ' points="15 18 9 12 15 6"/>'
            break
        case "chevron_right":
            body = '<polyline ' + stroke + ' points="9 18 15 12 9 6"/>'
            break
        case "chevron_up":
            body = '<polyline ' + stroke + ' points="18 15 12 9 6 15"/>'
            break
        case "chevron_down":
            body = '<polyline ' + stroke + ' points="6 9 12 15 18 9"/>'
            break
        case "camera":
            body = '<rect ' + stroke + ' x="3" y="3" width="18" height="18" rx="5"/><circle ' + stroke + ' cx="12" cy="12" r="4.2"/><circle ' + filled + ' cx="17.5" cy="6.5" r="1.2"/>'
            break
        case "carousel":
            body = '<rect ' + filled + ' x="3" y="7" width="14" height="14" rx="2"/><path ' + stroke + ' d="M8 3h11a2 2 0 0 1 2 2v11"/>'
            break
        case "logout":
            body = '<path ' + stroke + ' d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><polyline ' + stroke + ' points="16 17 21 12 16 7"/><line ' + stroke + ' x1="21" y1="12" x2="9" y2="12"/>'
            break
        case "keyboard":
            body = '<rect ' + stroke + ' x="2" y="5" width="20" height="14" rx="2"/><line ' + stroke + ' x1="6" y1="10" x2="6.01" y2="10"/><line ' + stroke + ' x1="10" y1="10" x2="10.01" y2="10"/><line ' + stroke + ' x1="14" y1="10" x2="14.01" y2="10"/><line ' + stroke + ' x1="18" y1="10" x2="18.01" y2="10"/><line ' + stroke + ' x1="7" y1="15" x2="17" y2="15"/>'
            break
        default:
            body = '<circle ' + stroke + ' cx="12" cy="12" r="8"/>'
            break
        }
        const svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
            + body
            + "</svg>"
        return "data:image/svg+xml;utf8," + encodeURIComponent(svg)
    }

    source: buildSvg(root.name, root.hex)
}
