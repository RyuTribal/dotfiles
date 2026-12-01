import QtQuick

Item {
    property string text: ""
    property string icon
    property int value: 0
    property int stepSize: 1
    property int from: 0
    property int to: 100

    signal valueModified
}
