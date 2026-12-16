import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

ColumnLayout {
    id: appearancePage
    property alias cfg_fontSize: sizeSpin.value
    property alias cfg_boldText: boldCheck.checked
    property alias cfg_widgetWidth: widthSpin.value
    property alias cfg_bgOpacity: opacitySpin.value
    property string cfg_themeColorRole: plasmoid.configuration.themeColorRole

    readonly property var roles: ["text", "highlight", "positive", "neutral", "negative"]

    RowLayout {
        Label { text: "Минимальная ширина виджета (px):" }
        SpinBox { id: widthSpin; from: 150; to: 1920; stepSize: 10 }
    }
    RowLayout {
        Label { text: "Размер шрифта (pt):" }
        SpinBox { id: sizeSpin; from: 7; to: 24 }
    }
    CheckBox { id: boldCheck; text: "Полужирный шрифт" }
    RowLayout {
        Label { text: "Непрозрачность подложки (0% - 100%):" }
        SpinBox { id: opacitySpin; from: 0; to: 100; stepSize: 5 }
    }
    RowLayout {
        Label { text: "Цвет текста из темы KDE:" }
        ComboBox {
            id: colorCombo
            model: ["Стандартный (textColor)", "Акцентный (highlightColor)", "Зеленый (positiveTextColor)", "Желтый (neutralTextColor)", "Красный (negativeTextColor)"]
            Component.onCompleted: {
                var idx = appearancePage.roles.indexOf(cfg_themeColorRole)
                currentIndex = (idx >= 0) ? idx : 0
            }
            onActivated: cfg_themeColorRole = appearancePage.roles[index]
        }
    }
    Item { Layout.fillHeight: true }
}
