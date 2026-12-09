import QtQuick
import QtTest
import Quickshell.Io
import qs.lib.theme
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit
import "cyberpunk.js" as Cyberpunk

// lib/ui's controls under the cyberpunk skin (Skin.qml): a TextButton draws the cut plate with the
// variant's fill and edge and spaced capitals, a caller's own colour stays the caller's, keyboard focus
// draws cyan brackets, a Label takes the theme's face and second ink, and without the skin every control
// draws as lib/ui's own again.
TestCase {
    id: tc
    name: "CyberpunkSkin"
    visible: true
    when: windowShown
    width: 400
    height: 300

    Component {
        id: textButtonComponent
        TextButton {
            text: "Add calendar"
        }
    }

    Component {
        id: chipComponent
        EventChip {
            width: 160
            height: 40
            row: ({
                    id: "1:1",
                    title: "Invented standup",
                    source: "feed",
                    feed: "work",
                    start_at: Date.now() + 3600000,
                    end_at: Date.now() + 7200000,
                    all_day: false,
                    done_at: null
                })
        }
    }

    Component {
        id: rowComponent
        CalendarRow {
            width: 300
            row: ({
                    id: "u1:0",
                    title: "Invented: renew the passport",
                    source: "local",
                    feed: null,
                    start_at: null,
                    end_at: null,
                    all_day: false,
                    done_at: null,
                    reminder: false
                })
        }
    }

    Component {
        id: headingComponent
        Heading {
            width: 300
            level: "group"
            text: "Wed, 09/12, Today"
        }
    }

    Component {
        id: labelComponent
        Label {
            text: "Clock format"
        }
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
    }

    function test_theSkinIsLoaded() {
        verify(Skin.controls !== null);
        verify(Skin.controls.textButton !== undefined);
    }

    function test_aTextButtonDrawsTheCutPlate() {
        const button = createTemporaryObject(textButtonComponent, tc, {
            variant: "secondary"
        });
        waitForRendering(button);
        const plate = findChild(button, "plate");
        verify(plate !== null);
        compare(plate.cut, 8);
        compare(plate.fill, Neon.void1);
        compare(plate.border, Neon.line);
        compare(button.font.capitalization, Font.AllUppercase);
        compare(button.ink, Neon.red);
        verify(button.implicitWidth > button.font.letterSpacing * button.text.length);
    }

    function test_aCallersColourStaysTheCallers() {
        const button = createTemporaryObject(textButtonComponent, tc, {
            colour: "#123456"
        });
        compare(findChild(button, "plate").fill, Qt.color("#123456"));
    }

    function test_keyboardFocusDrawsCyanBrackets() {
        const first = createTemporaryObject(textButtonComponent, tc);
        const button = createTemporaryObject(textButtonComponent, tc, {
            y: 50
        });
        // The skin's ring, beside its plate; lib/ui's own stays hidden under the skin.
        const ring = findChild(findChild(button, "plate").parent, "focusRing");
        verify(ring !== null);
        verify(!ring.visible);
        first.forceActiveFocus();
        keyClick(Qt.Key_Tab);
        tryCompare(button, "activeFocus", true);
        tryCompare(ring, "visible", true);
        compare(ring.colour, Neon.cy);
    }

    function test_aLabelTakesTheThemeFace() {
        const label = createTemporaryObject(labelComponent, tc);
        compare(label.font.family, Type.ui);
        compare(label.color, Neon.ink2);
        const title = createTemporaryObject(labelComponent, tc, {
            role: "title"
        });
        compare(title.font.family, Type.deco);
    }

    // A caption is the board's .lbl in ink: Orbitron, small, tracked, upper case, the third ink.
    function test_aCaptionIsTheBoardsLabel() {
        const caption = createTemporaryObject(labelComponent, tc, {
            role: "caption"
        });
        compare(caption.font.family, Type.deco);
        compare(caption.font.pixelSize, 10);
        compare(caption.font.capitalization, Font.AllUppercase);
        verify(caption.font.letterSpacing > 0);
        compare(caption.color, Neon.ink3);
    }

    // An event is a dark plate tinted with its feed's colour, edged in it at half strength, cut at the
    // bottom right, with the colour's bar down its left and its words in ink; my own events are cyan,
    // a past one the third ink, and Next up takes the objective's yellow edge.
    function test_anEventChipIsATintedPlateWithAnEdgeBar() {
        const chip = createTemporaryObject(chipComponent, tc, {
            feed: {
                id: "work",
                label: "Invented work",
                slot: 0
            }
        });
        waitForRendering(chip);
        compare(chip.markColor, Theme.colors.tertiary);
        compare(chip.textColor, Neon.ink);
        const plate = findChild(chip, "plate");
        verify(plate !== null);
        compare(plate.cut, 6);
        compare(plate.fill, Theme.mix(Theme.colors.tertiary, Neon.void1, 0.14));
        compare(plate.border, Theme.mix(Theme.colors.tertiary, Neon.void1, 0.5));
        const bar = chip.children[chip.children.length - 1].item.children[0];
        compare(bar.width, 3);
        compare(bar.height, chip.height);
        compare(bar.color, Theme.colors.tertiary);

        const own = createTemporaryObject(chipComponent, tc, {
            y: 50
        });
        compare(own.markColor, Neon.cy);
        own.next = true;
        compare(findChild(own, "plate").border, Neon.yel);
        own.now = own.row.end_at + 1;
        compare(own.markColor, Neon.ink3);
        compare(own.textColor, Neon.ink3);
    }

    // An agenda or undated row is its own plate in the second line with the event's bar: cyan for my own.
    function test_aCalendarRowHasTheEventBar() {
        const row = createTemporaryObject(rowComponent, tc);
        waitForRendering(row);
        const plate = findChild(row.titleButton, "plate");
        verify(plate !== null);
        compare(plate.cut, 6);
        compare(plate.border, Neon.line2);
        const bar = row.children[row.children.length - 1].item.children[0];
        compare(bar.width, 3);
        compare(bar.height, row.height);
        compare(bar.color, Neon.cy);
        row.next = true;
        compare(plate.border, Neon.yel);
    }

    function descendants(item) {
        let found = [];
        for (const child of item.children)
            found = found.concat([child], descendants(child));
        return found;
    }

    // A time (an agenda row's, a week's hour) is the board's mono at 13 px.
    function test_aTimeIsTheMono() {
        const time = createTemporaryObject(labelComponent, tc, {
            role: "time",
            text: "09:00 - 09:15"
        });
        compare(time.font.family, Type.mono);
        compare(time.font.pixelSize, 13);
    }

    // A month chip shows its title alone, centred in its height; a week chip keeps its title at the top.
    function test_aMonthChipShowsNoStartTime() {
        const chip = createTemporaryObject(chipComponent, tc, {
            variant: "month",
            height: 26
        });
        waitForRendering(chip);
        const shown = descendants(chip).filter(child => child.text !== undefined && child.visible && child.text !== "");
        compare(shown.map(child => child.text), ["Invented standup"]);
        compare(shown[0].verticalAlignment, Text.AlignVCenter);
        const week = createTemporaryObject(chipComponent, tc, {
            y: 50
        });
        const title = descendants(week).find(child => child.text === "Invented standup");
        compare(title.verticalAlignment, Text.AlignTop);
    }

    // My own row's tick is the board's square box: edged in the third ink, cyan once done.
    function test_myRowsTickIsTheSquareBox() {
        const row = createTemporaryObject(rowComponent, tc);
        waitForRendering(row);
        const box = findChild(row, "tickBox");
        verify(box !== null);
        compare(box.width, box.height);
        compare(box.radius, 0);
        compare(box.border.color, Neon.ink3);
        compare(box.color, Qt.rgba(0, 0, 0, 0));
        const done = createTemporaryObject(rowComponent, tc, {
            y: 50,
            row: Object.assign({}, row.row, {
                done_at: Date.now()
            })
        });
        compare(findChild(done, "tickBox").color, Neon.cy);
    }

    // An agenda's day is a group heading: the board's red Orbitron with the quiet rule after it.
    function test_aDayHeadingIsTheBoardsRedHeading() {
        const heading = createTemporaryObject(headingComponent, tc);
        const text = findChild(heading, "headingText");
        compare(text.font.family, Type.deco);
        compare(text.font.capitalization, Font.AllUppercase);
        compare(text.color, Neon.red);
        compare(text.font.pixelSize, 12);
    }
}
