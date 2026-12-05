pragma Singleton

import QtQuick

// The options SearchWidget and ServicesConfig read, with the prefixes the clipboard suites type:
// `;` clipboard, `:` emoji, `|` glyphs, `/` action, `@` calendar and `=` math.
QtObject {
    property var options: ({
            apps: {
                terminal: "kitty"
            },
            networking: {
                userAgent: ""
            },
            search: {
                nonAppResultDelay: 30,
                engineBaseUrl: "https://www.google.com/search?q=",
                excludedSites: ["quora.com"],
                prefix: {
                    showDefaultActionsWithoutPrefix: true,
                    action: "/",
                    calendar: "@",
                    clipboard: ";",
                    emojis: ":",
                    glyphs: "|",
                    tools: ">",
                    math: "=",
                    shellCommand: "$",
                    webSearch: "?"
                }
            }
        })
}
