// Txt.qml - Text with the theme defaults. mono = code font, caps = small tracked uppercase label.
import QtQuick
import qs

Text {
    property bool mono: false
    property bool caps: false
    color: Theme.text
    font.family: mono ? Theme.fontMono : Theme.fontUi
    font.pixelSize: 13
    font.capitalization: caps ? Font.AllUppercase : Font.MixedCase
    font.letterSpacing: caps ? 1.2 : 0
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
