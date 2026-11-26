// G603 side buttons (Mouse 4/5 = X buttons 8/9):
//   - in World of Warcraft: passed through untouched (game sees Mouse4/Mouse5)
//   - everywhere else: back = paste, front = copy (via smart-clipboard), fired on press
// Watches _NET_ACTIVE_WINDOW and grabs/ungrabs the buttons on the root window.
// Build: gcc -O2 -o mouse-side-buttons mouse-side-buttons.c -lX11
#include <X11/Xlib.h>
#include <X11/Xatom.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static const char *PASSTHROUGH_TITLE = "World of Warcraft";
static char script[1024];

static Display *dpy;
static Window root;
static Atom a_active, a_name, a_utf8;
static int grabbed = 0;

static int ignore_errors(Display *d, XErrorEvent *e) { (void)d; (void)e; return 0; }

static int active_is_passthrough(void) {
    Atom type; int fmt; unsigned long n, after; unsigned char *data = NULL;
    Window w = None;
    if (XGetWindowProperty(dpy, root, a_active, 0, 1, False, XA_WINDOW, &type, &fmt,
                           &n, &after, &data) == Success && data) {
        if (n) w = *(Window *)data;
        XFree(data);
    }
    if (w == None) return 0;
    data = NULL;
    int match = 0;
    if (XGetWindowProperty(dpy, w, a_name, 0, 256, False, a_utf8, &type, &fmt,
                           &n, &after, &data) == Success && data) {
        match = strncmp((char *)data, PASSTHROUGH_TITLE, strlen(PASSTHROUGH_TITLE)) == 0;
        XFree(data);
    }
    return match;
}

static void update(void) {
    int want = !active_is_passthrough();
    if (want == grabbed) return;
    for (unsigned b = 8; b <= 9; b++) {
        if (want)
            XGrabButton(dpy, b, AnyModifier, root, False, ButtonPressMask,
                        GrabModeAsync, GrabModeAsync, None, None);
        else
            XUngrabButton(dpy, b, AnyModifier, root);
    }
    XSync(dpy, False);
    grabbed = want;
}

static void run(const char *arg) {
    if (fork() == 0) {
        setsid();
        execl(script, script, arg, (char *)NULL);
        _exit(127);
    }
}

int main(void) {
    signal(SIGCHLD, SIG_IGN);
    snprintf(script, sizeof script, "%s/.config/i3/scripts/smart-clipboard", getenv("HOME"));
    if (!(dpy = XOpenDisplay(NULL))) { fprintf(stderr, "cannot open display\n"); return 1; }
    XSetErrorHandler(ignore_errors);
    root = DefaultRootWindow(dpy);
    a_active = XInternAtom(dpy, "_NET_ACTIVE_WINDOW", False);
    a_name = XInternAtom(dpy, "_NET_WM_NAME", False);
    a_utf8 = XInternAtom(dpy, "UTF8_STRING", False);
    XSelectInput(dpy, root, PropertyChangeMask);
    update();

    for (;;) {
        XEvent ev;
        XNextEvent(dpy, &ev);
        if (ev.type == PropertyNotify && ev.xproperty.atom == a_active) {
            update();
        } else if (ev.type == ButtonPress) {
            if (ev.xbutton.button == 8) run("paste");
            else if (ev.xbutton.button == 9) run("copy");
        }
    }
}
