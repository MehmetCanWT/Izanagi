//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import "bar"
import "menus"
import "overlays"
import "widgets"

ShellRoot {
    IpcHandler {
        target: "shell"
        function closeAny(): bool {
            const overlays = [launcher, wallpaperPicker, clipboardMenu, keybindsMenu, windowSwitcher, castMenu]
            for (let i = 0; i < overlays.length; i++) {
                if (overlays[i] && overlays[i].open) {
                    overlays[i].open = false
                    return true
                }
            }
            const menus = [powerMenu, wifiMenu, btMenu, audioMenu, brightMenu, calMenu, batMenu, notif]
            for (let i = 0; i < menus.length; i++) {
                if (menus[i] && menus[i].closeMenu()) return true
            }
            return false
        }
    }

    Bar {
        id: bar
        dndOn: notif.dnd
        notifCount: notif.history.length
        wakeLockOn: batMenu.wakeLock
        menus: ({
            calendar: calMenu,
            audio: audioMenu,
            brightness: brightMenu,
            wifi: wifiMenu,
            bluetooth: btMenu,
            battery: batMenu,
            notifications: notif,
            power: powerMenu
        })
    }
    WallpaperPicker { id: wallpaperPicker }
    Notifications { id: notif }
    Launcher { id: launcher }
    WifiMenu { id: wifiMenu; onChanged: bar.refreshStats() }
    BluetoothMenu { id: btMenu; onChanged: bar.refreshStats() }
    AudioMenu { id: audioMenu; onChanged: bar.scheduleFastRefresh() }
    BrightnessMenu { id: brightMenu; onChanged: bar.scheduleFastRefresh() }
    Osd {}
    CalendarMediaMenu { id: calMenu }
    BatteryMenu { id: batMenu; onChanged: bar.refreshStats() }
    ClipboardMenu { id: clipboardMenu }
    KeybindsMenu { id: keybindsMenu }
    DesktopClock {}
    DesktopMusic {}
    DesktopSysMon {}
    DesktopPhone {
        onMirrorRequested: castMenu.openMirror()
        onSecondScreenRequested: castMenu.openSecondScreen()
    }
    CastMenu { id: castMenu }
    PowerMenu { id: powerMenu }
    WindowSwitcher { id: windowSwitcher }
    LockScreen {}
}
