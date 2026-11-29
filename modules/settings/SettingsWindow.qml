import Quickshell
import Quickshell.Hyprland
import QtQuick
import "../common"
import "../../services"
import "state"
import "pages"
import "SettingsRegistry.js" as Registry
import "window"

FloatingWindow {
    id: win

    title: I18n.tr("settings.window.title")
    implicitWidth: Appearance.sizing.settings.width
    implicitHeight: Appearance.sizing.settings.height
    minimumSize: Qt.size(Appearance.sizing.settings.width * 3 / 4, Appearance.sizing.settings.height * 3 / 4)
    color: Appearance.colors.windowSurface
    visible: SettingsState.visible

    // Closing through the compositor unmaps the window; keep state in sync.
    onVisibleChanged: {
        if (!visible && SettingsState.visible)
            SettingsState.close();
    }

    // Hyprland's initial_workspace_tracking opens a process's first window on
    // the workspace the process was launched on (exec-once → usually 1), not
    // the one the user is on. Pull the window to the focused workspace.
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name !== "openwindow")
                return;
            const args = event.parse(4); // address, workspace name, class, title
            const ws = Hyprland.focusedWorkspace;
            if (args[3] === win.title && ws && args[1] !== ws.name)
                Hyprland.dispatch("movetoworkspace " + ws.id + ",address:0x" + args[0]);
        }
    }

    // Esc: a sheet or picker closes first; text fields claim Esc themselves
    // (see YTextField / the sidebar search), so only a bare Esc reaches here.
    Shortcut {
        sequence: "Escape"
        onActivated: {
            if (!SettingsState.dismissTopOverlay())
                SettingsState.close();
        }
    }
    Shortcut {
        sequences: ["Ctrl+F", "Ctrl+K"]
        onActivated: SettingsState.focusSearch()
    }
    Shortcut {
        sequence: "Ctrl+W"
        onActivated: SettingsState.close()
    }
    Shortcut {
        sequence: "Alt+Left"
        onActivated: SettingsState.back()
    }
    Shortcut {
        sequence: "Alt+Right"
        onActivated: SettingsState.forward()
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: 0
        scale: 0.96

        // Tab / arrows: lets pages tell keyboard focus moves from mouse and load focus.
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab || event.key === Qt.Key_Up || event.key === Qt.Key_Down || event.key === Qt.Key_Left || event.key === Qt.Key_Right)
                SettingsState.lastNavKeyMs = Date.now();
            event.accepted = false;
        }

        states: State {
            name: "shown"
            when: SettingsState.visible
            PropertyChanges {
                content.opacity: 1
                content.scale: 1
            }
        }
        transitions: Transition {
            NumberAnimation {
                properties: "opacity,scale"
                duration: Appearance.animation.normal
                easing.type: Appearance.animationCurves.outCubic
            }
        }

        Sidebar {
            id: sidebar
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Appearance.sizing.settings.sidebarWidth
        }

        Column {
            anchors.left: sidebar.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom

            Toolbar {
                width: parent.width
            }

            Loader {
                id: pageLoader
                width: parent.width
                height: parent.height - Appearance.sizing.settings.toolbarHeight
                // Page ids map to components in SettingsRegistry.js (`source`).
                source: Registry.resolve(SettingsState.currentPage).source

                // Page transition: the new page fades in with a short slide
                // (from the right when pushing a subpage, from the left when
                // popping back, a slight rise + scale between top-level pages).
                property string _last: ""
                property real _dx: 0
                property real _dy: 0
                property real _s: 1
                transform: Translate {
                    x: pageLoader._dx
                    y: pageLoader._dy
                }
                scale: _s
                transformOrigin: Item.Center

                onLoaded: {
                    const cur = SettingsState.currentPage;
                    const wasSub = Registry.isSubpage(_last);
                    const isSub = Registry.isSubpage(cur);
                    // Top-level pages: a quick fade only (switching pages is frequent,
                    // anything more gets repetitive). Subpages keep a short slide so
                    // going one level deeper/back still reads as navigation.
                    const dist = Appearance.sizing.settings.contentPadding / 2;
                    _dy = 0;
                    _s = 1;
                    if (isSub && !wasSub)
                        _dx = dist;
                    else if (wasSub && !isSub)
                        _dx = -dist;
                    else
                        _dx = 0;
                    _last = cur;
                    opacity = 0;
                    enterAnim.restart();
                }

                ParallelAnimation {
                    id: enterAnim
                    NumberAnimation {
                        target: pageLoader
                        property: "opacity"
                        to: 1
                        duration: Appearance.animation.fast
                        easing.type: Appearance.animationCurves.outCubic
                    }
                    NumberAnimation {
                        target: pageLoader
                        properties: "_dx,_dy"
                        to: 0
                        duration: Appearance.animation.normal
                        easing.type: Appearance.animationCurves.outCubic
                    }
                }
            }
        }

        Toast {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Appearance.sizing.settings.toastBottomMargin
            z: 10
        }
    }
}
