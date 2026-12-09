import QtQuick
import qs.themes.cyberpunk.shell.controls

// The cyberpunk skin of lib/ui's controls (iris lib/ui/Skin.qml): theme.toml names this file as the `skin`
// entry of `[shell] surfaces`, and each control of iris draws through its entry here. The entries are in
// controls/.
QtObject {
    readonly property QtObject button: ButtonSkin {}
    readonly property QtObject textButton: TextButtonSkin {}
    readonly property QtObject label: LabelSkin {}
    readonly property QtObject icon: IconSkin {}
    readonly property QtObject toggle: ToggleSkin {}
    readonly property QtObject keyCap: KeyCapSkin {}
    readonly property QtObject textField: TextFieldSkin {}
    readonly property QtObject select: SelectSkin {}
    readonly property QtObject spinBox: SpinBoxSkin {}
    readonly property QtObject statusLine: StatusLineSkin {}
    readonly property QtObject snackbar: SnackbarSkin {}
    readonly property QtObject tooltip: TooltipSkin {}
    readonly property QtObject dialog: DialogSkin {}
    readonly property QtObject heading: HeadingSkin {}
    readonly property QtObject eventChip: EventChipSkin {}
    readonly property QtObject calendarRow: CalendarRowSkin {}
}
