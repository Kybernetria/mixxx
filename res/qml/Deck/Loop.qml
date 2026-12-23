import ".." as Skin
import Mixxx 1.0 as Mixxx
import QtQuick 2
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Controls 2.12
import "../Theme"

Rectangle {
    id: root

    property color buttonColor: trackLoadedControl.value > 0 ? Theme.buttonActiveColor : Theme.buttonDisableColor
    required property string group

    color: Theme.deckLoopBackgroundColor

    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        color: Theme.deckLoopLabelColor
        text: "Loop"
    }
    Mixxx.ControlProxy {
        id: trackLoadedControl

        group: root.group
        key: "track_loaded"
    }
    Mixxx.ControlProxy {
        id: loopEnabled

        group: root.group
        key: "loop_enabled"
    }
    BeatSizeSpinBoxBehavior {
        id: beatloopSize

        group: root.group
        key: "beatloop_size"
        beatSizes: [
            1 / 32,
            1 / 16,
            1 / 8,
            1 / 4,
            1 / 2,
            1,
            2,
            4,
            8,
            16,
            32,
            64,
            128,
            256,
            512
        ]

        onValueChanged: {
            if (loopEnabled.value) {
                loopSizeRepeater.selectedIndex = nearestBeatSizeIndex(value);
            }
        }
    }
    Mixxx.ControlProxy {
        id: beatloopActivate

        group: root.group
        key: "beatloop_activate"
    }
    Mixxx.ControlProxy {
        id: loopHalve

        group: root.group
        key: "loop_halve"
    }
    Mixxx.ControlProxy {
        id: loopDouble

        group: root.group
        key: "loop_double"
    }
    RowLayout {
        anchors {
            left: parent.left
            leftMargin: 6
            right: parent.right
            rightMargin: 6
            top: parent.top
            topMargin: 22
        }
        Skin.ControlButton {
            id: loopInButton

            Layout.fillWidth: true
            Layout.minimumWidth: 28
            activeColor: root.buttonColor
            group: root.group
            implicitHeight: 26
            key: "loop_in"
            normalColor: root.buttonColor
            text: "In"
        }
        Skin.ControlButton {
            id: loopOutButton

            Layout.fillWidth: true
            Layout.minimumWidth: 28
            activeColor: root.buttonColor
            group: root.group
            implicitHeight: 26
            key: "loop_out"
            normalColor: root.buttonColor
            text: "Out"
        }
        Skin.ControlButton {
            id: loopRecallButton

            Layout.fillWidth: true
            Layout.minimumWidth: 40
            activeColor: root.buttonColor
            group: root.group
            implicitHeight: 26
            key: loopEnabled.value ? "loop_enabled" : "reloop_toggle"
            normalColor: root.buttonColor
            text: loopEnabled.value ? "exit" : "Recall"
            toggleable: loopEnabled.value
        }
    }
    RowLayout {
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                if (event.angleDelta.y < 0) {
                    loopSizeRepeater.adjustSelectedIndex(-1)
                } else if (event.angleDelta.y > 0) {
                    loopSizeRepeater.adjustSelectedIndex(1)
                }
            }
        }
        anchors {
            bottom: parent.bottom
            bottomMargin: 6
            left: parent.left
            leftMargin: 6
            right: parent.right
            rightMargin: 6
        }
        Skin.Button {
            id: loopSizeHalfButton

            activeColor: root.buttonColor
            implicitHeight: 28
            implicitWidth: 22

            contentItem: Item {
                anchors.fill: parent

                Shape {
                    anchors.centerIn: parent
                    antialiasing: true
                    height: 10
                    layer.enabled: true
                    layer.samples: 4
                    width: 12

                    ShapePath {
                        fillColor: root.buttonColor
                        startX: 0
                        startY: 5
                        strokeColor: 'transparent'

                        PathLine {
                            x: 12
                            y: 0
                        }
                        PathLine {
                            x: 12
                            y: 10
                        }
                        PathLine {
                            x: 0
                            y: 5
                        }
                    }
                }
            }

            MouseArea {
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                anchors.fill: parent

                onPressed: mouse => {
                    if (loopEnabled.value ^ mouse.button == Qt.RightButton) {
                        loopHalve.trigger();
                    }
                    loopSizeRepeater.adjustSelectedIndex(-1);
                }
            }
        }
        Repeater {
            id: loopSizeRepeater

            readonly property int firstIndex: Math.max(0, Math.min(values.length - valueCount,
                selectedIndex - Math.floor(valueCount / 2)))
            property int selectedIndex: 0
            readonly property int valueCount: Math.max(1, Math.min(Math.floor((root.width - 56) / 40), count))
            readonly property list<double> values: beatloopSize.beatSizes

            function adjustSelectedIndex(delta) {
                selectedIndex = Math.min(Math.max(0, selectedIndex + delta), values.length - 1);
            }

            model: 4

            Component.onCompleted: {
                const index = values.indexOf(beatloopSize.value);
                selectedIndex = index < 0 ? values.indexOf(4) : index;
            }

            Skin.Button {
                id: loopSizeOpt1Button

                readonly property double currentSize: loopSizeRepeater.values[Math.min(
                    loopSizeRepeater.firstIndex + index, loopSizeRepeater.values.length - 1)]
                required property int index

                activeColor: root.buttonColor
                highlight: currentSize == beatloopSize.value && trackLoadedControl.value > 0
                implicitHeight: 28
                implicitWidth: 33
                text: beatloopSize.formatBeatSize(currentSize)
                visible: index < loopSizeRepeater.valueCount

                onPressed: {
                    if (loopEnabled.value) {
                        beatloopSize.commitText(currentSize.toString());
                    } else {
                        sizedBeatloopActivate.trigger();
                    }
                }

                Mixxx.ControlProxy {
                    id: sizedBeatloopActivate

                    group: root.group
                    key: `beatloop_${currentSize}_activate`
                }
            }
        }
        Skin.Button {
            id: loopSizeDoubleButton

            activeColor: root.buttonColor
            implicitHeight: 28
            implicitWidth: 22

            contentItem: Item {
                anchors.fill: parent

                Shape {
                    anchors.centerIn: parent
                    antialiasing: true
                    height: 10
                    layer.enabled: true
                    layer.samples: 4
                    width: 12

                    ShapePath {
                        capStyle: ShapePath.RoundCap
                        fillColor: root.buttonColor
                        fillRule: ShapePath.WindingFill
                        startX: 0
                        startY: 0
                        strokeColor: 'transparent'

                        PathLine {
                            x: 12
                            y: 5
                        }
                        PathLine {
                            x: 0
                            y: 10
                        }
                        PathLine {
                            x: 0
                            y: 0
                        }
                    }
                }
            }

            MouseArea {
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                anchors.fill: parent

                onPressed: mouse => {
                    if (loopEnabled.value ^ mouse.button == Qt.RightButton) {
                        loopDouble.trigger();
                    }
                    loopSizeRepeater.adjustSelectedIndex(1);
                }
            }
        }
    }
}
