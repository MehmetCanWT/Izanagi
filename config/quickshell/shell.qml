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
    }
    WallpaperPicker {}
    Notifications { id: notif }
    Launcher {}
    WifiMenu { onChanged: bar.refreshStats() }
    BluetoothMenu { onChanged: bar.refreshStats() }
    AudioMenu { onChanged: bar.refreshStats() }
    BrightnessMenu { onChanged: bar.refreshStats() }
    Osd {}
    CalendarMediaMenu {}
    BatteryMenu { id: batMenu; onChanged: bar.refreshStats() }
    ClipboardMenu {}
    KeybindsMenu {}
    DesktopClock {}
    DesktopMusic {}
    DesktopSysMon {}
    DesktopPhone {}
    PowerMenu {}
    WindowSwitcher {}
    LockScreen {}
}
