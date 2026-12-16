import os, re, shutil, sys

payload, qs, target, backup = sys.argv[1:5]

def save_backup(path):
    dest = os.path.join(backup, os.path.relpath(path, target))
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    shutil.copy2(path, dest)

def write_atomic(path, text, mode=0o644):
    tmp = path + ".overlay-tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(text)
    os.chmod(tmp, mode)
    os.replace(tmp, path)

def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()

ok = True
files = {
    "GpuData.qml": ("singletons/info/GpuData.qml", 0o644),
    "gpudata.sh": ("singletons/info/gpudata.sh", 0o755),
    "SystemUsageAdvanced.qml": ("quickactions/actions/SystemUsageAdvanced.qml", 0o644),
}
for name, (rel, mode) in files.items():
    dst = os.path.join(qs, rel)
    new = read(os.path.join(payload, name))
    if not os.path.isfile(dst) or read(dst) != new:
        if os.path.isfile(dst):
            save_backup(dst)
        write_atomic(dst, new, mode)
        print(f"sysmon: installed {rel}")

def patch(rel, marker, edits):
    """edits: list of (regex matching one whole line, text inserted after it or replacement func)."""
    global ok
    path = os.path.join(qs, rel)
    if not os.path.isfile(path):
        print(f"sysmon: {rel} not found; skipped", file=sys.stderr); ok = False; return
    src = read(path)
    if marker in src:
        return
    out = src
    for rx, add in edits:
        m = re.search(rx, out, re.M)
        if not m:
            print(f"sysmon: anchor not found in {rel} ({rx[:40]}...); file left untouched", file=sys.stderr)
            ok = False
            return
        indent = re.match(r"[ \t]*", m.group(0)).group(0)
        ins = "".join(f"\n{indent}{l}" if l else "\n" for l in add)
        out = out[:m.end()] + ins + out[m.end():]
    save_backup(path)
    write_atomic(path, out)
    print(f"sysmon: patched {rel}")

patch("qmldir", "singleton GpuData ", [
    (r"^singleton SysData .*$", ["singleton GpuData 1.0 singletons/info/GpuData.qml"]),
])

floating = os.path.join(qs, "quickactions/Floating.qml")
if os.path.isfile(floating):
    src = read(floating)
    if "actions/SystemUsageAdvanced.qml" not in src:
        if 'source: "actions/SystemUsage.qml"' in src:
            save_backup(floating)
            write_atomic(floating, src.replace('source: "actions/SystemUsage.qml"', 'source: "actions/SystemUsageAdvanced.qml"', 1))
            print("sysmon: quick actions System tab -> SystemUsageAdvanced.qml")
        else:
            print("sysmon: System tab entry not found in Floating.qml", file=sys.stderr); ok = False

patch("bar/faces/sysmon/SysMonFace.qml", "GpuData", [
    (r"^[ \t]*SubscriptionGate \{\n[ \t]*target: SysData\n[ \t]*wanted: root\.isSysVisible\n[ \t]*\}$",
     ["", "SubscriptionGate {",
      "    target: GpuData",
      '    wanted: root.isSysVisible && (root.activeStats.indexOf("gpu") !== -1 || root.activeStats.indexOf("gputemp") !== -1)',
      "}"]),
    (r'^[ \t]*if \(statType === "disk"\) return isNaN\(SysData\.diskPercent\).*$',
     ['if (statType === "gpu") return isNaN(GpuData.gpu) ? 0 : GpuData.gpu / 100.0;',
      'if (statType === "gputemp") return isNaN(GpuData.gpuTemp) ? 0 : Math.max(0, Math.min(1, GpuData.gpuTemp / 100.0));']),
    (r'^[ \t]*if \(statType === "temp"\) return isNaN\(SysData\.temp\) \? "0".*$',
     ['if (statType === "gputemp") return isNaN(GpuData.gpuTemp) ? "0" : Math.round(GpuData.gpuTemp).toString();']),
    (r'^[ \t]*if \(statType === "disk"\) return String\.fromCodePoint.*$',
     ['if (statType === "gpu") return String.fromCodePoint(0xF08AE);',
      'if (statType === "gputemp") return String.fromCodePoint(0xF050F);']),
    (r'^[ \t]*if \(statType === "disk"\) return Qt\.darker.*$',
     ['if (statType === "gpu") return Qt.tint(root.basePrimary, Qt.rgba(0.22, 1.0, 0.22, 0.25));',
      'if (statType === "gputemp") return Qt.darker(root.basePrimary, 1.3);']),
])

card = "guide/bar/modules/BarSysmonCard.qml"
path = os.path.join(qs, card)
if os.path.isfile(path):
    src = read(path)
    if '{ id: "gpu",' not in src:
        m = re.search(r'^([ \t]*)(\{ id: "disk",[^\n]*\})[ \t]*$', src, re.M)
        if m:
            ind = m.group(1)
            new = (f'{ind}{m.group(2)},\n'
                   f'{ind}{{ id: "gpu", icon: "󰢮", label: I18n.t("guide.bar.sysmon.items.gpu", "GPU") }},\n'
                   f'{ind}{{ id: "gputemp", icon: "󰔏", label: I18n.t("guide.bar.sysmon.items.gputemp", "GPU temperature") }}')
            save_backup(path)
            write_atomic(path, src[:m.start()] + new + src[m.end():])
            print(f"sysmon: patched {card}")
        else:
            print(f"sysmon: stat list not found in {card}", file=sys.stderr); ok = False

sys.exit(0 if ok else 1)
