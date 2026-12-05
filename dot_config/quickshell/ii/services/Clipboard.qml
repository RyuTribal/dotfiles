pragma Singleton
pragma ComponentBehavior: Bound

import "backend.js" as BackendHelpers
import "clipboard.js" as ClipboardText
import qs
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property BackendTopic topic: BackendTopic {
        name: "clipboard"
        onSnapshot: data => root._data = data
    }

    readonly property var historyRev: _data?.history.rev ?? null
    readonly property int historyCount: _data?.history.count ?? 0
    readonly property string currentId: _data?.current_id ?? ""
    readonly property string status: topic.status
    readonly property string statusLine: ClipboardText.statusLine(topic.status, topic.errorCode, topic.errorMessage, topic.hasData, topic.knownAt, Backend.up, ms => Qt.formatTime(new Date(ms), "hh:mm"), Translation.tr)
    readonly property string notice: ClipboardText.notice(statusLine, lastRefusal, Backend.now)

    property string query: ""
    property bool listing: false
    readonly property var results: list.items
    property var lastRefusal: null

    property var _data: null

    readonly property BackendList list: BackendList {
        method: "clipboard.list"
        collection: "history"
        args: ({
                query: root.query
            })
        collectionRev: root.historyRev
        active: root.listing
    }

    function fetchMore() {
        list.fetchMore();
    }

    function copy(id) {
        _call("clipboard.copy", {
            id: id
        }, null);
    }

    function deleteEntry(id) {
        _call("clipboard.delete", {
            id: id
        }, null);
    }

    // `done(ok, reasonText)` once axon answered.
    function setText(text, done) {
        const args = {
            text: text
        };
        if (!BackendHelpers.fitsOneFrame("clipboard.set_text", args)) {
            _refused("frame_too_large", "", done);
            return;
        }
        _call("clipboard.set_text", args, done);
    }

    function _call(method, args, done) {
        Backend.call(method, args, reply => {
            if (reply.ok)
                done?.(true, "");
            else
                root._refused(reply.error?.code ?? "internal", reply.error?.message ?? "", done);
        });
    }

    function _refused(code, message, done) {
        const text = ClipboardText.refusalText(code, message, Translation.tr);
        lastRefusal = {
            text: text,
            at: Backend.now
        };
        done?.(false, text);
    }
}
