import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam

Scope {
    id: root

    property var theme
    property string passwordText: ""
    property bool authenticating: false
    property bool failed: false

    function tryUnlock(): void {
        if (!passwordText || authenticating)
            return;
        failed = false;
        authenticating = true;
        pam.start();
    }

    function editPassword(text: string): void {
        passwordText = text;
        if (failed)
            failed = false;
    }

    PamContext {
        id: pam
        configDirectory: Quickshell.env("HOME") + "/.config/quickshell/ref/pam"
        config: "qs-lock"

        onPamMessage: {
            if (responseRequired)
                respond(root.passwordText);
        }

        onCompleted: result => {
            root.authenticating = false;
            if (result === PamResult.Success) {
                root.passwordText = "";
                ShellState.locked = false;
            } else {
                root.passwordText = "";
                root.failed = true;
            }
        }

        onError: {
            root.authenticating = false;
            root.passwordText = "";
            root.failed = true;
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: ShellState.locked

        WlSessionLockSurface {
            id: lockSurface
            color: "#101b2c"

            LockSurface {
                anchors.fill: parent
                theme: root.theme
                locked: ShellState.locked
                passwordText: root.passwordText
                authenticating: root.authenticating
                failed: root.failed
                onPasswordChanged: text => root.editPassword(text)
                onUnlockRequested: root.tryUnlock()
            }
        }
    }
}
