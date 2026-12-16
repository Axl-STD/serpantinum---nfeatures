pragma Singleton
import QtQuick
import Quickshell
import "../../"

RefCountedService {
    id: root

    property real gpu: NaN
    property real gpuTemp: NaN
    property real cpuFan: NaN
    property real gpuFan: NaN
    property bool gpuAsleep: false
    property bool hasGpu: false
    readonly property real fanMax: 5800

    function n(v) { return (v === null || v === undefined) ? NaN : Number(v); }

    JsonStreamProcess {
        active: root.active
        command: ["sh", String(Qt.resolvedUrl("gpudata.sh")).replace("file://", ""), "2"]
        onMessage: json => {
            let d = JSON.parse(json);
            root.hasGpu = d.hasGpu === true;
            root.gpuAsleep = d.asleep === true;
            root.gpu = root.gpuAsleep ? 0 : root.n(d.gpu);
            root.gpuTemp = root.n(d.gpuTemp);
            root.cpuFan = root.n(d.cpuFan);
            root.gpuFan = root.n(d.gpuFan);
        }
    }
}
