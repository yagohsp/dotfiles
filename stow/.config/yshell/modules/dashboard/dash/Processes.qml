pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import YshellLight.Config
import qs.components
import qs.components.containers
import qs.services

Item {
    id: root

    readonly property string user: Quickshell.env("USER")
    readonly property int maxRows: 40

    property string sortBy: "cpu"

    property var snapshot: []
    readonly property var rows: {
        const key = sortBy === "cpu" ? "cpu" : "mem";
        const other = sortBy === "cpu" ? "mem" : "cpu";
        return snapshot.slice().sort((a, b) => b[key] - a[key] || b[other] - a[other]).slice(0, maxRows);
    }

    // Rows must not move under the pointer, or a click could land on a different process
    readonly property bool frozen: listHover.hovered
    property var pending: null

    function publish(tasks: var): void {
        if (frozen)
            pending = tasks;
        else
            snapshot = tasks;
    }

    function formatMem(kib: real): string {
        return kib >= 1048576 ? `${(kib / 1048576).toFixed(1)} G` : `${Math.round(kib / 1024)} M`;
    }

    function forceKill(app: var): void {
        Quickshell.execDetached(["kill", "-KILL", ...app.pids.map(String)]);
        ProcessList.drop(app.key);
        snapshot = snapshot.filter(a => a.key !== app.key);
        if (pending)
            pending = pending.filter(a => a.key !== app.key);
    }

    onFrozenChanged: {
        if (frozen)
            return;
        if (pending) {
            snapshot = pending;
            pending = null;
        }
    }

    onSortByChanged: list.positionViewAtBeginning()

    Connections {
        target: ProcessList

        function onAppsChanged(): void {
            root.publish(ProcessList.apps);
        }
    }

    Component.onCompleted: {
        snapshot = ProcessList.apps;
        ProcessList.viewers++;
    }
    Component.onDestruction: ProcessList.viewers--

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.small

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            StyledText {
                Layout.fillWidth: true
                text: "Processos"
                color: Colours.palette.m3onSurface
                font.bold: true
            }

            SortButton {
                key: "cpu"
                label: "CPU"
            }

            SortButton {
                key: "ram"
                label: "RAM"
            }
        }

        StyledListView {
            id: list

            Layout.fillWidth: true
            Layout.fillHeight: true

            clip: true
            spacing: 2
            // Counted, not the list itself: every frame brings new objects, and rebuilding
            // the delegates would drop the hover
            model: root.rows.length

            HoverHandler {
                id: listHover
            }

            delegate: Rectangle {
                id: row

                required property int index
                readonly property var proc: root.rows[index] ?? ({})
                readonly property bool killable: proc.user === root.user && proc.name !== "quickshell"

                width: ListView.view.width
                implicitHeight: 28
                radius: 8
                color: rowHover.hovered ? Colours.palette.m3surfaceContainerHigh : "transparent"

                HoverHandler {
                    id: rowHover
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 4
                    spacing: 8

                    StyledText {
                        Layout.fillWidth: true
                        text: (row.proc.pids?.length ?? 0) > 1 ? `${row.proc.name} ×${row.proc.pids.length}` : (row.proc.name ?? "")
                        elide: Text.ElideRight
                        color: Colours.palette.m3onSurface
                    }

                    StyledText {
                        Layout.preferredWidth: 64
                        horizontalAlignment: Text.AlignRight
                        text: root.sortBy === "cpu" ? `${(row.proc.cpu ?? 0).toFixed(1)}%` : root.formatMem(row.proc.mem ?? 0)
                        color: Colours.palette.m3onSurface
                        font.bold: true
                    }

                    Rectangle {
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 22
                        radius: 7
                        opacity: row.killable ? 1 : 0
                        color: killArea.containsMouse ? Colours.palette.m3errorContainer : "transparent"

                        MaterialIcon {
                            anchors.centerIn: parent
                            text: "close"
                            color: killArea.containsMouse ? Colours.palette.m3onErrorContainer : Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.icon.small
                        }

                        MouseArea {
                            id: killArea

                            anchors.fill: parent
                            enabled: row.killable
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.forceKill(row.proc)
                        }
                    }
                }
            }
        }
    }

    component SortButton: Rectangle {
        id: button

        required property string key
        required property string label
        readonly property bool active: root.sortBy === key

        implicitWidth: buttonText.implicitWidth + 20
        implicitHeight: 26
        radius: 8
        color: active ? Colours.palette.m3primaryContainer : area.containsMouse ? Colours.palette.m3surfaceContainerHigh : "transparent"

        StyledText {
            id: buttonText

            anchors.centerIn: parent
            text: button.label
            color: button.active ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurfaceVariant
            font.bold: button.active
        }

        MouseArea {
            id: area

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.sortBy = button.key
        }
    }
}
