import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Theme { id: theme }

    Background {}
    Bar { theme: theme }
    Sidebar { theme: theme }
    RecordingOverlay { theme: theme }
    Settings { theme: theme }
    LockScreen { theme: theme }

    IpcHandler {
        target: "media"
        function toggle(): void { ShellState.togglePlayback(); }
        function next(): void { ShellState.nextTrack(); }
        function previous(): void { ShellState.previousTrack(); }
        function stop(): void { ShellState.stopPlayback(); }
    }

    IpcHandler {
        target: "session"
        function lock(): void { ShellState.locked = true; }
    }

}
