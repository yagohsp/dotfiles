#!/usr/bin/env python3
import json, os, subprocess, sys, time

WS_NAMES = {1:"1:A",2:"2:S",3:"3:D",4:"4:F",5:"5:Z",6:"6:X",7:"7:C",8:"8:V"}

ICON_OVERRIDES = {
    "kitty": "/usr/share/icons/rose-pine-dawn-icons/48x48/apps/terminal.svg",
}

icon_cache: dict[str, str] = {}
WINDOW_ICONS = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "yshell", "window-icons")

def window_icon(cls: str, window: int) -> str:
    """The icon a window carries itself (_NET_WM_ICON). Wine and Proton games, like the ones
    Faugus runs as steam_app_*, have no themed icon but set this from the .exe."""
    path = os.path.join(WINDOW_ICONS, "".join(c if c.isalnum() or c in "-_." else "_" for c in cls) + ".png")
    if os.path.exists(path):
        return f"file://{path}"
    try:
        out = subprocess.run(["xprop", "-id", str(window), "-notype", "32c", "_NET_WM_ICON"],
                             capture_output=True, text=True, timeout=3).stdout
        _, _, values = out.partition("=")
        data = [int(v) for v in values.split(",") if v.strip()]
        icons, i = [], 0
        while i + 2 <= len(data):
            w, h = data[i], data[i + 1]
            if w <= 0 or h <= 0 or i + 2 + w * h > len(data):
                break
            icons.append((w, h, data[i + 2:i + 2 + w * h]))
            i += 2 + w * h
        if not icons:
            return ""
        # Closest to the 20 px it is drawn at, preferring larger so it scales down cleanly
        w, h, pixels = min(icons, key=lambda ic: (ic[0] < 20, abs(ic[0] - 48)))
        from PIL import Image
        rgba = bytearray()
        for argb in pixels:
            rgba += bytes(((argb >> 16) & 255, (argb >> 8) & 255, argb & 255, (argb >> 24) & 255))
        os.makedirs(WINDOW_ICONS, exist_ok=True)
        Image.frombytes("RGBA", (w, h), bytes(rgba)).save(path + ".tmp", "PNG")
        os.replace(path + ".tmp", path)
        return f"file://{path}"
    except Exception:
        return ""

def find_icon(cls: str) -> str:
    key = cls.lower()
    if key in icon_cache:
        return icon_cache[key]
    if key in ICON_OVERRIDES:
        return f"file://{ICON_OVERRIDES[key]}"
    result = ""
    for base in (
        f"/usr/share/icons/hicolor/scalable/apps/{key}",
        f"/usr/share/icons/hicolor/48x48/apps/{key}",
        f"/usr/share/pixmaps/{key}",
    ):
        for ext in ("svg", "png", "xpm"):
            path = f"{base}.{ext}"
            if os.path.exists(path):
                result = f"file://{path}"
                break
        if result:
            break
    if not result:
        for ext in ("svg", "png"):
            try:
                out = subprocess.run(
                    ["find", "/usr/share/icons", "-path", f"*/apps/{key}.{ext}"],
                    capture_output=True, text=True, timeout=3
                ).stdout.strip()
                if out:
                    result = f"file://{out.splitlines()[0]}"
                    break
            except Exception:
                pass
    icon_cache[key] = result
    return result

def load_monitors() -> tuple[str, str]:
    env = {}
    with open(os.path.expanduser("~/dotfiles/monitors.env")) as f:
        for line in f:
            line = line.strip().lstrip("export ")
            if "=" in line:
                k, _, v = line.partition("=")
                env[k] = v.strip('"')
    return env.get("PRIMARY_MONITOR", ""), env.get("SECONDARY_MONITOR", "")

def collect_windows(node: dict, result: dict, ws_num: int | None = None) -> None:
    if node.get("type") == "workspace":
        ws_num = node.get("num")
        result.setdefault(ws_num, {})
    if ws_num is not None and node.get("window") is not None:
        cls = node.get("window_properties", {}).get("class", "")
        if cls and cls not in result[ws_num]:
            result[ws_num][cls] = node["window"]
    for child in node.get("nodes", []) + node.get("floating_nodes", []):
        collect_windows(child, result, ws_num)

def has_fullscreen(node: dict) -> bool:
    if node.get("window") is not None and node.get("fullscreen_mode", 0) != 0:
        return True
    return any(has_fullscreen(c) for c in node.get("nodes", []) + node.get("floating_nodes", []))

def fullscreen_workspaces(node: dict, result: set) -> None:
    if node.get("type") == "workspace":
        if has_fullscreen(node):
            result.add(node.get("num"))
        return
    for child in node.get("nodes", []):
        fullscreen_workspaces(child, result)

def emit() -> None:
    primary, secondary = load_monitors()
    ws_list = json.loads(subprocess.run(
        ["i3-msg", "-t", "get_workspaces"], capture_output=True, text=True
    ).stdout)
    tree = json.loads(subprocess.run(
        ["i3-msg", "-t", "get_tree"], capture_output=True, text=True
    ).stdout)

    ws_map = {w["num"]: w for w in ws_list}
    win_map: dict[int, dict[str, int]] = {}
    collect_windows(tree, win_map)
    fullscreen: set[int] = set()
    fullscreen_workspaces(tree, fullscreen)

    out = []
    for i in range(1, 9):
        ws = ws_map.get(i)
        classes = win_map.get(i, {})
        icons = [ic for ic in (find_icon(c) or window_icon(c, w) for c, w in classes.items()) if ic]
        out.append({
            "id": i,
            "name": WS_NAMES[i],
            "active": ws["focused"] if ws else False,
            "occupied": len(classes) > 0,
            "monitor": ws["output"] if ws else (primary if i <= 4 else secondary),
            "icons": icons,
            "fullscreen": i in fullscreen,
        })
    print(json.dumps(out), flush=True)

# i3 restart drops IPC subscribers, so reconnect instead of exiting
# (otherwise the bar freezes on the last state it saw).
# The shell going away closes stdout: exit then, or this loop would outlive it.
while True:
    try:
        emit()
    except BrokenPipeError:
        sys.exit(0)
    except (json.JSONDecodeError, OSError):
        time.sleep(0.5)
        continue
    proc = subprocess.Popen(
        ["i3-msg", "-t", "subscribe", "-m", '["workspace", "window"]'],
        stdout=subprocess.PIPE, text=True
    )
    try:
        for _ in proc.stdout:
            emit()
    except BrokenPipeError:
        proc.kill()
        sys.exit(0)
    except (json.JSONDecodeError, OSError):
        proc.kill()
    proc.wait()
    time.sleep(0.5)
