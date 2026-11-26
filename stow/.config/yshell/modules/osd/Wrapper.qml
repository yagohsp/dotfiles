pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import YshellLight.Config
import qs.components
import qs.services

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property bool sidebarOrSessionVisible

    property bool hovered
    readonly property bool shouldBeActive: screenState.osd && Config.osd.enabled && !screenState.dashboard && !(screenState.utilities && Config.utilities.enabled)
    property real offsetScale: shouldBeActive ? 0 : 1
    property real sidebarOffset: sidebarOrSessionVisible ? 12 : 0

    property real volume
    property bool muted
    // The app whose volume changed last, or null while showing the output
    property var stream: null
    property string appName: ""
    property string appIcon: ""

    function showOutput(): void {
        stream = null;
        appName = "";
        appIcon = "";
        volume = Audio.volume;
        muted = Audio.muted;
        show();
    }

    function showStream(node: var): void {
        stream = node;
        appName = Audio.getStreamName(node);
        const iconName = node.properties["application.icon-name"] || node.properties["application.process.binary"] || appName;
        appIcon = Quickshell.iconPath(String(iconName).toLowerCase(), true);
        volume = Audio.getStreamVolume(node);
        muted = Audio.getStreamMuted(node);
        show();
    }

    function show(): void {
        if (startupSettle.running)
            return;
        screenState.osd = true;
        timer.restart();
    }

    Component.onCompleted: {
        volume = Audio.volume;
        muted = Audio.muted;
    }

    visible: offsetScale < 1
    implicitWidth: content.implicitWidth
    implicitHeight: content.implicitHeight
    opacity: 1 - offsetScale

    Behavior on offsetScale {
        Anim {}
    }

    Connections {
        function onMutedChanged(): void {
            root.showOutput();
        }

        function onVolumeChanged(): void {
            root.showOutput();
        }

        target: Audio
    }

    Instantiator {
        // Only what apps play: recording streams (OBS, the widget's own parec peak meters) come
        // and go with volumes nobody chose
        model: Audio.streams.filter(n => n.properties["media.class"] === "Stream/Output/Audio" && n.properties["application.name"] !== "parec" && n.properties["application.process.binary"] !== "parec")

        delegate: Connections {
            id: watcher

            required property var modelData
            property bool settled

            function changed(): void {
                if (settled)
                    root.showStream(modelData);
            }

            function onVolumeChanged(): void {
                changed();
            }

            function onMutedChanged(): void {
                changed();
            }

            target: modelData?.audio ?? null

            // A new stream reports its starting volume once it is ready, which is not a change
            property Timer settle: Timer {
                interval: 1500
                running: true
                onTriggered: watcher.settled = true
            }
        }
    }

    // Pipewire reports the real volume a moment after the shell starts, which is not a change
    Timer {
        id: startupSettle

        interval: 5000
        running: true
    }

    Timer {
        id: timer

        interval: root.Config.osd.hideDelay
        onTriggered: {
            if (!root.hovered)
                root.screenState.osd = false;
        }
    }

    Loader {
        id: content

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left

        asynchronous: true
        active: root.shouldBeActive || root.visible

        sourceComponent: Content {
            volume: root.volume
            muted: root.muted
            stream: root.stream
            appName: root.appName
            appIcon: root.appIcon
        }
    }
}
