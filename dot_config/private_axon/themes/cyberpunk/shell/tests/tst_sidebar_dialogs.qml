import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import qs.lib.axon
import qs.lib.config
import qs.lib.shell
import qs.lib.theme
import qs.themes.cyberpunk.shell.sidebar
import "cyberpunk.js" as Cyberpunk

// The cyberpunk Wi-Fi and Bluetooth dialogs over FakeAxon, fed `network` and `bluetooth` frames shaped as
// axon's goldens (tools/test/fixtures): the base sidebar's dialog suite
// (surfaces/sidebar_right/tests/tst_sidebar_right_dialogs.qml) run on the override, which keeps its names. Carries ii's tst_network_views and tst_bluetooth_views: rows in axon's
// order, a row that changes and moves shows its new data, a typed password or PIN stays with its row
// through other rows' moves, a prompt that closes cannot act, and the dialogs' buttons.
TestCase {
    id: tc
    name: "CyberpunkSidebarDialogs"
    visible: true
    when: windowShown
    width: 400
    height: 600

    Component {
        id: wifiComponent
        WifiDialog {
            width: 400
            height: 600
            show: true
        }
    }

    Component {
        id: bluetoothComponent
        BluetoothDialog {
            width: 400
            height: 600
            show: true
        }
    }

    property double rev: 0

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Axon.replayLast = true;
        Axon.calls = [];
        Axon.up = true;
        Axon.instance = "one";
        Quickshell.detached = [];
        Popups.open("sidebar_right");
    }

    function cleanup() {
        Popups.close(Popups.current);
    }

    function frame(topic, data, status, error, source) {
        tc.rev += 1;
        Axon.send({
            t: "snapshot",
            topic: topic,
            rev: tc.rev,
            status: status ?? "ok",
            source: source ?? "live",
            observed_at: 1792922458200,
            error: error ?? null,
            ops: [],
            data: data
        });
    }

    function sent() {
        return Axon.calls.map(call => call.method + " " + JSON.stringify(call.args));
    }

    function launched() {
        return Quickshell.detached.map(argv => argv.slice(5));
    }

    // The list's delegate at `index`, once the list made it: ListView applies a model's moves at its next
    // layout, so it lays out first.
    function delegateAt(list, index) {
        list.forceLayout();
        tryVerify(() => list.count > index && list.itemAtIndex(index) !== null, 1000, "a delegate at " + index);
        return list.itemAtIndex(index);
    }

    function compareDelegateIds(list, ids) {
        for (let i = 0; i < ids.length; i++)
            compare(delegateAt(list, i).modelData.id, ids[i], "delegate " + i);
    }

    // network

    function ap(overrides) {
        return Object.assign({
            id: "ssid:48656d6d61",
            rev: 12,
            ssid: "Hemma",
            bssid: "A4:2B:B0:11:22:34",
            strength: 62,
            frequency_mhz: 2437,
            security: "wpa2",
            secure: true,
            active: false,
            saved: true
        }, overrides ?? {});
    }

    function hemma5(overrides) {
        return ap(Object.assign({
            id: "ssid:48656d6d615f3547",
            rev: 31,
            ssid: "Hemma_5G",
            bssid: "A4:2B:B0:11:22:33",
            strength: 82,
            frequency_mhz: 5180,
            active: true
        }, overrides ?? {}));
    }

    function granne(overrides) {
        return ap(Object.assign({
            id: "ssid:4772616e6e652d47756573",
            rev: 3,
            ssid: "Granne-Gues",
            bssid: "3C:84:6A:9A:BC:DE",
            strength: 24,
            frequency_mhz: 2462,
            security: "open",
            secure: false,
            saved: false
        }, overrides ?? {}));
    }

    function networkData(overrides, wifi, rows) {
        const data = Axon.fixture("network");
        Object.assign(data.wifi, {
            ssid: "Hemma",
            ap_id: "ssid:48656d6d61",
            strength: 62
        }, wifi ?? {});
        data.access_points = rows ?? [ap({
                rev: 13,
                active: true
            })];
        return Object.assign(data, overrides ?? {});
    }

    function askingHemma(id, reason) {
        return {
            secret_request: {
                id: id ?? "r9",
                ap_id: "ssid:48656d6d61",
                ssid: "Hemma",
                reason: reason ?? "new",
                expires_at: 1792922580000
            }
        };
    }

    function wifi() {
        const dialog = createTemporaryObject(wifiComponent, tc);
        return {
            dialog,
            list: findChild(dialog, "networks")
        };
    }

    // Joining a network changes its row and moves it to the top: the delegate shows the new row.
    function test_joinedRowThatMovesShowsItsNewData() {
        frame("network", networkData({}, {}, [ap({
                rev: 13,
                active: true
            }), granne()]));
        const {
            list
        } = wifi();
        compare(delegateAt(list, 1).modelData.active, false);
        frame("network", networkData({}, {}, [granne({
                rev: 4,
                active: true
            }), ap({
                rev: 14
            })]));
        const joined = delegateAt(list, 0);
        compare(joined.modelData.id, "ssid:4772616e6e652d47756573");
        compare(joined.modelData.active, true);
        compare(findChild(joined, "state").name, "check");
        compare(delegateAt(list, 1).modelData.active, false);
    }

    function test_passwordFieldSurvivesOtherRowUpdates() {
        frame("network", networkData({}, askingHemma(), [hemma5(), ap(), granne()]));
        const {
            list
        } = wifi();
        const prompting = delegateAt(list, 1);
        compare(prompting.modelData.id, "ssid:48656d6d61");
        const field = findChild(prompting, "password");
        compare(findChild(prompting, "passwordPrompt").visible, true);
        field.forceActiveFocus();
        field.text = "hunter2";
        verify(field.activeFocus);
        frame("network", networkData({}, askingHemma(), [hemma5({
                rev: 32,
                strength: 84
            }), ap(), granne()]));
        verify(delegateAt(list, 1) === prompting, "Hemma keeps its delegate after an in-place change");
        compare(delegateAt(list, 0).modelData.strength, 84);
        compare(field.text, "hunter2");
        verify(field.activeFocus);
        frame("network", networkData({}, askingHemma(), [hemma5({
                rev: 32,
                strength: 84
            }), granne({
                rev: 4,
                strength: 90
            }), ap()]));
        compare(delegateAt(list, 1).modelData.strength, 90);
        verify(delegateAt(list, 2) === prompting, "Hemma keeps its delegate when another row moves");
        compare(field.text, "hunter2");
        verify(field.activeFocus);
        frame("network", networkData({}, askingHemma(), [granne({
                rev: 5,
                strength: 90,
                active: true
            }), hemma5({
                rev: 33,
                strength: 84,
                active: false
            }), ap()]));
        compare(delegateAt(list, 0).modelData.active, true);
        verify(delegateAt(list, 2) === prompting, "Hemma keeps its delegate when a row moves to the top");
        compare(field.text, "hunter2");
        verify(field.activeFocus);
        compare(Axon.calls.length, 0);
    }

    // The row above changes in place while the rows below reorder: each delegate keeps its own row, and
    // Return answers Hemma's request with the typed value.
    function test_swapWithInPlaceAbove() {
        frame("network", networkData({}, askingHemma(), [hemma5(), ap(), granne()]));
        const {
            list
        } = wifi();
        const above = delegateAt(list, 0);
        const prompting = delegateAt(list, 1);
        const below = delegateAt(list, 2);
        const field = findChild(prompting, "password");
        field.forceActiveFocus();
        field.text = "hunter2";
        frame("network", networkData({}, askingHemma(), [hemma5({
                rev: 32,
                strength: 84
            }), granne({
                rev: 4,
                strength: 90
            }), ap()]));
        compareDelegateIds(list, ["ssid:48656d6d615f3547", "ssid:4772616e6e652d47756573", "ssid:48656d6d61"]);
        verify(delegateAt(list, 0) === above);
        verify(delegateAt(list, 1) === below);
        verify(delegateAt(list, 2) === prompting);
        compare(field.text, "hunter2");
        verify(field.activeFocus);
        keyClick("x");
        keyClick(Qt.Key_Return);
        compare(sent(), ['network.submit_secret {"request":"r9","password":"hunter2x"}']);
    }

    function test_addAndRemoveWithReorder() {
        const gamla = ap({
            id: "ssid:47616d6c61",
            rev: 8,
            ssid: "Gamla",
            bssid: "10:20:30:40:50:61",
            strength: 10
        });
        frame("network", networkData({}, askingHemma(), [hemma5(), ap(), granne(), gamla]));
        const {
            list
        } = wifi();
        const above = delegateAt(list, 0);
        const prompting = delegateAt(list, 1);
        const rising = delegateAt(list, 2);
        const field = findChild(prompting, "password");
        field.forceActiveFocus();
        field.text = "hunter2";
        const kafe = ap({
            id: "ssid:4b616665",
            rev: 7,
            ssid: "Kafe",
            bssid: "10:20:30:40:50:60",
            strength: 95
        });
        frame("network", networkData({}, askingHemma(), [hemma5({
                rev: 32,
                strength: 84
            }), kafe, granne({
                rev: 4,
                strength: 90
            }), ap()]));
        compareDelegateIds(list, ["ssid:48656d6d615f3547", "ssid:4b616665", "ssid:4772616e6e652d47756573", "ssid:48656d6d61"]);
        compare(list.count, 4);
        verify(delegateAt(list, 0) === above);
        verify(delegateAt(list, 2) === rising);
        verify(delegateAt(list, 3) === prompting);
        compare(field.text, "hunter2");
        verify(field.activeFocus);
    }

    // Hemma's own row changes and NetworkManager asks again under a new request id: the text stays and
    // Return answers the new request.
    function test_ownRowChangeKeepsTypedValue() {
        frame("network", networkData({}, askingHemma(), [hemma5(), ap(), granne()]));
        const {
            list
        } = wifi();
        const prompting = delegateAt(list, 1);
        const field = findChild(prompting, "password");
        field.forceActiveFocus();
        field.text = "hunter2";
        frame("network", networkData({}, askingHemma(), [hemma5(), ap({
                rev: 13,
                strength: 64
            }), granne()]));
        verify(delegateAt(list, 1) === prompting);
        compare(prompting.modelData.strength, 64);
        compare(field.text, "hunter2");
        frame("network", networkData({}, askingHemma("r10", "wrong_password"), [hemma5(), ap({
                rev: 14,
                strength: 70
            }), granne()]));
        compare(prompting.modelData.strength, 70);
        compare(field.text, "hunter2");
        verify(field.activeFocus);
        keyClick(Qt.Key_Return);
        compare(sent(), ['network.submit_secret {"request":"r10","password":"hunter2"}']);
    }

    // A field whose prompt closed cannot act: Return and Cancel send nothing and warn; the closing prompt
    // cleared the field and took its focus.
    function test_hiddenFieldCannotSubmit() {
        frame("network", networkData({}, askingHemma(), [hemma5(), ap(), granne()]));
        const {
            list
        } = wifi();
        const row = delegateAt(list, 1);
        const field = findChild(row, "password");
        field.forceActiveFocus();
        field.text = "hunter2";
        frame("network", networkData({}, {}, [hemma5(), ap(), granne()]));
        compare(findChild(row, "passwordPrompt").visible, false);
        compare(field.text, "");
        compare(field.activeFocus, false);
        field.text = "hunter2";
        ignoreWarning(/WifiDialog: password for ssid:48656d6d61 not sent: its prompt is not open/);
        field.accepted();
        ignoreWarning(/WifiDialog: cancel for ssid:48656d6d61 not sent: its prompt is not open/);
        findChild(row, "cancel").clicked(Qt.LeftButton);
        compare(Axon.calls.length, 0);
    }

    function test_noMethodCallOnLoad() {
        frame("network", networkData({}, askingHemma("r1")));
        frame("bluetooth", bluetoothData({
            pairing: pairing("confirm", "AC:80:0A:12:34:56")
        }));
        const {
            list
        } = wifi();
        const bt = createTemporaryObject(bluetoothComponent, tc);
        compare(delegateAt(list, 0).modelData.id, "ssid:48656d6d61");
        compare(delegateAt(findChild(bt, "devices"), 0).modelData.id, "AC:80:0A:12:34:56");
        compare(Axon.calls.length, 0);
        compare(Quickshell.detached, []);
    }

    function test_lastErrorLineShown() {
        frame("network", networkData());
        const {
            dialog
        } = wifi();
        const line = findChild(dialog, "lastError");
        compare(line.visible, false);
        frame("network", networkData({}, {
            last_error: {
                ap_id: "ssid:48656d6d61",
                ssid: "Hemma",
                code: "wrong_password",
                message: "Secrets were required, but not provided",
                at: 1792922470000
            }
        }));
        compare(line.visible, true);
        compare(line.text, "Hemma: Wrong password");
        compare(line.elide, Text.ElideRight);
        frame("network", networkData());
        compare(line.visible, false);
    }

    function test_itemPromptFollowsPasswordApId() {
        frame("network", networkData());
        const {
            list
        } = wifi();
        const row = delegateAt(list, 0);
        compare(findChild(row, "passwordPrompt").visible, false);
        frame("network", networkData({}, askingHemma("r2", "wrong_password")));
        compare(findChild(row, "passwordPrompt").visible, true);
        compare(row.active, true);
        findChild(row, "cancel").clicked(Qt.LeftButton);
        compare(sent(), ['network.cancel_secret {"request":"r2"}']);
    }

    function test_itemConnectingSymbol() {
        frame("network", networkData({}, {
            connecting: {
                ap_id: "ssid:48656d6d61",
                ssid: "Hemma",
                since: 1792922455000
            }
        }, [ap()]));
        const {
            list
        } = wifi();
        compare(findChild(delegateAt(list, 0), "state").name, "settings_ethernet");
        frame("network", networkData({}, {}, [ap()]));
        compare(findChild(delegateAt(list, 0), "state").name, "lock");
    }

    // The portal button shows on the active row while NetworkManager reports a portal, and opens it.
    function test_itemPortalButton() {
        frame("network", networkData());
        const {
            list
        } = wifi();
        const portal = findChild(delegateAt(list, 0), "portal");
        compare(portal.visible, false);
        frame("network", networkData({
            connectivity: "portal",
            portal_url: "http://portal.example/login"
        }));
        compare(portal.visible, true);
        portal.clicked(Qt.LeftButton);
        compare(launched(), [["xdg-open", "http://portal.example/login"]]);
        compare(Popups.current, "");
        compare(Axon.calls.length, 0);
    }

    // Details starts the network app for the connection there is: wired, else Wi-Fi.
    function test_openDetailsLaunchesByConnection() {
        frame("network", networkData());
        const {
            dialog
        } = wifi();
        findChild(dialog, "details").clicked(Qt.LeftButton);
        frame("network", networkData({
            ethernet: {
                present: true,
                connected: true,
                name: "Wired"
            }
        }));
        findChild(dialog, "details").clicked(Qt.LeftButton);
        compare(launched(), [Array.from(Config.options.apps.network), Array.from(Config.options.apps.networkEthernet)]);
        compare(Popups.current, "");
        compare(Axon.calls.length, 0);
    }

    function test_scanningShowsProgress() {
        frame("network", networkData());
        const {
            dialog
        } = wifi();
        compare(findChild(dialog, "scanning").visible, false);
        frame("network", networkData({}, {
            scanning: true
        }));
        compare(findChild(dialog, "scanning").visible, true);
    }

    // bluetooth

    function headphones(overrides) {
        return Object.assign({
            id: "AC:80:0A:12:34:56",
            rev: 12,
            name: "WH-1000XM4",
            icon: "audio-headset",
            paired: true,
            trusted: true,
            connected: true,
            busy: null,
            battery_percent: 80
        }, overrides ?? {});
    }

    function stranger(overrides) {
        return Object.assign({
            id: "F4:73:35:AB:CD:EF",
            rev: 2,
            name: "F4-73-35-AB-CD-EF",
            icon: "",
            paired: false,
            trusted: false,
            connected: false,
            busy: null,
            battery_percent: null
        }, overrides ?? {});
    }

    function buds(overrides) {
        return headphones(Object.assign({
            id: "11:22:33:44:55:66",
            rev: 30,
            name: "Buds",
            icon: "audio-headphones",
            connected: false
        }, overrides ?? {}));
    }

    function phone(overrides) {
        return stranger(Object.assign({
            id: "02:C1:2F:00:00:02",
            rev: 40,
            name: "Phone",
            icon: "phone"
        }, overrides ?? {}));
    }

    function speaker(overrides) {
        return stranger(Object.assign({
            id: "AA:BB:CC:00:00:03",
            rev: 50,
            name: "Speaker",
            icon: "audio-card"
        }, overrides ?? {}));
    }

    function bluetoothData(overrides, adapter, rows) {
        const data = Axon.fixture("bluetooth");
        Object.assign(data.adapter, adapter ?? {});
        data.devices = rows ?? [headphones(), stranger()];
        const connected = data.devices.filter(row => row.connected);
        data.connected_count = connected.length;
        data.first_connected_name = connected.length > 0 ? connected[0].name : null;
        return Object.assign(data, overrides ?? {});
    }

    function pairing(kind, deviceId, overrides) {
        return Object.assign({
            id: "p3",
            device_id: deviceId,
            device_name: "WH-1000XM4",
            kind: kind,
            passkey: kind === "confirm" || kind === "display_passkey" ? "482913" : null,
            expires_at: 1792922520000
        }, overrides ?? {});
    }

    function askingPhone(id) {
        return {
            pairing: pairing("request_pin", "02:C1:2F:00:00:02", {
                id: id ?? "p12",
                device_name: "Phone"
            })
        };
    }

    function bluetooth() {
        const dialog = createTemporaryObject(bluetoothComponent, tc);
        return {
            dialog,
            list: findChild(dialog, "devices")
        };
    }

    // axon sorts the rows; the dialog lists them in the topic's order.
    function test_dialogListsTopicOrder() {
        frame("bluetooth", bluetoothData({}, {}, [stranger({
                rev: 5
            }), headphones({
                rev: 15
            })]));
        const {
            list
        } = bluetooth();
        compareDelegateIds(list, ["F4:73:35:AB:CD:EF", "AC:80:0A:12:34:56"]);
    }

    function test_rowThatChangesAndMovesShowsItsNewData() {
        frame("bluetooth", bluetoothData({}, {}, [buds(), phone({
                rev: 41,
                busy: "pairing"
            })]));
        const {
            list
        } = bluetooth();
        compare(delegateAt(list, 1).modelData.busy, "pairing");
        frame("bluetooth", bluetoothData({}, {}, [phone({
                rev: 42,
                paired: true,
                trusted: true,
                connected: true
            }), buds()]));
        const moved = delegateAt(list, 0);
        compare(moved.modelData.id, "02:C1:2F:00:00:02");
        compare(moved.modelData.connected, true);
        compare(moved.modelData.busy, null);
        const button = findChild(moved, "connect");
        compare(button.text, "Disconnect");
        compare(button.enabled, true);
        compare(delegateAt(list, 1).modelData.id, "11:22:33:44:55:66");
    }

    function test_pinFieldSurvivesOtherRowUpdates() {
        frame("bluetooth", bluetoothData(askingPhone(), {}, [buds(), phone({
                rev: 41,
                busy: "pairing"
            }), speaker()]));
        const {
            list
        } = bluetooth();
        const prompting = delegateAt(list, 1);
        const field = findChild(prompting, "pairingValue");
        compare(field.visible, true);
        field.forceActiveFocus();
        field.text = "12";
        frame("bluetooth", bluetoothData(askingPhone(), {}, [buds({
                rev: 31,
                battery_percent: 79
            }), phone({
                rev: 41,
                busy: "pairing"
            }), speaker()]));
        verify(delegateAt(list, 1) === prompting);
        compare(delegateAt(list, 0).modelData.battery_percent, 79);
        compare(field.text, "12");
        verify(field.activeFocus);
        frame("bluetooth", bluetoothData(askingPhone(), {}, [speaker({
                rev: 51,
                paired: true,
                connected: true
            }), buds({
                rev: 31,
                battery_percent: 79
            }), phone({
                rev: 41,
                busy: "pairing"
            })]));
        compare(delegateAt(list, 0).modelData.connected, true);
        verify(delegateAt(list, 2) === prompting);
        compare(field.text, "12");
        verify(field.activeFocus);
        compare(Axon.calls.length, 0);
    }

    function test_bluetoothSwapWithInPlaceAbove() {
        frame("bluetooth", bluetoothData(askingPhone(), {}, [buds(), phone({
                rev: 41,
                busy: "pairing"
            }), speaker()]));
        const {
            list
        } = bluetooth();
        const above = delegateAt(list, 0);
        const prompting = delegateAt(list, 1);
        const below = delegateAt(list, 2);
        const field = findChild(prompting, "pairingValue");
        field.forceActiveFocus();
        field.text = "12";
        frame("bluetooth", bluetoothData(askingPhone(), {}, [buds({
                rev: 31,
                battery_percent: 79
            }), speaker({
                rev: 51,
                paired: true
            }), phone({
                rev: 41,
                busy: "pairing"
            })]));
        compareDelegateIds(list, ["11:22:33:44:55:66", "AA:BB:CC:00:00:03", "02:C1:2F:00:00:02"]);
        verify(delegateAt(list, 0) === above);
        verify(delegateAt(list, 1) === below);
        verify(delegateAt(list, 2) === prompting);
        compare(field.text, "12");
        verify(field.activeFocus);
        keyClick("3");
        keyClick(Qt.Key_Return);
        compare(sent(), ['bluetooth.pair_reply {"request":"p12","accept":true,"pin":"123"}']);
    }

    function test_bluetoothAddAndRemoveWithReorder() {
        frame("bluetooth", bluetoothData(askingPhone(), {}, [buds(), phone({
                rev: 41,
                busy: "pairing"
            }), speaker(), stranger()]));
        const {
            list
        } = bluetooth();
        const above = delegateAt(list, 0);
        const prompting = delegateAt(list, 1);
        const rising = delegateAt(list, 2);
        const field = findChild(prompting, "pairingValue");
        field.forceActiveFocus();
        field.text = "12";
        frame("bluetooth", bluetoothData(askingPhone(), {}, [buds({
                rev: 31,
                battery_percent: 79
            }), headphones(), speaker({
                rev: 51,
                paired: true
            }), phone({
                rev: 41,
                busy: "pairing"
            })]));
        compareDelegateIds(list, ["11:22:33:44:55:66", "AC:80:0A:12:34:56", "AA:BB:CC:00:00:03", "02:C1:2F:00:00:02"]);
        verify(delegateAt(list, 0) === above);
        verify(delegateAt(list, 2) === rising);
        verify(delegateAt(list, 3) === prompting);
        compare(field.text, "12");
        verify(field.activeFocus);
    }

    function test_bluetoothOwnRowChangeKeepsTypedValue() {
        frame("bluetooth", bluetoothData(askingPhone(), {}, [buds(), phone({
                rev: 41,
                busy: "pairing"
            })]));
        const {
            list
        } = bluetooth();
        const prompting = delegateAt(list, 1);
        const field = findChild(prompting, "pairingValue");
        field.forceActiveFocus();
        field.text = "12";
        frame("bluetooth", bluetoothData(askingPhone("p13"), {}, [buds(), phone({
                rev: 42,
                busy: "pairing",
                name: "Phone 2"
            })]));
        verify(delegateAt(list, 1) === prompting);
        compare(prompting.modelData.name, "Phone 2");
        compare(field.text, "12");
        verify(field.activeFocus);
        keyClick(Qt.Key_Return);
        compare(sent(), ['bluetooth.pair_reply {"request":"p13","accept":true,"pin":"12"}']);
    }

    function test_bluetoothHiddenFieldCannotSubmit() {
        frame("bluetooth", bluetoothData(askingPhone(), {}, [buds(), phone({
                rev: 41,
                busy: "pairing"
            })]));
        const {
            list
        } = bluetooth();
        const row = delegateAt(list, 1);
        const field = findChild(row, "pairingValue");
        compare(findChild(row, "pairingPrompt").visible, true);
        field.forceActiveFocus();
        field.text = "12";
        frame("bluetooth", bluetoothData({}, {}, [buds(), phone()]));
        compare(findChild(row, "pairingPrompt").visible, false);
        compare(field.text, "");
        compare(field.activeFocus, false);
        field.text = "12";
        for (let i = 0; i < 3; i++)
            ignoreWarning(/BluetoothDialog: pairing reply for 02:C1:2F:00:00:02 not sent: its prompt is not open/);
        field.accepted();
        findChild(row, "accept").clicked(Qt.LeftButton);
        findChild(row, "reject").clicked(Qt.LeftButton);
        compare(Axon.calls.length, 0);
    }

    function test_discoveringShowsProgress() {
        frame("bluetooth", bluetoothData());
        const {
            dialog
        } = bluetooth();
        const progress = findChild(dialog, "discovering");
        compare(progress.visible, false);
        frame("bluetooth", bluetoothData({}, {
            discovering: true
        }));
        compare(progress.visible, true);
        frame("bluetooth", bluetoothData());
        compare(progress.visible, false);
    }

    function test_promptShownForItsDevice() {
        frame("bluetooth", bluetoothData());
        const {
            list
        } = bluetooth();
        const mine = delegateAt(list, 0);
        const other = delegateAt(list, 1);
        compare(findChild(mine, "pairingPrompt").visible, false);
        frame("bluetooth", bluetoothData({
            pairing: pairing("confirm", "AC:80:0A:12:34:56")
        }));
        compare(findChild(mine, "pairingPrompt").visible, true);
        verify(findChild(mine, "pairingText").text.indexOf("482913") >= 0);
        compare(findChild(mine, "pairingValue").visible, false);
        compare(findChild(other, "pairingPrompt").visible, false);
        frame("bluetooth", bluetoothData());
        compare(findChild(mine, "pairingPrompt").visible, false);
    }

    function test_promptAcceptAndReject() {
        frame("bluetooth", bluetoothData({
            pairing: pairing("confirm", "AC:80:0A:12:34:56")
        }));
        const row = delegateAt(bluetooth().list, 0);
        findChild(row, "accept").clicked(Qt.LeftButton);
        findChild(row, "reject").clicked(Qt.LeftButton);
        compare(sent(), ['bluetooth.pair_reply {"request":"p3","accept":true}', 'bluetooth.pair_reply {"request":"p3","accept":false}']);
    }

    function test_pinFieldForRequestPin() {
        frame("bluetooth", bluetoothData({
            pairing: pairing("request_pin", "AC:80:0A:12:34:56", {
                id: "p7"
            })
        }));
        const row = delegateAt(bluetooth().list, 0);
        const field = findChild(row, "pairingValue");
        compare(field.visible, true);
        field.text = "0000";
        findChild(row, "accept").clicked(Qt.LeftButton);
        compare(sent(), ['bluetooth.pair_reply {"request":"p7","accept":true,"pin":"0000"}']);
        compare(field.text, "", "the PIN does not stay in the field");
        frame("bluetooth", bluetoothData({
            pairing: pairing("request_passkey", "AC:80:0A:12:34:56", {
                id: "p8"
            })
        }));
        compare(field.visible, true);
        frame("bluetooth", bluetoothData({
            pairing: pairing("authorize", "AC:80:0A:12:34:56", {
                id: "p9"
            })
        }));
        compare(field.visible, false);
    }

    function test_acceptDisabledOnInvalidValue() {
        frame("bluetooth", bluetoothData({
            pairing: pairing("request_passkey", "AC:80:0A:12:34:56", {
                id: "p10"
            })
        }));
        const row = delegateAt(bluetooth().list, 0);
        const field = findChild(row, "pairingValue");
        const accept = findChild(row, "accept");
        field.text = "";
        compare(accept.enabled, false, "empty");
        compare(findChild(row, "reject").enabled, true);
        field.accepted();
        field.text = "12a";
        compare(accept.enabled, false, "not digits");
        field.accepted();
        compare(Axon.calls.length, 0);
        field.text = "482913";
        compare(accept.enabled, true, "six digits");
        field.accepted();
        compare(sent(), ['bluetooth.pair_reply {"request":"p10","accept":true,"passkey":482913}']);
        frame("bluetooth", bluetoothData({
            pairing: pairing("confirm", "AC:80:0A:12:34:56", {
                id: "p11"
            })
        }));
        compare(field.visible, false);
        compare(accept.enabled, true, "a confirm takes no value");
    }

    function test_bluetoothLastErrorLineShown() {
        frame("bluetooth", bluetoothData());
        const {
            dialog
        } = bluetooth();
        const line = findChild(dialog, "lastError");
        compare(line.visible, false);
        const cases = [["rejected", "WH-1000XM4: Pairing was rejected"], ["auth_failed", "WH-1000XM4: Authentication failed"], ["timeout", "WH-1000XM4: Timed out"], ["failed", "WH-1000XM4: Could not connect"]];
        for (const [code, text] of cases) {
            frame("bluetooth", bluetoothData({
                last_error: {
                    device_id: "AC:80:0A:12:34:56",
                    code: code,
                    message: "org.bluez.Error.Failed: a BlueZ message",
                    at: 1792922470000
                }
            }));
            compare(line.visible, true, code);
            compare(line.text, text, code);
        }
        frame("bluetooth", bluetoothData());
        compare(line.visible, false);
    }

    // Connect or Disconnect and Forget send the row's id, and are disabled while axon works on the device.
    function test_buttonsCallServiceWithId() {
        frame("bluetooth", bluetoothData());
        const list = bluetooth().list;
        const mine = delegateAt(list, 0);
        const other = delegateAt(list, 1);
        compare(findChild(other, "forget").visible, false);
        findChild(other, "connect").clicked(Qt.LeftButton);
        findChild(mine, "connect").clicked(Qt.LeftButton);
        findChild(mine, "forget").clicked(Qt.LeftButton);
        compare(sent(), ['bluetooth.connect {"device":"F4:73:35:AB:CD:EF"}', 'bluetooth.disconnect {"device":"AC:80:0A:12:34:56"}', 'bluetooth.forget {"device":"AC:80:0A:12:34:56"}']);
        compare(findChild(mine, "connect").enabled, true);
        frame("bluetooth", bluetoothData({}, {}, [headphones({
                rev: 16,
                busy: "disconnecting"
            }), stranger()]));
        compare(findChild(delegateAt(list, 0), "connect").enabled, false);
        compare(findChild(delegateAt(list, 0), "forget").enabled, false);
    }

    function test_detailsLaunchesAppsBluetooth() {
        frame("bluetooth", bluetoothData());
        findChild(bluetooth().dialog, "details").clicked(Qt.LeftButton);
        compare(launched(), [Array.from(Config.options.apps.bluetooth)]);
        compare(Popups.current, "");
        compare(Axon.calls.length, 0);
    }
}
