import QtQuick 2.15
import QtQuick.Layouts 1.15
import org.kde.plasma.core 2.0 as PlasmaCore
import org.kde.plasma.components 2.0 as PlasmaComponents
import org.kde.plasma.plasmoid 2.0

Item {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.switchWidth: 0
    Plasmoid.switchHeight: 0

    function shellQuote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }

    function getThemeColor() {
        var r = plasmoid.configuration.themeColorRole
        if (r === "highlight") return PlasmaCore.Theme.highlightColor
        if (r === "positive") return PlasmaCore.Theme.positiveTextColor
        if (r === "neutral") return PlasmaCore.Theme.neutralTextColor
        if (r === "negative") return PlasmaCore.Theme.negativeTextColor
        return PlasmaCore.Theme.textColor
    }

    ListModel { id: ifaceModel }
    TextEdit { id: clipHelper; visible: false }
    property string tipSubText: "Загрузка данных..."
    property int copiedIndex: -1
    property string copiedText: ""

    Timer {
        id: noticeTimer
        interval: 1500
        onTriggered: { root.copiedIndex = -1; root.copiedText = "" }
    }

    PlasmaCore.DataSource {
        id: executable
        engine: "executable"
        property bool busy: false
        onNewData: {
            var out = data["stdout"]
            if (out) {
                var sepIdx = out.indexOf("|")
                if (sepIdx !== -1) {
                    var rawItems = out.slice(0, sepIdx).split("@@")
                    root.tipSubText = out.slice(sepIdx + 1).trim()
                    while (ifaceModel.count > rawItems.length) ifaceModel.remove(ifaceModel.count - 1)
                    for (var i = 0; i < rawItems.length; i++) {
                        var f = rawItems[i].split(";;;")
                        var obj = { "icon": f[0] || "network-wireless", "label": f[1] || "", "rx": f[2] || "", "tx": f[3] || "", "ip": f[4] || "", "mac": f[5] || "" }
                        if (i < ifaceModel.count) ifaceModel.set(i, obj)
                        else ifaceModel.append(obj)
                    }
                }
            }
            disconnectSource(sourceName)
            busy = false
        }
        function trigger() {
            if (busy) return
            busy = true
            var script = Qt.resolvedUrl("../code/wifi_uptime.sh").toString().replace(/^file:\/\//, "")
            var cmd = shellQuote(script) + " " + shellQuote(plasmoid.configuration.extraConnections || "") + " " + shellQuote(plasmoid.configuration.showSpeed ? "true" : "false") + " " + shellQuote(plasmoid.configuration.autoDetect ? "true" : "false")
            disconnectSource(cmd)
            connectSource(cmd)
        }
        function copyToClipboard(idx, val, prefix) {
            if (!val) return
            clipHelper.text = val
            clipHelper.selectAll()
            clipHelper.copy()
            root.copiedIndex = idx
            root.copiedText = prefix + val
            noticeTimer.restart()
        }
    }

    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: executable.trigger() }

    component IfaceRow: RowLayout {
        property int idx: 0
        property var itemData: null
        property int iconPad: 4
        property bool showBadge: false
        spacing: 5

        readonly property bool isCopied: root.copiedIndex === idx
        readonly property bool hasRx: !isCopied && itemData && itemData.rx.length > 0
        readonly property bool hasTx: !isCopied && itemData && itemData.tx.length > 0

        PlasmaCore.IconItem {
            source: isCopied ? "edit-copy" : (itemData ? itemData.icon : "network-offline")
            Layout.preferredWidth: Math.max(14, plasmoid.configuration.fontSize + iconPad)
            Layout.preferredHeight: Layout.preferredWidth
        }
        PlasmaComponents.Label {
            text: isCopied ? root.copiedText : (itemData ? itemData.label : "WiFi: ...")
            font.pointSize: plasmoid.configuration.fontSize
            font.bold: plasmoid.configuration.boldText
            color: isCopied ? PlasmaCore.Theme.positiveTextColor : root.getThemeColor()
        }
        PlasmaCore.IconItem { visible: hasRx; source: "arrow-down"; Layout.preferredWidth: Math.max(12, plasmoid.configuration.fontSize + 2); Layout.preferredHeight: Layout.preferredWidth }
        PlasmaComponents.Label { visible: hasRx; text: itemData ? itemData.rx : ""; font.pointSize: plasmoid.configuration.fontSize; font.bold: plasmoid.configuration.boldText; color: root.getThemeColor() }
        PlasmaCore.IconItem { visible: hasTx; source: "arrow-up"; Layout.preferredWidth: Math.max(12, plasmoid.configuration.fontSize + 2); Layout.preferredHeight: Layout.preferredWidth }
        PlasmaComponents.Label { visible: hasTx; text: itemData ? itemData.tx : ""; font.pointSize: plasmoid.configuration.fontSize; font.bold: plasmoid.configuration.boldText; color: root.getThemeColor() }
        PlasmaComponents.Label { visible: showBadge && ifaceModel.count > 1 && !isCopied; text: "(+" + (ifaceModel.count - 1) + ")"; font.pointSize: Math.max(7, plasmoid.configuration.fontSize - 1); font.bold: true; color: PlasmaCore.Theme.highlightColor }
    }

    Plasmoid.compactRepresentation: PlasmaCore.ToolTipArea {
        Layout.minimumWidth: Math.max(plasmoid.configuration.widgetWidth, compactRow.implicitWidth + 12)
        Layout.preferredWidth: Layout.minimumWidth
        Layout.fillHeight: true
        mainText: "Активные сетевые подключения"
        subText: root.tipSubText; textFormat: Text.RichText; interactive: true

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: function(mouse) {
                if (mouse.button === Qt.MiddleButton && ifaceModel.count > 0) executable.copyToClipboard(0, ifaceModel.get(0).mac, "MAC: ")
                else ifaceModel.count > 1 ? (Plasmoid.expanded = !Plasmoid.expanded) : executable.trigger()
            }
            onDoubleClicked: function(mouse) {
                if (mouse.button === Qt.LeftButton && ifaceModel.count > 0) executable.copyToClipboard(0, ifaceModel.get(0).ip, "IP: ")
            }

            IfaceRow {
                id: compactRow
                anchors.centerIn: parent
                idx: 0
                itemData: ifaceModel.count > 0 ? ifaceModel.get(0) : null
                iconPad: 4
                showBadge: true
            }
        }
    }

    Plasmoid.fullRepresentation: Item {
        Layout.minimumWidth: Math.max(plasmoid.configuration.widgetWidth, colFull.implicitWidth + 24)
        Layout.minimumHeight: Math.max(36, colFull.implicitHeight + 16)
        implicitWidth: Layout.minimumWidth
        implicitHeight: Layout.minimumHeight

        Timer { id: hideTipTimer; interval: 350; onTriggered: tipDialog.visible = false }
        MouseArea {
            id: deskHover; anchors.fill: bgBox; hoverEnabled: true; acceptedButtons: Qt.NoButton
            onEntered: { hideTipTimer.stop(); tipDialog.visible = true }
            onExited: hideTipTimer.start()
        }
        PlasmaCore.Dialog {
            id: tipDialog; visible: false; visualParent: bgBox; location: PlasmaCore.Types.BottomEdge; type: PlasmaCore.Dialog.Tooltip
            mainItem: MouseArea {
                width: 460; height: Math.min(420, tipFlick.contentHeight + 28); hoverEnabled: true; acceptedButtons: Qt.NoButton
                onEntered: hideTipTimer.stop()
                onExited: hideTipTimer.start()
                ColumnLayout {
                    anchors.fill: parent; spacing: 4
                    PlasmaComponents.Label { text: "Активные сетевые подключения"; font.bold: true }
                    Flickable {
                        id: tipFlick; Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                        contentWidth: width; contentHeight: tipLbl.implicitHeight
                        PlasmaComponents.Label { id: tipLbl; width: tipFlick.width; text: root.tipSubText.replace(/__ACCENT__/g, PlasmaCore.Theme.highlightColor); textFormat: Text.RichText; wrapMode: Text.WordWrap }
                    }
                }
            }
        }

        Rectangle {
            id: bgBox
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: Math.max(plasmoid.configuration.widgetWidth, colFull.implicitWidth + 24)
            height: colFull.implicitHeight + 16
            radius: 12
            color: PlasmaCore.Theme.viewBackgroundColor
            border.color: PlasmaCore.Theme.textColor
            border.width: 1
            opacity: plasmoid.configuration.bgOpacity / 100.0
        }

        ColumnLayout {
            id: colFull
            anchors.centerIn: bgBox
            spacing: 4

            Repeater {
                model: ifaceModel
                delegate: MouseArea {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: rowDel.implicitWidth
                    Layout.preferredHeight: rowDel.implicitHeight
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: function(mouse) {
                        if (mouse.button === Qt.MiddleButton) executable.copyToClipboard(index, model.mac, "MAC: ")
                        else executable.trigger()
                    }
                    onDoubleClicked: function(mouse) {
                        if (mouse.button === Qt.LeftButton) executable.copyToClipboard(index, model.ip, "IP: ")
                    }

                    IfaceRow { id: rowDel; idx: index; itemData: model; iconPad: 6 }
                }
            }
        }
    }
}
