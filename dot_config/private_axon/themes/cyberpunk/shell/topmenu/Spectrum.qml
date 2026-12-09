pragma ComponentBehavior: Bound

import QtQuick
import qs.themes.cyberpunk.shell.kit

// The cava spectrum (Media board .spec): columns 7 px wide, 2 px apart, of 4 px cells 2 px apart, as
// many columns as the width holds. Each column is a band of media.spectrum's bins, averaged and raised
// to the power 0.6 as the base card's ring does, so quiet passages still move; its top lit cell is
// cyan, the rest the mid cyan, the unlit ones the low cyan. While not `live` the columns rest flat.
Canvas {
    id: root

    property var bins: []
    property bool live: true
    property real maxValue: 1000
    readonly property int columns: Math.max(0, Math.floor((width + 2) / 9))
    readonly property int cells: Math.max(1, Math.floor((height + 2) / 6))

    // Each column's level, 0 to 1.
    function levels() {
        const count = bins.length;
        return Array.from({
            length: columns
        }, (_, column) => {
            if (!live || count === 0)
                return 0;
            const from = Math.floor(column * count / columns);
            const to = Math.max(from + 1, Math.floor((column + 1) * count / columns));
            let sum = 0;
            for (let at = from; at < to; at++)
                sum += bins[Math.min(count - 1, at)];
            return Math.pow(Math.max(0, Math.min(1, sum / (to - from) / maxValue)), 0.6);
        });
    }

    // A colour as Canvas reads it: rgba() keeps the alpha a colour's #aarrggbb name would lose.
    function css(colour) {
        return `rgba(${Math.round(colour.r * 255)}, ${Math.round(colour.g * 255)}, ${Math.round(colour.b * 255)}, ${colour.a})`;
    }

    onBinsChanged: requestPaint()
    onLiveChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        const all = levels();
        const [top, body, off] = [css(Neon.cy), css(Neon.cyMid), css(Neon.cyOff)];
        for (let column = 0; column < all.length; column++) {
            const lit = Math.round(all[column] * cells);
            for (let cell = 0; cell < cells; cell++) {
                ctx.fillStyle = cell >= lit ? off : cell === lit - 1 ? top : body;
                ctx.fillRect(column * 9, height - (cell + 1) * 6 + 2, 7, 4);
            }
        }
    }
}
