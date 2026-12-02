//@ pragma UseQApplication
import Quickshell
import "bar"
import "menus"
import "overlays"
import "widgets"

ShellRoot {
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
    WallpaperPicker {}
    Notifications { id: notif }
    Launcher {}
    WifiMenu { id: wifiMenu; onChanged: bar.refreshStats() }
    BluetoothMenu { id: btMenu; onChanged: bar.refreshStats() }
    AudioMenu { id: audioMenu; onChanged: bar.scheduleFastRefresh() }
    BrightnessMenu { id: brightMenu; onChanged: bar.scheduleFastRefresh() }
    Osd {}
    CalendarMediaMenu { id: calMenu }
    BatteryMenu { id: batMenu; onChanged: bar.refreshStats() }
    ClipboardMenu {}
    KeybindsMenu {}
    DesktopClock {}
    DesktopMusic {}
    DesktopSysMon {}
    DesktopPhone {
        onMirrorRequested: castMenu.openMirror()
        onSecondScreenRequested: castMenu.openSecondScreen()
    }
    CastMenu { id: castMenu }
    PowerMenu { id: powerMenu }
    WindowSwitcher {}
    LockScreen {}
}
