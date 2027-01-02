import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../components"
import "nowplaying"

Scope {
    id: root
    property bool open: false
    property real anchorX: -1

    NowPlayingService {
        id: svc
        active: root.open
        onHasMediaChanged: if (!hasMedia) root.open = false
    }

    function toggleMenu(ax) {
        if (!svc.hasMedia && !root.open) return
        if (ax !== undefined && ax >= 0) root.anchorX = ax
        root.open = !root.open
        if (root.open) svc.syncPos()
    }

    function closeMenu(): bool {
        if (!root.open) return false
        root.open = false
        return true
    }

    IpcHandler {
        target: "nowplaying"
        function toggle(): void { root.toggleMenu(-1) }
        function closeIfOpen(): bool { return root.closeMenu() }
    }

    PopupWindow {
        open: root.open
        anchorX: root.anchorX
        alignCenter: true
        panelWidth: 344
        spacing: Theme.spaceMd
        pad: Theme.padLg
        onCloseRequested: root.open = false

        NowPlayingHeader {
            appName: svc.appName
            appIcon: svc.appIcon
            isPlaying: svc.isPlaying
            onFocusRequested: {
                svc.focusPlayer()
                root.open = false
            }
        }

        NowPlayingArtwork { artUrl: svc.artUrl }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                horizontalAlignment: Text.AlignHCenter
                text: svc.title || "Not Playing"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontLg
                font.bold: true
                color: Theme.fg
                maximumLineCount: 2
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                elide: Text.ElideRight
            }

            Text {
                visible: svc.artist.length > 0
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                horizontalAlignment: Text.AlignHCenter
                text: svc.artist
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Font.Medium
                color: Theme.primary
                elide: Text.ElideRight
            }

            Text {
                visible: svc.album.length > 0 && svc.album !== svc.title
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                horizontalAlignment: Text.AlignHCenter
                text: svc.album
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                color: Theme.fgDim
                elide: Text.ElideRight
            }
        }

        NowPlayingSeekBar {
            posSec: svc.posSec
            lenSec: svc.lenSec
            canSeek: svc.canSeek
            onSeekCommitted: (sec) => svc.seekTo(sec)
        }

        NowPlayingControls {
            isPlaying: svc.isPlaying
            canGoPrevious: svc.canGoPrevious
            canTogglePlaying: svc.canTogglePlaying
            canGoNext: svc.canGoNext
            onCommandTriggered: (cmd) => svc.mediaCmd(cmd)
        }
    }
}
