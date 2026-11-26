pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Running apps with their summed CPU and memory. Sampled slowly while nothing shows them,
// so the dashboard has a list ready the moment it opens.
Singleton {
    id: root

    property var apps: []
    property int viewers: 0
    // Remembered on start: by the time the output is parsed the process is gone
    property int topPid: -1

    function init(): void {
    }

    function drop(key: string): void {
        apps = apps.filter(a => a.key !== key);
    }

    function parseFrame(text: string): void {
        const found = new Map();
        for (const line of text.split("\n")) {
            const f = line.trim().split(/\s+/);
            if (f.length < 12 || !/^\d+$/.test(f[0]))
                continue;

            const pid = parseInt(f[0]);
            const mem = parseInt(f[5]);
            // Kernel threads have no memory of their own and can't be usefully killed
            if (!(mem > 0) || pid === topPid)
                continue;

            const user = f[1];
            const name = f.slice(11).join(" ");
            const key = `${user}/${name}`;
            const app = found.get(key) ?? {
                key: key,
                user: user,
                name: name,
                cpu: 0,
                mem: 0,
                pids: []
            };
            app.cpu += parseFloat(f[8]);
            app.mem += mem;
            app.pids.push(pid);
            found.set(key, app);
        }
        apps = [...found.values()];
    }

    onViewersChanged: {
        if (viewers > 0)
            top.running = true;
    }

    // The first frame top prints holds lifetime averages, so each run samples twice and keeps the last
    Process {
        id: top

        onStarted: root.topPid = processId

        // A clean HOME ignores any toprc that reorders the columns; C keeps "." as the decimal point
        environment: ({
                LC_ALL: "C",
                HOME: "/var/empty",
                XDG_CONFIG_HOME: "/var/empty"
            })
        command: ["top", "-b", "-n", "2", "-d", root.viewers > 0 ? "1.5" : "0.25", "-e", "k", "-w", "512"]
        stdout: StdioCollector {
            onStreamFinished: root.parseFrame(text.slice(text.lastIndexOf("top - ")))
        }
    }

    Timer {
        running: !top.running
        triggeredOnStart: true
        interval: root.viewers > 0 ? 500 : 15000
        onTriggered: top.running = true
    }
}
