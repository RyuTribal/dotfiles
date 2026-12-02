pragma Singleton

import QtQuick

// NotificationItem's action and dismiss calls do nothing: the views suite checks only its copy button.
QtObject {
    function attemptInvokeAction(id, identifier) {
    }

    function discardNotification(id) {
    }
}
