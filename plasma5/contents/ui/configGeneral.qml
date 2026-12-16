import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import Qt.labs.platform 1.1

ColumnLayout {
    id: configPage
    property string cfg_extraConnections: plasmoid.configuration.extraConnections
    property alias cfg_showSpeed: speedCheck.checked
    property alias cfg_autoDetect: autoCheck.checked

    ListModel { id: connectionsModel }

    function updateSelectedString() {
        var selected = []
        for (var i = 0; i < connectionsModel.count; i++) {
            var item = connectionsModel.get(i)
            if (item.checked) selected.push(item.name)
        }
        cfg_extraConnections = selected.join(";")
    }

    function loadConnections() {
        var xhr = new XMLHttpRequest()
        xhr.open("GET", StandardPaths.writableLocation(StandardPaths.RuntimeLocation) + "/wifi_uptime/conns.txt", false)
        xhr.send()
        if (xhr.status === 200 || xhr.status === 0) {
            var text = xhr.responseText.trim()
            if (text.length > 0) {
                var saved = cfg_extraConnections ? cfg_extraConnections.split(";") : []
                var lines = text.split("\n")
                for (var i = 0; i < lines.length; i++) {
                    var parts = lines[i].split("|")
                    if (parts[0].length > 0) {
                        connectionsModel.append({
                            "name": parts[0],
                            "ctype": parts[1] || "",
                            "checked": (saved.indexOf(parts[0]) !== -1)
                        })
                    }
                }
            }
        }
    }

    Component.onCompleted: loadConnections()

    CheckBox {
        id: speedCheck
        text: "Показывать текущую скорость приема и отдачи (↓ / ↑)"
    }

    CheckBox {
        id: autoCheck
        text: "Автоматически отображать все активные соединения (VPN, LAN, модемы)"
    }

    Label {
        text: "Ручной выбор соединений (если авторежим отключен):"
        font.bold: true
        Layout.topMargin: 8
        opacity: autoCheck.checked ? 0.5 : 1.0
    }

    ColumnLayout {
        Layout.fillWidth: true
        enabled: !autoCheck.checked
        Repeater {
            model: connectionsModel
            delegate: CheckBox {
                text: model.name + " (" + model.ctype + ")"
                checked: model.checked
                onToggled: {
                    connectionsModel.setProperty(index, "checked", checked)
                    configPage.updateSelectedString()
                }
            }
        }
    }

    Item { Layout.fillHeight: true }
}
