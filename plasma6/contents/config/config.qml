import QtQuick 2.15
import org.kde.plasma.configuration 2.0

ConfigModel {
    ConfigCategory {
        name: "Сеть"
        icon: "network-wireless"
        source: "configGeneral.qml"
    }
    ConfigCategory {
        name: "Внешний вид"
        icon: "preferences-desktop-theme"
        source: "configAppearance.qml"
    }
}
