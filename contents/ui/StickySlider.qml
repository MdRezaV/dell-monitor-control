import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

ColumnLayout {
    id: control

    property string labelText: ""
    property string iconName: ""
    property int value: 50
    property int minAllowed: 0
    property int stepSize: 5
    property bool showTicks: true
    property bool showNudgeButtons: true

    readonly property bool belowHardwareMin: value < minAllowed

    signal userMoved(int newValue)

    spacing: 2

    function clampAndSnap(val) {
        const clamped = Math.max(minAllowed, Math.min(100, val))
        if (stepSize <= 1) {
            return Math.round(clamped)
        }
        const snapped = Math.round(clamped / stepSize) * stepSize
        return Math.max(minAllowed, Math.min(100, snapped))
    }

    function nudge(direction) {
        let next
        if (stepSize > 1) {
            const snapped = Math.round(value / stepSize) * stepSize
            if (direction > 0) {
                next = (snapped > value) ? snapped : snapped + stepSize
            } else {
                next = (snapped < value) ? snapped : snapped - stepSize
            }
        } else {
            next = value + direction
        }
        next = Math.max(minAllowed, Math.min(100, next))
        if (next !== value) {
            userMoved(next)
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Icon {
            visible: control.iconName.length > 0
            source: control.iconName
            Layout.preferredWidth: Kirigami.Units.iconSizes.small
            Layout.preferredHeight: Kirigami.Units.iconSizes.small
            opacity: 0.8
        }

        PlasmaComponents3.Label {
            text: control.labelText
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            opacity: 0.85
            Layout.fillWidth: true
        }

        PlasmaComponents3.Label {
            visible: control.belowHardwareMin
            text: i18n("(below %1%)", control.minAllowed)
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            color: Kirigami.Theme.neutralTextColor
            opacity: 0.9
        }

        PlasmaComponents3.Label {
            text: control.value + "%"
            font.bold: true
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            font.features: ({ "tnum": 1 })
            color: control.belowHardwareMin ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.textColor
            horizontalAlignment: Text.AlignRight
            Layout.preferredWidth: Kirigami.Units.gridUnit * 2.5

            PlasmaComponents3.ToolTip.text: i18n("Hardware reported %1%, which is below the %2% slider limit", control.value, control.minAllowed)
            PlasmaComponents3.ToolTip.visible: control.belowHardwareMin && belowHover.hovered
            HoverHandler {
                id: belowHover
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 4

        PlasmaComponents3.ToolButton {
            visible: control.showNudgeButtons
            text: "−"
            Layout.preferredWidth: Kirigami.Units.gridUnit * 1.4
            Layout.preferredHeight: Kirigami.Units.gridUnit * 1.4
            enabled: control.value > control.minAllowed
            onClicked: control.nudge(-1)
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Item {
                Layout.fillWidth: true
                implicitHeight: slider.implicitHeight

                PlasmaComponents3.Slider {
                    id: slider
                    anchors.fill: parent
                    from: 0
                    to: 100
                    stepSize: control.stepSize
                    snapMode: control.stepSize > 1 ? PlasmaComponents3.Slider.SnapAlways : PlasmaComponents3.Slider.NoSnap
                    value: control.value

                    onMoved: {
                        const clamped = control.clampAndSnap(value)
                        if (value !== clamped) {
                            value = clamped
                        }
                        control.userMoved(clamped)
                    }
                }

                // Visual shaded zone indicating hardware-limited region [0 .. minAllowed]
                Item {
                    visible: control.minAllowed > 0
                    x: slider.leftPadding + (slider.handle ? slider.handle.width / 2 : 8)
                    y: slider.height / 2 - 4
                    width: Math.max(0, (slider.width - slider.leftPadding - slider.rightPadding - (slider.handle ? slider.handle.width : 16)) * (control.minAllowed / 100))
                    height: 8

                    Rectangle {
                        anchors.fill: parent
                        radius: 2
                        color: Kirigami.Theme.negativeTextColor
                        opacity: 0.16
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.topMargin: -3
                        anchors.bottomMargin: -3
                        width: 2
                        radius: 1
                        color: Kirigami.Theme.negativeTextColor
                        opacity: 0.55
                    }
                }
            }

            // Visual tick marks so sticky landing points are clear
            Item {
                visible: control.showTicks && control.stepSize >= 5
                Layout.fillWidth: true
                Layout.leftMargin: slider.leftPadding + (slider.handle ? slider.handle.width / 2 : 8)
                Layout.rightMargin: slider.rightPadding + (slider.handle ? slider.handle.width / 2 : 8)
                implicitHeight: 6

                Repeater {
                    model: Math.floor(100 / control.stepSize) + 1
                    delegate: Rectangle {
                        required property int index
                        readonly property int pct: index * control.stepSize
                        readonly property bool major: (pct % 25 === 0)
                        readonly property bool restricted: pct < control.minAllowed
                        x: Math.round((pct / 100) * parent.width - width / 2)
                        anchors.top: parent.top
                        width: major ? 2 : 1
                        height: major ? 6 : 3
                        radius: 1
                        color: restricted ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
                        opacity: restricted ? 0.25 : (major ? 0.42 : 0.16)
                    }
                }
            }
        }

        PlasmaComponents3.ToolButton {
            visible: control.showNudgeButtons
            text: "+"
            Layout.preferredWidth: Kirigami.Units.gridUnit * 1.4
            Layout.preferredHeight: Kirigami.Units.gridUnit * 1.4
            enabled: control.value < 100
            onClicked: control.nudge(1)
        }
    }
}
