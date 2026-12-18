import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property string cfg_preset1Name: "Night"
    property int cfg_preset1Brightness: 0
    property int cfg_preset1Contrast: 25

    property string cfg_preset2Name: "Low"
    property int cfg_preset2Brightness: 0
    property int cfg_preset2Contrast: 50

    property string cfg_preset3Name: "Work"
    property int cfg_preset3Brightness: 0
    property int cfg_preset3Contrast: 75

    property string cfg_preset4Name: "Day"
    property int cfg_preset4Brightness: 25
    property int cfg_preset4Contrast: 75

    Kirigami.FormLayout {
        // Preset 1
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Preset 1")
        }
        QQC2.TextField {
            Kirigami.FormData.label: i18n("Name:")
            text: cfg_preset1Name
            onTextEdited: cfg_preset1Name = text
        }
        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Brightness (%):")
            from: 0; to: 100; stepSize: 5
            value: cfg_preset1Brightness
            onValueModified: cfg_preset1Brightness = value
        }
        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Contrast (%):")
            from: 0; to: 100; stepSize: 5
            value: cfg_preset1Contrast
            onValueModified: cfg_preset1Contrast = value
        }

        // Preset 2
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Preset 2")
        }
        QQC2.TextField {
            Kirigami.FormData.label: i18n("Name:")
            text: cfg_preset2Name
            onTextEdited: cfg_preset2Name = text
        }
        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Brightness (%):")
            from: 0; to: 100; stepSize: 5
            value: cfg_preset2Brightness
            onValueModified: cfg_preset2Brightness = value
        }
        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Contrast (%):")
            from: 0; to: 100; stepSize: 5
            value: cfg_preset2Contrast
            onValueModified: cfg_preset2Contrast = value
        }

        // Preset 3
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Preset 3")
        }
        QQC2.TextField {
            Kirigami.FormData.label: i18n("Name:")
            text: cfg_preset3Name
            onTextEdited: cfg_preset3Name = text
        }
        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Brightness (%):")
            from: 0; to: 100; stepSize: 5
            value: cfg_preset3Brightness
            onValueModified: cfg_preset3Brightness = value
        }
        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Contrast (%):")
            from: 0; to: 100; stepSize: 5
            value: cfg_preset3Contrast
            onValueModified: cfg_preset3Contrast = value
        }

        // Preset 4
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Preset 4")
        }
        QQC2.TextField {
            Kirigami.FormData.label: i18n("Name:")
            text: cfg_preset4Name
            onTextEdited: cfg_preset4Name = text
        }
        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Brightness (%):")
            from: 0; to: 100; stepSize: 5
            value: cfg_preset4Brightness
            onValueModified: cfg_preset4Brightness = value
        }
        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Contrast (%):")
            from: 0; to: 100; stepSize: 5
            value: cfg_preset4Contrast
            onValueModified: cfg_preset4Contrast = value
        }
    }
}
