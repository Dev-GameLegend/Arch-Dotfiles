// Shadow.qml - soft drop shadow behind the pill (loaded via Loader so a missing QtQuick.Effects can't break the shell).
import QtQuick
import QtQuick.Effects

Item {
    property real radius: 20
    Rectangle {
        id: src
        anchors.fill: parent
        radius: parent.radius
        color: "black"
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        source: src
        anchors.fill: src
        autoPaddingEnabled: true
        shadowEnabled: true
        shadowColor: "#aa000000"
        shadowBlur: 1.0
        shadowVerticalOffset: 4
    }
}
