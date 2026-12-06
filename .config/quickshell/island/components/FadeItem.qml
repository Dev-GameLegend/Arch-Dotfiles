// FadeItem.qml - base for every view: cross-fades with `shown`, ignores input while hidden.
import QtQuick
import qs

Item {
    property bool shown: false
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity {
        enabled: Theme.animationsEnabled
        NumberAnimation { duration: Theme.durFade; easing.type: Easing.OutCubic }
    }
}
