import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    readonly property string helperPath: Qt.resolvedUrl("../code/helper.sh").toString().replace(/^file:\/\//, "")

    // Configuration shortcuts
    readonly property int snapStep: Math.max(1, Plasmoid.configuration.snapStep || 5)
    readonly property int contrastMin: Math.max(0, Math.min(95, Plasmoid.configuration.contrastMin !== undefined ? Plasmoid.configuration.contrastMin : 25))
    readonly property bool showPresets: Plasmoid.configuration.showPresets
    readonly property bool showInputSelector: Plasmoid.configuration.showInputSelector
    readonly property bool showTickMarks: Plasmoid.configuration.showTickMarks
    readonly property bool showNudgeButtons: Plasmoid.configuration.showNudgeButtons
    readonly property string wheelAction: Plasmoid.configuration.wheelAction || "brightness"

    readonly property var presets: [
        {
            name: Plasmoid.configuration.preset1Name,
            brightness: Plasmoid.configuration.preset1Brightness,
            contrast: Plasmoid.configuration.preset1Contrast
        },
        {
            name: Plasmoid.configuration.preset2Name,
            brightness: Plasmoid.configuration.preset2Brightness,
            contrast: Plasmoid.configuration.preset2Contrast
        },
        {
            name: Plasmoid.configuration.preset3Name,
            brightness: Plasmoid.configuration.preset3Brightness,
            contrast: Plasmoid.configuration.preset3Contrast
        },
        {
            name: Plasmoid.configuration.preset4Name,
            brightness: Plasmoid.configuration.preset4Brightness,
            contrast: Plasmoid.configuration.preset4Contrast
        }
    ]

    property bool loading: false
    property bool busy: false
    property bool syncAll: Plasmoid.configuration.syncAllByDefault
    property string statusText: i18n("Ready")
    property bool statusIsError: false
    property int wheelAccumulator: 0

    // Pending set operations keyed by display id: { "1": { b: 50, c: 70, i: "11" }, ... }
    property var pendingSets: ({})
    property var commandQueue: []
    property var activeCmd: null

    // Map of displayId -> array of { code: "11", label: "HDMI-1" }
    property var monitorInputsMap: ({})

    ListModel {
        id: monitorsModel
    }

    toolTipMainText: i18n("Dell Monitor Control")
    toolTipSubText: {
        if (monitorsModel.count === 0) {
            return i18n("Click to detect monitors")
        }
        let lines = []
        for (let i = 0; i < monitorsModel.count; i++) {
            const m = monitorsModel.get(i)
            const inputLabel = findInputLabel(m.displayId, m.inputCode)
            let line = m.modelName + ": B " + m.brightness + "% · C " + m.contrast + "%"
            if (inputLabel.length > 0) {
                line += " · " + inputLabel
            }
            lines.push(line)
        }
        if (wheelAction !== "none") {
            lines.push(i18n("Scroll: %1 (±%2%) · Middle-click: %3 ↔ %4",
                wheelAction, snapStep, presets[0].name, presets[3].name))
        }
        return lines.join("\n")
    }

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'"
    }

    function parseInputsSpec(spec) {
        const result = []
        if (!spec || spec.length === 0) {
            return result
        }
        const pairs = spec.split(",")
        for (let i = 0; i < pairs.length; i++) {
            const colon = pairs[i].indexOf(":")
            if (colon > 0) {
                result.push({
                    code: pairs[i].slice(0, colon).trim().toLowerCase(),
                    label: pairs[i].slice(colon + 1).trim()
                })
            }
        }
        return result
    }

    function findInputLabel(displayId, inputCode) {
        const list = monitorInputsMap[String(displayId)] || []
        const target = String(inputCode || "").toLowerCase()
        for (let i = 0; i < list.length; i++) {
            if (list[i].code === target) {
                return list[i].label
            }
        }
        return target ? ("0x" + target) : ""
    }

    function isPresetActive(preset) {
        if (monitorsModel.count === 0) {
            return false
        }
        for (let i = 0; i < monitorsModel.count; i++) {
            const m = monitorsModel.get(i)
            if (m.brightness !== preset.brightness || m.contrast !== preset.contrast) {
                return false
            }
        }
        return true
    }

    function runDetect() {
        if (busy) {
            return
        }
        loading = true
        busy = true
        statusIsError = false
        statusText = i18n("Detecting monitors…")
        const cmd = "bash " + shellQuote(helperPath) + " detect"
        activeCmd = { type: "detect", command: cmd }
        executable.connectSource(cmd)
    }

    function enqueueSet(displayId, brightness, contrast, inputCode) {
        const key = String(displayId)
        const existing = pendingSets[key] || { b: null, c: null, i: null }
        if (brightness !== null && brightness !== undefined) {
            existing.b = Math.max(0, Math.min(100, Math.round(brightness)))
        }
        if (contrast !== null && contrast !== undefined) {
            existing.c = Math.max(0, Math.min(100, Math.round(contrast)))
        }
        if (inputCode !== null && inputCode !== undefined && String(inputCode).length > 0) {
            existing.i = String(inputCode).toLowerCase()
        }
        const nextPending = Object.assign({}, pendingSets)
        nextPending[key] = existing
        pendingSets = nextPending
        debounceTimer.restart()
    }

    function flushPendingSets() {
        const ids = Object.keys(pendingSets)
        for (let i = 0; i < ids.length; i++) {
            const id = ids[i]
            const entry = pendingSets[id]
            const bArg = (entry.b !== null && entry.b !== undefined) ? String(entry.b) : "-"
            const cArg = (entry.c !== null && entry.c !== undefined) ? String(entry.c) : "-"
            const iArg = (entry.i !== null && entry.i !== undefined) ? String(entry.i) : "-"
            if (bArg === "-" && cArg === "-" && iArg === "-") {
                continue
            }
            const cmd = "bash " + shellQuote(helperPath) + " set "
                + shellQuote(id) + " "
                + shellQuote(bArg) + " "
                + shellQuote(cArg) + " "
                + shellQuote(iArg)

            let newQueue = commandQueue.filter(item => !(item.type === "set" && item.displayId === id))
            newQueue.push({
                type: "set",
                displayId: id,
                command: cmd
            })
            commandQueue = newQueue
        }
        pendingSets = ({})
        processNextCommand()
    }

    function processNextCommand() {
        if (busy || commandQueue.length === 0) {
            return
        }
        const next = commandQueue[0]
        commandQueue = commandQueue.slice(1)
        busy = true
        activeCmd = next
        statusIsError = false
        statusText = i18n("Updating Display %1…", next.displayId)
        executable.connectSource(next.command)
    }

    function applySliderChange(sourceIndex, field, newValue) {
        const minVal = (field === "contrast") ? contrastMin : 0
        const v = Math.max(minVal, Math.min(100, Math.round(newValue)))
        if (syncAll) {
            for (let i = 0; i < monitorsModel.count; i++) {
                monitorsModel.setProperty(i, field, v)
                const id = monitorsModel.get(i).displayId
                enqueueSet(id, field === "brightness" ? v : null, field === "contrast" ? v : null, null)
            }
        } else if (sourceIndex >= 0 && sourceIndex < monitorsModel.count) {
            monitorsModel.setProperty(sourceIndex, field, v)
            const id = monitorsModel.get(sourceIndex).displayId
            enqueueSet(id, field === "brightness" ? v : null, field === "contrast" ? v : null, null)
        }
    }

    function applyPreset(preset) {
        if (monitorsModel.count === 0) {
            return
        }
        const targetB = Math.max(0, Math.min(100, preset.brightness))
        const targetC = Math.max(contrastMin, Math.min(100, preset.contrast))
        for (let i = 0; i < monitorsModel.count; i++) {
            monitorsModel.setProperty(i, "brightness", targetB)
            monitorsModel.setProperty(i, "contrast", targetC)
            const id = monitorsModel.get(i).displayId
            enqueueSet(id, targetB, targetC, null)
        }
        statusIsError = false
        statusText = i18n("Preset: %1 (%2% / %3%)", preset.name, targetB, targetC)
    }

    function toggleFavoritePreset() {
        if (monitorsModel.count === 0) {
            runDetect()
            return
        }
        const target = isPresetActive(presets[0]) ? presets[3] : presets[0]
        applyPreset(target)
    }

    function applyInputChange(index, inputCode) {
        if (index < 0 || index >= monitorsModel.count) {
            return
        }
        monitorsModel.setProperty(index, "inputCode", inputCode)
        const id = monitorsModel.get(index).displayId
        enqueueSet(id, null, null, inputCode)
    }

    function stepAllMonitors(field, direction) {
        if (monitorsModel.count === 0) {
            return
        }
        const minVal = (field === "contrast") ? contrastMin : 0
        for (let i = 0; i < monitorsModel.count; i++) {
            const current = monitorsModel.get(i)[field]
            const snapped = (snapStep > 1) ? Math.round(current / snapStep) * snapStep : current
            let next
            if (direction > 0) {
                next = (snapped > current) ? snapped : snapped + snapStep
            } else {
                next = (snapped < current) ? snapped : snapped - snapStep
            }
            next = Math.max(minVal, Math.min(100, next))
            monitorsModel.setProperty(i, field, next)
            const id = monitorsModel.get(i).displayId
            enqueueSet(id, field === "brightness" ? next : null, field === "contrast" ? next : null, null)
        }
    }

    Timer {
        id: debounceTimer
        interval: 180
        repeat: false
        onTriggered: root.flushPendingSets()
    }

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []

        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)

            const stdout = (data["stdout"] || "").trim()
            const stderr = (data["stderr"] || "").trim()
            const exitCode = data["exit code"]
            const finished = root.activeCmd

            root.activeCmd = null
            root.busy = false

            if (finished && finished.type === "detect") {
                root.loading = false
                if (exitCode !== 0 && stdout.length === 0) {
                    root.statusIsError = true
                    root.statusText = stderr || i18n("Failed to detect monitors")
                } else {
                    const nextInputsMap = {}
                    monitorsModel.clear()
                    if (stdout.length > 0) {
                        const lines = stdout.split("\n")
                        for (let i = 0; i < lines.length; i++) {
                            const parts = lines[i].split("\t")
                            if (parts.length >= 4) {
                                const dId = parts[0]
                                const mName = parts[1]
                                const bVal = parseInt(parts[2], 10)
                                const cVal = parseInt(parts[3], 10)
                                const inpCode = (parts.length >= 5) ? parts[4].trim().toLowerCase() : ""
                                const inpSpec = (parts.length >= 6) ? parts[5].trim() : ""
                                nextInputsMap[dId] = root.parseInputsSpec(inpSpec)
                                monitorsModel.append({
                                    displayId: dId,
                                    modelName: mName,
                                    brightness: isNaN(bVal) ? 0 : bVal,
                                    contrast: isNaN(cVal) ? 50 : cVal,
                                    inputCode: inpCode
                                })
                            }
                        }
                    }
                    root.monitorInputsMap = nextInputsMap
                    if (monitorsModel.count === 0) {
                        root.statusIsError = true
                        root.statusText = i18n("No DDC/CI monitors detected")
                    } else {
                        root.statusIsError = false
                        root.statusText = i18np("%1 monitor ready", "%1 monitors ready", monitorsModel.count)
                    }
                }
            } else if (finished && finished.type === "set") {
                if (exitCode !== 0) {
                    root.statusIsError = true
                    root.statusText = stderr || i18n("Failed to update Display %1", finished.displayId)
                } else {
                    root.statusIsError = false
                    root.statusText = i18n("Updated Display %1", finished.displayId)
                }
            }

            if (root.commandQueue.length > 0) {
                root.processNextCommand()
            }
        }
    }

    onExpandedChanged: {
        if (expanded && !busy && Object.keys(pendingSets).length === 0) {
            runDetect()
        }
    }

    Component.onCompleted: {
        runDetect()
    }

    compactRepresentation: Item {
        id: compactRoot

        implicitWidth: Kirigami.Units.iconSizes.medium
        implicitHeight: Kirigami.Units.iconSizes.medium

        Kirigami.Icon {
            anchors.fill: parent
            anchors.margins: 2
            source: Plasmoid.icon || "video-display-brightness"
            active: compactMouse.containsMouse
        }

        MouseArea {
            id: compactMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton

            onClicked: function(mouse) {
                if (mouse.button === Qt.MiddleButton) {
                    root.toggleFavoritePreset()
                } else {
                    root.expanded = !root.expanded
                }
            }

            onWheel: function(wheel) {
                if (root.wheelAction === "none") {
                    return
                }
                const delta = wheel.angleDelta.y
                if (delta === 0) {
                    return
                }
                root.wheelAccumulator += delta
                if (Math.abs(root.wheelAccumulator) >= 120) {
                    const dir = root.wheelAccumulator > 0 ? 1 : -1
                    root.wheelAccumulator = 0
                    root.stepAllMonitors(root.wheelAction, dir)
                }
            }
        }
    }

    fullRepresentation: Item {
        id: fullRoot

        readonly property int targetWidth: Kirigami.Units.gridUnit * 21
        readonly property int targetHeight: Math.max(
            Kirigami.Units.gridUnit * 9,
            contentCol.implicitHeight + Kirigami.Units.largeSpacing * 2
        )

        implicitWidth: targetWidth
        implicitHeight: targetHeight
        Layout.preferredWidth: targetWidth
        Layout.minimumWidth: Kirigami.Units.gridUnit * 19
        Layout.maximumWidth: Kirigami.Units.gridUnit * 28
        Layout.preferredHeight: targetHeight
        Layout.minimumHeight: targetHeight
        Layout.maximumHeight: targetHeight

        ColumnLayout {
            id: contentCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.mediumSpacing

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                Kirigami.Icon {
                    source: "video-display-brightness"
                    Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                    Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                }

                Kirigami.Heading {
                    text: i18n("Dell Monitors")
                    level: 4
                    Layout.fillWidth: true
                }

                PlasmaComponents3.ToolButton {
                    visible: monitorsModel.count > 1
                    icon.name: root.syncAll ? "link" : "link-off"
                    checkable: true
                    checked: root.syncAll
                    onToggled: root.syncAll = checked

                    PlasmaComponents3.ToolTip.text: root.syncAll
                        ? i18n("Synced: sliders update all monitors")
                        : i18n("Independent: sliders update one monitor")
                    PlasmaComponents3.ToolTip.visible: hovered
                    PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                }

                PlasmaComponents3.ToolButton {
                    icon.name: "view-refresh"
                    enabled: !root.busy
                    onClicked: root.runDetect()

                    PlasmaComponents3.ToolTip.text: i18n("Refresh monitors")
                    PlasmaComponents3.ToolTip.visible: hovered
                    PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                }

                PlasmaComponents3.ToolButton {
                    icon.name: "configure"
                    onClicked: {
                        const action = Plasmoid.internalAction("configure")
                        if (action) {
                            action.trigger()
                        }
                    }

                    PlasmaComponents3.ToolTip.text: i18n("Configure widget & presets")
                    PlasmaComponents3.ToolTip.visible: hovered
                    PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                }
            }

            // Quick presets bar
            RowLayout {
                visible: root.showPresets && monitorsModel.count > 0
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                Repeater {
                    model: root.presets
                    delegate: PlasmaComponents3.Button {
                        required property var modelData
                        readonly property bool active: root.isPresetActive(modelData)

                        Layout.fillWidth: true
                        text: modelData.name
                        checked: active
                        highlighted: active
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        onClicked: root.applyPreset(modelData)

                        PlasmaComponents3.ToolTip.text: i18n("Brightness %1% · Contrast %2%",
                            modelData.brightness, modelData.contrast)
                        PlasmaComponents3.ToolTip.visible: hovered
                        PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                    }
                }
            }

            // Empty / loading state
            ColumnLayout {
                visible: monitorsModel.count === 0
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.largeSpacing
                Layout.bottomMargin: Kirigami.Units.largeSpacing
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.BusyIndicator {
                    visible: root.loading
                    running: root.loading
                    Layout.alignment: Qt.AlignHCenter
                }

                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    opacity: 0.75
                    wrapMode: Text.WordWrap
                    text: root.loading
                        ? i18n("Detecting monitors…")
                        : i18n("No monitors found. Click refresh to try again.")
                }
            }

            // Per-monitor cards
            Repeater {
                model: monitorsModel

                delegate: Rectangle {
                    id: card
                    required property int index
                    required property string displayId
                    required property string modelName
                    required property int brightness
                    required property int contrast
                    required property string inputCode

                    readonly property var inputsList: root.monitorInputsMap[displayId] || []

                    Layout.fillWidth: true
                    implicitHeight: cardCol.implicitHeight + Kirigami.Units.largeSpacing * 2
                    radius: Kirigami.Units.cornerRadius
                    color: Kirigami.Theme.backgroundColor
                    border.width: 1
                    border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.14)

                    ColumnLayout {
                        id: cardCol
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.largeSpacing
                        spacing: Kirigami.Units.smallSpacing

                        // Card header
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.smallSpacing

                            Kirigami.Icon {
                                source: "video-display"
                                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                                Layout.preferredHeight: Kirigami.Units.iconSizes.small
                                opacity: 0.85
                            }

                            PlasmaComponents3.Label {
                                text: card.modelName
                                font.bold: true
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Rectangle {
                                implicitWidth: badgeLabel.implicitWidth + 10
                                implicitHeight: badgeLabel.implicitHeight + 4
                                radius: 4
                                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)

                                PlasmaComponents3.Label {
                                    id: badgeLabel
                                    anchors.centerIn: parent
                                    text: "#" + card.displayId
                                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                                    opacity: 0.75
                                }
                            }
                        }

                        // Brightness sticky slider
                        StickySlider {
                            Layout.fillWidth: true
                            labelText: i18n("Brightness")
                            iconName: "video-display-brightness"
                            value: card.brightness
                            minAllowed: 0
                            stepSize: root.snapStep
                            showTicks: root.showTickMarks
                            showNudgeButtons: root.showNudgeButtons
                            onUserMoved: function(newValue) {
                                root.applySliderChange(card.index, "brightness", newValue)
                            }
                        }

                        // Contrast sticky slider (limited to hardware minimum, still shows lower values)
                        StickySlider {
                            Layout.fillWidth: true
                            labelText: i18n("Contrast")
                            iconName: "contrast"
                            value: card.contrast
                            minAllowed: root.contrastMin
                            stepSize: root.snapStep
                            showTicks: root.showTickMarks
                            showNudgeButtons: root.showNudgeButtons
                            onUserMoved: function(newValue) {
                                root.applySliderChange(card.index, "contrast", newValue)
                            }
                        }

                        // Input source selector
                        RowLayout {
                            visible: root.showInputSelector && card.inputsList.length > 0
                            Layout.fillWidth: true
                            Layout.topMargin: 2
                            spacing: Kirigami.Units.smallSpacing

                            Kirigami.Icon {
                                source: "video-television"
                                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                                Layout.preferredHeight: Kirigami.Units.iconSizes.small
                                opacity: 0.75
                            }

                            PlasmaComponents3.Label {
                                text: i18n("Input")
                                font.pointSize: Kirigami.Theme.smallFont.pointSize
                                opacity: 0.8
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            PlasmaComponents3.ComboBox {
                                Layout.preferredWidth: Kirigami.Units.gridUnit * 8
                                model: card.inputsList
                                textRole: "label"
                                valueRole: "code"
                                currentIndex: {
                                    const code = card.inputCode.toLowerCase()
                                    for (let i = 0; i < card.inputsList.length; i++) {
                                        if (card.inputsList[i].code === code) {
                                            return i
                                        }
                                    }
                                    return -1
                                }
                                onActivated: function(idx) {
                                    if (idx >= 0 && idx < card.inputsList.length) {
                                        root.applyInputChange(card.index, card.inputsList[idx].code)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Status footer
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.BusyIndicator {
                    visible: root.busy
                    running: root.busy
                    Layout.preferredWidth: Kirigami.Units.iconSizes.small
                    Layout.preferredHeight: Kirigami.Units.iconSizes.small
                }

                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    text: root.statusText
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    color: root.statusIsError ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.disabledTextColor
                    elide: Text.ElideRight
                }

                PlasmaComponents3.Label {
                    text: i18n("Snap %1%", root.snapStep)
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    color: Kirigami.Theme.disabledTextColor
                    opacity: 0.85
                }
            }
        }
    }
}
