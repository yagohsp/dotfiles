pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import YshellLight.Config
import qs.components
import qs.components.containers
import qs.components.controls
import qs.services
import qs.modules.launcher.items
import qs.modules.launcher.services

// The clipboard history as a normal (movable, resizable) window, opened from the
// button in the launcher's search bar. Clicking an entry copies it and keeps the
// window open; i3 floats it (window-rules.conf: title "Clipboard").
Singleton {
    id: root

    property var win: null

    function create(): void {
        ClipboardHistory.reload();
        if (!win)
            win = winComp.createObject(dummy);
    }

    QtObject {
        id: dummy
    }

    // CopyQ keeps adding entries; refresh while the window is open.
    Timer {
        interval: 1000
        repeat: true
        running: root.win !== null
        onTriggered: ClipboardHistory.reload()
    }

    Component {
        id: winComp

        FloatingWindow {
            id: win

            title: "Clipboard"
            color: Colours.tPalette.m3surface
            surfaceFormat.opaque: false

            implicitWidth: 460
            implicitHeight: 600
            minimumSize.width: 260
            minimumSize.height: 200

            contentItem.Config.screen: screen.name
            contentItem.Tokens.screen: screen.name

            onVisibleChanged: {
                if (!visible)
                    destroy();
            }
            Component.onDestruction: {
                if (root.win === win)
                    root.win = null;
            }

            Item {
                anchors.fill: parent
                anchors.margins: Tokens.padding.large

                StyledListView {
                    id: list

                    // ClipItem closes the launcher through this; there is none here.
                    readonly property var screenState: null

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: search.top
                    anchors.bottomMargin: Tokens.padding.large

                    clip: true
                    spacing: Tokens.spacing.small
                    orientation: Qt.Vertical

                    model: ScriptModel {
                        values: ClipboardHistory.query(search.text)
                    }

                    highlightFollowsCurrentItem: false
                    highlight: StyledRect {
                        radius: Tokens.rounding.large
                        color: Colours.palette.m3onSurface
                        opacity: 0.08

                        y: list.currentItem?.y ?? 0
                        implicitWidth: list.width
                        implicitHeight: list.currentItem?.implicitHeight ?? 0
                    }

                    delegate: ClipItem {
                        list: list
                    }
                }

                SearchBar {
                    id: search

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom

                    topPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)
                    bottomPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)

                    placeholderText: "Buscar no clipboard"

                    onTextChanged: list.currentIndex = 0
                    onAccepted: list.currentItem?.onClicked()

                    Keys.onUpPressed: list.decrementCurrentIndex()
                    Keys.onDownPressed: list.incrementCurrentIndex()
                    Keys.onEscapePressed: win.visible = false

                    Component.onCompleted: forceActiveFocus()
                }
            }
        }
    }
}
