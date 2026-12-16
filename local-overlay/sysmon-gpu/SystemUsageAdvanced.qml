import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../"
import "../../reusables"

Item {
    id: root

    property string safeActiveEdge: typeof activeEdge !== "undefined" ? activeEdge : "left"

    function s(val) {
        return typeof scaleFunc === "function" ? scaleFunc(val) : val;
    }

    property real baseW: s(360)
    property real baseL: s(250)

    property real preferredWidth: (root.safeActiveEdge === "bottom" || root.safeActiveEdge === "top") ? baseL + 80 : baseW
    property real preferredExtraLength: (root.safeActiveEdge === "bottom" || root.safeActiveEdge === "top") ? baseW : baseL

    property real counterRotation: {
        if (root.safeActiveEdge === "right") return 180;
        if (root.safeActiveEdge === "bottom") return 90;
        if (root.safeActiveEdge === "top") return -90;
        return 0;
    }

    property real sp: s(10)
    function cellX(mx) { return (mx * orientedRoot.width) + (mx > 0 ? sp / 2 : 0); }
    function cellY(my) { return (my * orientedRoot.height) + (my > 0 ? sp / 2 : 0); }
    function cellW(mx, mw) { return (mw * orientedRoot.width) - ((mx > 0 ? sp / 2 : 0) + ((mx + mw) < 0.99 ? sp / 2 : 0)); }
    function cellH(my, mh) { return (mh * orientedRoot.height) - ((my > 0 ? sp / 2 : 0) + ((my + mh) < 0.99 ? sp / 2 : 0)); }

    property color cBase: ThemeBackend.base
    property color cCrust: ThemeBackend.crust
    property color cSurface0: ThemeBackend.surface0
    property color cSurface1: ThemeBackend.surface1
    property color cText: ThemeBackend.text
    property color cSubtext0: ThemeBackend.subtext0
    property color cMauve: ThemeBackend.mauve
    property color cSapphire: ThemeBackend.sapphire
    property color cGreen: ThemeBackend.green
    property color cPeach: ThemeBackend.peach
    property color cYellow: ThemeBackend.yellow
    property color cRed: ThemeBackend.red

    property color accent: cMauve
    property color textPrimary: cText
    property color textSecondary: cSubtext0
    property color bgSurface: cSurface0
    property string iconFont: ThemeBackend.iconFont

    function alpha(color, a) { return Qt.rgba(color.r, color.g, color.b, a); }

    property bool widgetVisible: parent !== null && parent.visible !== undefined ? parent.visible : true

    SubscriptionGate {
        target: SysData
        wanted: root.widgetVisible
    }

    SubscriptionGate {
        target: GpuData
        wanted: root.widgetVisible
    }

    onWidgetVisibleChanged: {
        if (root.widgetVisible) {
            Sounds.playSfx("quickactions/usage.wav", 0.25);
        }
    }


    property real rawCpu: isNaN(SysData.cpu) ? 0.0 : SysData.cpu / 100.0
    property real cpuUsage: rawCpu
    Behavior on cpuUsage { enabled: root.widgetVisible; NumberAnimation { duration: 800; easing.type: Easing.OutQuint } }

    property real rawTemp: isNaN(SysData.temp) ? 0.0 : SysData.temp
    property real tempC: rawTemp
    Behavior on tempC { enabled: root.widgetVisible; NumberAnimation { duration: 800; easing.type: Easing.OutQuint } }

    property real rawRam: isNaN(SysData.ramPercent) ? 0.0 : SysData.ramPercent / 100.0
    property real ramUsage: rawRam
    Behavior on ramUsage { enabled: root.widgetVisible; NumberAnimation { duration: 800; easing.type: Easing.OutQuint } }

    property real rawRamGb: isNaN(SysData.ramGb) ? 0.0 : SysData.ramGb
    property real ramUsedGb: rawRamGb
    Behavior on ramUsedGb { enabled: root.widgetVisible; NumberAnimation { duration: 800; easing.type: Easing.OutQuint } }

    property real netRx: isNaN(SysData.netRx) ? 0 : SysData.netRx
    Behavior on netRx { enabled: root.widgetVisible; NumberAnimation { duration: 1200; easing.type: Easing.OutCubic } }
    property real netTx: isNaN(SysData.netTx) ? 0 : SysData.netTx
    Behavior on netTx { enabled: root.widgetVisible; NumberAnimation { duration: 1200; easing.type: Easing.OutCubic } }

    property real gpuUsage: isNaN(GpuData.gpu) ? 0.0 : GpuData.gpu / 100.0
    Behavior on gpuUsage { enabled: root.widgetVisible; NumberAnimation { duration: 800; easing.type: Easing.OutQuint } }

    property real gpuTempC: isNaN(GpuData.gpuTemp) ? 0.0 : GpuData.gpuTemp
    Behavior on gpuTempC { enabled: root.widgetVisible; NumberAnimation { duration: 800; easing.type: Easing.OutQuint } }

    property string rxSpeedStr: root.formatBytes(netRx)
    property string txSpeedStr: root.formatBytes(netTx)

    property real rawDisk: isNaN(SysData.diskPercent) ? 0.0 : SysData.diskPercent / 100.0
    property real diskUsagePercent: rawDisk
    Behavior on diskUsagePercent { enabled: root.widgetVisible; NumberAnimation { duration: 800; easing.type: Easing.OutQuint } }

    property string diskUsedText: SysData.diskGb > 0 ? (SysData.diskGb.toFixed(1) + "G") : "..."
    property string diskTotalText: SysData.diskTotalGb > 0 ? (SysData.diskTotalGb.toFixed(1) + "G") : ""

    function formatBytes(bytes) {
        if (!(bytes >= 1)) return "0 B/s";
        let k = 1024, sizes = ["B/s", "KB/s", "MB/s", "GB/s"];
        let i = Math.min(sizes.length - 1, Math.floor(Math.log(bytes) / Math.log(k)));
        return parseFloat((bytes / Math.pow(k, i)).toFixed(1)) + " " + sizes[i];
    }


    component FanBar: RowLayout {
        id: fan
        property string label: ""
        property real rpm: NaN
        readonly property string rpmText: isNaN(rpm) ? "--" : (Math.round(rpm) + " RPM")

        property real level: isNaN(rpm) ? 0.0 : Math.max(0.0, Math.min(1.0, rpm / GpuData.fanMax))
        Behavior on level { enabled: root.widgetVisible; NumberAnimation { duration: 800; easing.type: Easing.OutQuint } }

        property real wavePhase: 0.8
        readonly property real waveAmp: (level > 0.01 && level < 0.99) ? root.s(3) * Math.sin(level * Math.PI) : 0

        NumberAnimation {
            id: fanWave
            target: fan
            property: "wavePhase"
            from: 0
            to: Math.PI * 2
            loops: Animation.Infinite
            duration: 1800
        }

        Timer {
            id: fanWaveSettle
            interval: 1600
            onTriggered: fanWave.stop()
        }

        onRpmChanged: {
            if (root.widgetVisible && level > 0.001 && level < 0.999) {
                if (!fanWave.running) fanWave.start();
                fanWaveSettle.restart();
            }
        }

        Connections {
            target: root
            function onWidgetVisibleChanged() {
                if (!root.widgetVisible) { fanWave.stop(); fanWaveSettle.stop(); }
            }
        }

        Layout.fillWidth: true
        Layout.preferredHeight: root.s(22)
        spacing: root.s(6)

        Text {
            Layout.preferredWidth: root.s(52)
            text: fan.label
            color: root.textSecondary
            font.family: ThemeBackend.fontFamily
            font.pixelSize: root.s(10)
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        Rectangle {
            id: track
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: height / 2
            color: root.alpha(root.cSurface1, 0.5 * ThemeBackend.elementOpacity)

            FluidWave {
                anchors.fill: parent
                radius: track.radius
                fillLevel: fan.level
                waveAmp: fan.waveAmp
                phase: fan.wavePhase
                vertical: 0.0
                color1: Qt.lighter(Qt.lighter(root.cMauve, 1.35), 1.18)
                color2: Qt.lighter(root.cMauve, 1.35)
                visible: fan.level > 0.001
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: root.s(8)
                anchors.verticalCenter: parent.verticalCenter
                text: fan.rpmText
                color: root.textPrimary
                font.family: ThemeBackend.fontFamily
                font.pixelSize: root.s(9)
                font.weight: Font.Bold
            }

            WaveClip {
                anchors.fill: parent
                radius: track.radius
                fillLevel: fan.level
                waveAmp: fan.waveAmp
                phase: fan.wavePhase
                vertical: false

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: root.s(8)
                    anchors.verticalCenter: parent.verticalCenter
                    text: fan.rpmText
                    color: root.cCrust
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: root.s(9)
                    font.weight: Font.Bold
                }
            }
        }
    }

    Item {
        id: orientedRoot
        anchors.centerIn: parent
        width: (root.counterRotation % 180 !== 0) ? parent.height : parent.width
        height: (root.counterRotation % 180 !== 0) ? parent.width : parent.height
        rotation: root.counterRotation
        clip: false

        SystemUsageCard {
            x: root.cellX(0.0)
            y: root.cellY(0.0)
            width: root.cellW(0.0, 0.25)
            height: root.cellH(0.0, 0.42)

            compact: true
            value: root.cpuUsage
            colorFill: Qt.lighter(root.cMauve, 1.35)
            icon: "\uF2DB"
            title: I18n.t("quickactions.systemusage.cpu")
            valueText: Math.round(root.cpuUsage * 100) + "%"
            isLive: root.widgetVisible
            scaleFunc: root.s
            bgOpacity: ThemeBackend.elementOpacity
        }

        SystemUsageCard {
            x: root.cellX(0.25)
            y: root.cellY(0.0)
            width: root.cellW(0.25, 0.25)
            height: root.cellH(0.0, 0.42)

            compact: true
            value: Math.max(0.0, Math.min(1.0, root.tempC / 100.0))
            colorFill: Qt.lighter(root.cMauve, 1.15)
            icon: "\uF2C9"
            title: I18n.t("quickactions.systemusage.cputemp", "CTemp")
            valueText: Math.round(root.tempC) + "°"
            isLive: root.widgetVisible
            scaleFunc: root.s
            bgOpacity: ThemeBackend.elementOpacity
        }

        SystemUsageCard {
            x: root.cellX(0.5)
            y: root.cellY(0.0)
            width: root.cellW(0.5, 0.25)
            height: root.cellH(0.0, 0.42)

            compact: true
            value: root.gpuUsage
            colorFill: root.cMauve
            icon: "󰢮"
            title: I18n.t("quickactions.systemusage.gpu", "GPU")
            valueText: isNaN(GpuData.gpu) ? "--" : (Math.round(root.gpuUsage * 100) + "%")
            isLive: root.widgetVisible
            scaleFunc: root.s
            bgOpacity: ThemeBackend.elementOpacity
        }

        SystemUsageCard {
            x: root.cellX(0.75)
            y: root.cellY(0.0)
            width: root.cellW(0.75, 0.25)
            height: root.cellH(0.0, 0.42)

            compact: true
            value: Math.max(0.0, Math.min(1.0, root.gpuTempC / 100.0))
            colorFill: Qt.darker(root.cMauve, 1.15)
            icon: "\uF2C9"
            title: I18n.t("quickactions.systemusage.gputemp", "GTemp")
            valueText: isNaN(GpuData.gpuTemp) ? "--" : (Math.round(root.gpuTempC) + "°")
            isLive: root.widgetVisible
            scaleFunc: root.s
            bgOpacity: ThemeBackend.elementOpacity
        }

        SystemUsageCard {
            x: root.cellX(0.0)
            y: root.cellY(0.42)
            width: root.cellW(0.0, 0.5)
            height: root.cellH(0.42, 0.29)

            compact: true
            value: root.diskUsagePercent
            colorFill: Qt.darker(root.cMauve, 1.15)
            icon: "\uF0A0"
            title: root.diskTotalText
            subText: root.diskUsedText
            valueText: Math.round(root.diskUsagePercent * 100) + "%"
            isLive: root.widgetVisible
            scaleFunc: root.s
            bgOpacity: ThemeBackend.elementOpacity
        }

        SystemUsageCard {
            x: root.cellX(0.5)
            y: root.cellY(0.42)
            width: root.cellW(0.5, 0.5)
            height: root.cellH(0.42, 0.29)

            compact: true
            value: 0.0
            colorFill: Qt.darker(root.cMauve, 1.35)
            icon: "󰈐"
            title: I18n.t("quickactions.systemusage.fans", "Fans")
            valueText: ""
            isLive: root.widgetVisible
            scaleFunc: root.s
            bgOpacity: ThemeBackend.elementOpacity

            ColumnLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: root.s(4)

                FanBar {
                    label: I18n.t("quickactions.systemusage.cpufan", "CPU FAN")
                    rpm: GpuData.cpuFan
                }

                FanBar {
                    label: I18n.t("quickactions.systemusage.gpufan", "GPU FAN")
                    rpm: GpuData.gpuFan
                }
            }
        }

        SystemUsageCard {
            x: root.cellX(0.0)
            y: root.cellY(0.71)
            width: root.cellW(0.0, 0.5)
            height: root.cellH(0.71, 0.29)

            compact: true
            value: root.ramUsage
            colorFill: Qt.lighter(root.cMauve, 1.15)
            icon: String.fromCodePoint(0xEFC5)
            title: I18n.t("quickactions.systemusage.ram")
            valueText: root.ramUsedGb.toFixed(1) + "G"
            isLive: root.widgetVisible
            scaleFunc: root.s
            bgOpacity: ThemeBackend.elementOpacity
        }

        SystemUsageCard {
            x: root.cellX(0.5)
            y: root.cellY(0.71)
            width: root.cellW(0.5, 0.5)
            height: root.cellH(0.71, 0.29)

            compact: true
            value: 0.12
            colorFill: Qt.darker(root.cMauve, 1.35)
            icon: "󰤨"
            title: I18n.t("quickactions.systemusage.net")
            valueText: ""
            isLive: root.widgetVisible
            scaleFunc: root.s
            bgOpacity: ThemeBackend.elementOpacity

            ColumnLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: root.s(4)

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.s(22)
                    radius: root.s(11)
                    color: barGlassA.active ? "transparent" : root.alpha(root.cSurface1, 0.5 * ThemeBackend.elementOpacity)

                    GlassFill {
                        id: barGlassA
                        anchors.fill: parent
                        radius: parent.radius
                        tintColor: root.cSurface1
                        tintAmount: 0.3
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: root.s(2)
                        spacing: root.s(6)

                        IconButton {
                            size: Math.round(root.s(18))
                            cornerRadius: Math.round(root.s(9))
                            buttonIcon: "\uF063"
                            iconFontSize: Math.round(root.s(10))
                            accentColor: root.alpha(root.cGreen, 0.2)
                            bgOpacity: ThemeBackend.elementOpacity
                            textColor: root.cGreen
                            enabled: false
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.rxSpeedStr
                            color: root.textPrimary
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: root.s(11)
                            font.weight: Font.DemiBold
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.s(22)
                    radius: root.s(11)
                    color: barGlassB.active ? "transparent" : root.alpha(root.cSurface1, 0.5 * ThemeBackend.elementOpacity)

                    GlassFill {
                        id: barGlassB
                        anchors.fill: parent
                        radius: parent.radius
                        tintColor: root.cSurface1
                        tintAmount: 0.3
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: root.s(2)
                        spacing: root.s(6)

                        IconButton {
                            size: Math.round(root.s(18))
                            cornerRadius: Math.round(root.s(9))
                            buttonIcon: "\uF062"
                            iconFontSize: Math.round(root.s(10))
                            accentColor: root.alpha(root.cPeach, 0.2)
                            bgOpacity: ThemeBackend.elementOpacity
                            textColor: root.cPeach
                            enabled: false
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.txSpeedStr
                            color: root.textPrimary
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: root.s(11)
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }
}
