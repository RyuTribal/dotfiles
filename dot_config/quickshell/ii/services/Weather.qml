pragma Singleton
pragma ComponentBehavior: Bound

import "weather.js" as WeatherText
import qs
import qs.modules.common
import QtQuick
import Quickshell

/**
 * The weather in the bar and the top menu's Weather tab, a thin client of axon's `weather` topic (section
 * 32): axon finds the place, fetches the forecast and keeps it current, and this words it for the
 * views.
 */
Singleton {
    id: root

    readonly property BackendTopic topic: BackendTopic {
        name: "weather"
        onSnapshot: data => root._data = data
    }

    readonly property var data: WeatherText.dataOf(_data, _timeFormat)
    readonly property bool enabled: WeatherText.isShown(topic.status, topic.errorCode)
    readonly property string status: topic.status
    readonly property double observedAt: topic.observedAt
    readonly property var knownAt: topic.hasData ? topic.knownAt : null
    readonly property bool fresh: topic.status === "ok" && Backend.up
    readonly property string statusLine: WeatherText.statusLine(topic.status, topic.errorCode, topic.errorMessage, topic.hasData, knownAt, Backend.up, ms => WeatherText.clockText(ms, _timeFormat), Translation.tr)
    readonly property string statusKind: WeatherText.statusKind(topic.status, topic.errorCode, topic.hasData, Backend.up)
    readonly property bool loading: !topic.hasData && Backend.up && (topic.status === "waiting" || topic.status === "starting")
    readonly property var daylight: WeatherText.daylight(_data?.sun ?? null, Backend.now, ms => WeatherText.clockText(ms, _timeFormat), Translation.tr)
    readonly property bool placeFromOpenStreetMap: _source === "geoclue" || _source === "cached"

    readonly property bool canRelocate: {
        if (!enabled)
            return false;
        if (_data === null)
            return topic.status === "unconfigured" && topic.errorCode === "not_configured";
        return _source !== "config";
    }
    // A failed engine or a dead axon never reports the relocate's end, so the kept data would say running.
    readonly property bool relocating: Backend.up && topic.status !== "failed" && (_calling || _data?.relocate.state === "running")
    readonly property string relocateError: {
        if (relocating)
            return "";
        const failure = _relocateCallError ?? (_data?.relocate.state === "failed" ? _data.relocate.error : null);
        return failure ? WeatherText.relocateErrorText(failure, Translation.tr) : "";
    }

    property var _data: null
    property bool _calling: false
    property var _relocateCallError: null
    readonly property string _source: _data?.location.source ?? ""
    readonly property string _timeFormat: Config.options?.time.format ?? "hh:mm"

    // Asks axon for a fresh location fix and place name. The topic's `relocate` shows the progress;
    // a refused call shows its reason in relocateError.
    function relocate() {
        _calling = true;
        _relocateCallError = null;
        Backend.call("weather.relocate", {}, reply => {
            root._calling = false;
            root._relocateCallError = reply.ok ? null : reply.error;
        });
    }
}
