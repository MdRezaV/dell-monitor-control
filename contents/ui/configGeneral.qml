import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property int cfg_snapStep: 5
    property int cfg_contrastMin: 25
    property bool cfg_syncAllByDefault: false
    property bool cfg_showPresets: true
    property bool cfg_showInputSelector: true
    property bool cfg_showTickMarks: true
    property bool cfg_showNudgeButtons: true
    property string cfg_wheelAction: "brightness"

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: snapCombo
            Kirigami.FormData.label: i18n("Slider snap step:")
            model: [
                { text: i18n("1% (smooth)"), value: 1 },
                { text: i18n("5% (sticky — 65, 70, 75…)"), value: 5 },
                { text: i18n("10% (coarse)"), value: 10 }
            ]
            textRole: "text"
            valueRole: "value"
            currentIndex: {
                for (let i = 0; i < model.length; i++) {
                    if (model[i].value === cfg_snapStep) return i
                }
                return 1
            }
            onActivated: cfg_snapStep = model[currentIndex].value
        }

        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Minimum contrast (%):")
            from: 0
            to: 95
            stepSize: 5
            value: cfg_contrastMin
            onValueModified: cfg_contrastMin = value
        }

        QQC2.ComboBox {
            id: wheelCombo
            Kirigami.FormData.label: i18n("Panel scroll wheel:")
            model: [
                { text: i18n("Adjust brightness (all monitors)"), value: "brightness" },
                { text: i18n("Adjust contrast (all monitors)"), value: "contrast" },
                { text: i18n("Disabled"), value: "none" }
            ]
            textRole: "text"
            valueRole: "value"
            currentIndex: {
                for (let i = 0; i < model.length; i++) {
                    if (model[i].value === cfg_wheelAction) return i
                }
                return 0
            }
            onActivated: cfg_wheelAction = model[currentIndex].value
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Display Options")
        }

        QQC2.CheckBox {
            text: i18n("Sync all monitors by default")
            checked: cfg_syncAllByDefault
            onToggled: cfg_syncAllByDefault = checked
        }

        QQC2.CheckBox {
            text: i18n("Show quick presets bar")
            checked: cfg_showPresets
            onToggled: cfg_showPresets = checked
        }

        QQC2.CheckBox {
            text: i18n("Show input source selector")
            checked: cfg_showInputSelector
            onToggled: cfg_showInputSelector = checked
        }

        QQC2.CheckBox {
            text: i18n("Show sticky tick marks under sliders")
            checked: cfg_showTickMarks
            onToggled: cfg_showTickMarks = checked
        }

        QQC2.CheckBox {
            text: i18n("Show − / + nudge buttons")
            checked: cfg_showNudgeButtons
            onToggled: cfg_showNudgeButtons = checked
        }
    }
}
