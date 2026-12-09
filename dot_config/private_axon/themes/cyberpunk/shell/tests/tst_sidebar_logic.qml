import QtQuick
import QtTest
import qs.lib.axon
import "../sidebar/sidebar.js" as Sidebar

// sidebar/sidebar.js over axon's goldens (tools/test/fixtures) and frames changed from them: the line
// under each quick toggle, the slider labels' device names, the uptime, the dialogs' words. The Bluetooth
// lines take the base sidebar's bluetoothState, written out here as `adapter` builds it (a suite runs from
// the theme folder, which cannot reach the base sidebar's file).
TestCase {
    id: tc
    name: "CyberpunkSidebarLogic"

    // sidebar_right.js bluetoothState over the fixture, `running` false as for a stale source_down topic.
    function adapter(data, running) {
        const up = running ?? true;
        return {
            present: true,
            running: up,
            enabled: up && data.adapter.powered,
            blocked: data.adapter.blocked,
            discovering: data.adapter.discovering,
            connectedCount: up ? data.connected_count : 0,
            devices: data.devices,
            pairing: null
        };
    }

    function test_uptimeShort() {
        const minute = 60000;
        compare(Sidebar.uptimeShort(null), "--");
        compare(Sidebar.uptimeShort(-5 * minute), "0m");
        compare(Sidebar.uptimeShort(12 * minute), "12m");
        compare(Sidebar.uptimeShort((4 * 60 + 8) * minute), "4h 08m");
        compare(Sidebar.uptimeShort((29 * 60 + 7) * minute), "1d 05h");
    }

    function test_networkStatus() {
        const data = Axon.fixture("network");
        compare(Sidebar.networkStatus(data), {
            text: "Hemma_5G",
            tone: "cy"
        });
        data.ethernet.connected = true;
        data.ethernet.name = "Wired 1";
        compare(Sidebar.networkStatus(data).text, "Wired 1");
        data.ethernet.connected = false;
        data.wifi.enabled = false;
        compare(Sidebar.networkStatus(data), {
            text: "OFF",
            tone: "ink"
        });
        compare(Sidebar.networkStatus(null).text, "--");
    }

    function test_bluetoothStatus() {
        const data = Axon.fixture("bluetooth");
        const state = adapter(data);
        compare(Sidebar.bluetoothStatus(state, "WH-1000XM4"), {
            text: "WH-1000XM4",
            tone: "cy"
        });
        data.connected_count = 3;
        compare(Sidebar.bluetoothStatus(adapter(data), "WH-1000XM4").text, "WH-1000XM4 +2");
        data.connected_count = 0;
        compare(Sidebar.bluetoothStatus(adapter(data), null).text, "ON");
        data.adapter.powered = false;
        compare(Sidebar.bluetoothStatus(adapter(data), null).text, "OFF");
        data.adapter.blocked = true;
        compare(Sidebar.bluetoothStatus(adapter(data), null).text, "BLOCKED");
        compare(Sidebar.bluetoothStatus(adapter(data, false), null).text, "DOWN");
    }

    function test_nightLight() {
        const data = Axon.fixture("nightlight");
        compare(Sidebar.nightLightState(data), "auto");
        compare(Sidebar.nightLightStatus(data), "AUTO 19:00");
        data.active = true;
        compare(Sidebar.nightLightState(data), "on");
        data.automatic = false;
        compare(Sidebar.nightLightStatus(data), "ON");
        data.active = false;
        compare(Sidebar.nightLightState(data), "off");
        compare(Sidebar.nightLightStatus(data), "OFF");
    }

    function test_mode() {
        const data = Axon.fixture("power.mode");
        compare(Sidebar.modeStatus(data), "BAL 22W");
        compare(Sidebar.modeIndex(data.mode), 1);
        data.mode = "max";
        data.actual.pl1_w = null;
        compare(Sidebar.modeStatus(data), "MAX");
        compare(Sidebar.modeIndex("lap"), 0);
        compare(Sidebar.modeStatus(null), "--");
    }

    function test_deviceShort() {
        const audio = Axon.fixture("audio");
        compare(Sidebar.deviceShort(audio.sink.description), "Speaker");
        compare(Sidebar.deviceShort(audio.sinks[1].description), "HDMI / DisplayPort 1 Output");
        compare(Sidebar.deviceShort("WH-1000XM4"), "WH-1000XM4");
        compare(Sidebar.deviceShort(undefined), "");
    }

    function test_appName() {
        compare(Sidebar.appName(["kitty", "-1", "fish", "-c", "nmtui"]), "nmtui");
        compare(Sidebar.appName([]), "");
    }

    function test_wifiRowWord() {
        const rows = Axon.fixture("network").access_points;
        compare(Sidebar.wifiRowWord(rows[0], ""), "CONNECTED");
        compare(Sidebar.wifiRowWord(rows[1], rows[1].id), "LINKING");
        compare(Sidebar.wifiRowWord(rows[1], ""), "");
        compare(Sidebar.wifiRowWord(rows[2], ""), "OPEN");
    }

    function test_deviceLineAndScanLine() {
        const data = Axon.fixture("bluetooth");
        compare(Sidebar.deviceLine(data.devices[0]), "CONNECTED · 80%");
        compare(Sidebar.deviceLine(data.devices[1]), "");
        compare(Sidebar.bluetoothScanLine(adapter(data)), "2 FOUND");
        data.adapter.discovering = true;
        compare(Sidebar.bluetoothScanLine(adapter(data)), "DISCOVERING · 2 FOUND");
        data.adapter.powered = false;
        compare(Sidebar.bluetoothScanLine(adapter(data)), "ADAPTER OFF");
        compare(Sidebar.bluetoothScanLine(adapter(data, false)), "BLUETOOTHD DOWN");
    }
}
