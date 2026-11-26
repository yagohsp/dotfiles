pragma Singleton

import Quickshell
import Quickshell.Io

// Reads the history kept by CopyQ (first line of each text item), newest first.
Singleton {
    id: root

    property var entries: []

    function reload(): void {
        loader.running = true;
    }

    function query(search: string): var {
        const needle = search.toLowerCase();
        return needle.length > 0 ? entries.filter(e => e.toLowerCase().includes(needle)) : entries;
    }

    function select(entry: string): void {
        Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/clipboard-select.sh"), entry]);
    }

    Process {
        id: loader

        command: ["copyq", "eval", "--", `
            for (var i = 0; i < size(); ++i) {
                var t = str(read(i));
                if (t) print(t.split("\\n")[0] + "\\n");
            }
            undefined;`]
        stdout: StdioCollector {
            onStreamFinished: root.entries = [...new Set(text.split("\n").filter(e => e.length > 0))].slice(0, 300)
        }
    }
}
