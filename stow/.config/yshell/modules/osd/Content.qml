pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import YshellLight.Config
import qs.components
import qs.components.controls
import qs.services
import qs.utils

// Single row: icon, thin bar and percentage.
CustomMouseArea {
    id: root

    required property real volume
    required property bool muted
    required property var stream
    required property string appName
    required property string appIcon

    readonly property real maxVolume: GlobalConfig.services.maxVolume
    readonly property color accent: muted ? Colours.palette.m3outline : ThemeInfo.osd

    function onWheel(event: WheelEvent) {
        const step = GlobalConfig.services.audioIncrement;
        if (stream) {
            if (event.angleDelta.y !== 0)
                Audio.setStreamVolume(stream, volume + (event.angleDelta.y > 0 ? step : -step));
        } else if (event.angleDelta.y > 0)
            Audio.incrementVolume();
        else if (event.angleDelta.y < 0)
            Audio.decrementVolume();
    }

    function setVolume(value: real): void {
        if (stream)
            Audio.setStreamVolume(stream, value);
        else
            Audio.setVolume(value);
    }

    function setFromBar(x: real): void {
        const pos = mapToItem(track, x, 0).x;
        setVolume(Math.max(0, Math.min(1, pos / track.width)) * maxVolume);
    }

    implicitWidth: 220
    implicitHeight: appName ? 66 : 44
    hoverEnabled: false

    onPressed: event => setFromBar(event.x)
    onPositionChanged: event => {
        if (pressed)
            setFromBar(event.x);
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        anchors.topMargin: 8
        anchors.bottomMargin: 8
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            visible: root.appName.length > 0
            spacing: 8

            Image {
                visible: root.appIcon.length > 0
                source: root.appIcon
                sourceSize: Qt.size(16, 16)
                Layout.preferredWidth: 16
                Layout.preferredHeight: 16
            }

            StyledText {
                Layout.fillWidth: true
                text: root.appName
                elide: Text.ElideRight
                color: Colours.palette.m3onSurfaceVariant
                font.pixelSize: 12
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            MaterialIcon {
                text: Icons.getVolumeIcon(root.volume, root.muted)
                color: root.accent
                font: Tokens.font.icon.medium
            }

            Rectangle {
                id: track

                Layout.fillWidth: true
                implicitHeight: 10
                radius: 5
                color: Colours.palette.m3surfaceContainerHighest

                Rectangle {
                    width: parent.width * (root.muted ? 0 : Math.min(1, root.volume / root.maxVolume))
                    height: parent.height
                    radius: 5
                    color: root.accent
                }
            }

            StyledText {
                text: root.muted ? "Muted" : `${Math.round(root.volume * 100)}%`
                color: Colours.palette.m3onSurface
                font.pixelSize: 12
                font.bold: true
            }
        }
    }
}
