//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import "bar"
import "dock"
import "menus"
import "overlays"
import "widgets"

ShellRoot {
    IpcHandler {
        target: "shell"
        function closeAny(): bool {
            const overlays = [launcher, wallpaperPicker, clipboardMenu, keybindsMenu, windowSwitcher]
            for (let i = 0; i < overlays.length; i++) {
                if (overlays[i] && overlays[i].open) {
                    overlays[i].open = false
                    return true
                }
            }
            const menus = [cc, notif, lsMenu, npMenu]
            for (let i = 0; i < menus.length; i++) {
                if (menus[i] && menus[i].closeMenu()) return true
            }
            return false
        }
    }

    Bar {
        id: barRef
        dndOn: notif.dnd
        notifCount: notif.history.length
        wakeLockOn: cc.caffeineOn
        controlCenter: cc
        localSendMenu: lsMenu
        nowPlayingMenu: npMenu
    }
    LocalSendMenu { id: lsMenu }
    NowPlayingMenu { id: npMenu }
    ControlCenter {
        id: cc
        dndOn: notif.dnd
        notifHistory: notif.history
        notifRef: notif
        onChanged: barRef.scheduleFastRefresh()
    }
    WallpaperPicker { id: wallpaperPicker }
    Notifications { id: notif }
    Launcher { id: launcher }
    Osd {}
    ClipboardMenu { id: clipboardMenu }
    KeybindsMenu { id: keybindsMenu }
    DesktopClock {}
    DesktopMusic {}
    DesktopSysMon {}
    Dock {}
    WindowSwitcher { id: windowSwitcher }
    PolkitOverlay {}
}
