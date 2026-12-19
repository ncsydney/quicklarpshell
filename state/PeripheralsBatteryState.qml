pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property bool open: false
    property real anchorX: 0
    property var devices: []
    property var _pending: []

    readonly property int lowestCapacity: {
        let minVal = 101;
        for (const d of devices) {
            if (d.capacity >= 0 && d.capacity < minVal) minVal = d.capacity;
        }
        return minVal === 101 ? -1 : minVal;
    }

    property Process _scanProc: Process {
        command: [
            "sh", "-c",
            "for d in /sys/class/power_supply/*; do " +
            "  [ -f \"$d/uevent\" ] || continue; " +
            "  n=$(basename \"$d\"); " +
            "  case \"$n\" in BAT*|ADP*|ucsi-source-psy-*) continue ;; esac; " +
            "  present=$(sed -n 's/^POWER_SUPPLY_PRESENT=//p' \"$d/uevent\"); " +
            "  [ \"$present\" = \"0\" ] && continue; " +
            "  cap=$(sed -n 's/^POWER_SUPPLY_CAPACITY=//p' \"$d/uevent\"); " +
            "  status=$(sed -n 's/^POWER_SUPPLY_STATUS=//p' \"$d/uevent\"); " +
            "  [ -z \"$cap\" ] && [ \"$status\" = \"Unknown\" ] && continue; " +
            "  model=\"\"; p=\"$d/device\"; " +
            "  for _ in 1 2 3 4 5 6; do " +
            "    [ -e \"$p\" ] || break; " +
            "    if [ -f \"$p/uevent\" ]; then " +
            "      hid=$(sed -n 's/^HID_NAME=//p' \"$p/uevent\" | head -n1); " +
            "      [ -n \"$hid\" ] && { model=\"$hid\"; break; } " +
            "    fi; " +
            "    p=\"$p/..\"; " +
            "  done; " +
            "  [ -z \"$model\" ] && model=\"$n\"; " +
            "  printf 'sys\\t%s\\t%s\\t%s\\n' \"$model\" \"${cap:--1}\" \"${status:-Connected}\"; " +
            "done; " +
            "if command -v upower >/dev/null 2>&1; then " +
            "  upower --dump 2>/dev/null | awk '" +
            "    function flush() { " +
            "      if (dev != \"\" && dev !~ /BAT/ && (is_peri || kind ~ /(mouse|keyboard|headset|headphones|gaming-input)/)) { " +
            "        if (online == \"no\") return; " +
            "        if (model == \"\") model = dev; " +
            "        st = (state != \"\" ? state : \"Connected\"); " +
            "        printf \"up\\t%s\\t%d\\t%s\\t%s\\n\", model, pct, st, dev; " +
            "      } " +
            "      dev=\"\"; model=\"\"; pct=-1; state=\"\"; online=\"\"; kind=\"\"; is_peri=0; " +
            "    } " +
            "    /^Device: / { flush(); dev=$2; if (dev ~ /(mouse|keyboard|headset|headphones|gaming-input)/) is_peri=1; next } " +
            "    /^[[:space:]]*model:/ { $1=\"\"; sub(/^[[:space:]]+/, \"\"); model=$0 } " +
            "    /^[[:space:]]*state:/ { state=$2 } " +
            "    /^[[:space:]]*online:/ { online=$2 } " +
            "    /^[[:space:]]*percentage:/ { gsub(/[%[:space:]]/, \"\", $2); pct=$2+0 } " +
            "    /^[[:space:]]*(icon-name|type):/ && /mouse|keyboard|headset|headphones|gaming-input/ { kind=$0; is_peri=1 } " +
            "    END { flush() } " +
            "  ' | while IFS=\"$(printf '\\t')\" read -r src name pct st dev; do " +
            "    case \"$dev\" in " +
            "      *headset_dev_*) " +
            "        mac=$(printf '%s' \"$dev\" | sed -E 's/.*headset_dev_//; s/_/:/g'); " +
            "        if command -v bluetoothctl >/dev/null 2>&1; then " +
            "          bluetoothctl info \"$mac\" 2>/dev/null | grep -q 'Connected: yes' || continue; " +
            "        fi ;; " +
            "    esac; " +
            "    printf '%s\\t%s\\t%s\\t%s\\n' \"$src\" \"$name\" \"$pct\" \"$st\"; " +
            "  done; " +
            "fi"
        ]


        stdout: SplitParser {
            onRead: line => {
                const t = line.trim();
                if (!t) return;
                const parts = t.split("\t");
                if (parts.length < 4) return;
                const cap = parseInt(parts[2], 10);
                root._pending.push({
                    src: parts[0],
                    name: parts[1].replace(/_/g, " "),
                    capacity: isNaN(cap) ? -1 : cap,
                    status: parts[3]
                });
            }
        }

        onExited: {
            const seen = {};
            const out = [];
            for (const item of root._pending) {
                const key = item.name.toLowerCase();
                if (seen[key]) continue;
                seen[key] = true;
                out.push(item);
            }
            root.devices = out;
            root._pending = [];
        }
    }

    property Timer _pollTimer: Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    function refresh() {
        root._pending = [];
        root._scanProc.running = false;
        root._scanProc.running = true;
    }

    function toggle(xPos) {
        if (xPos !== undefined && !isNaN(xPos))
            root.anchorX = xPos;
        root.open = !root.open;
        if (root.open)
            root.refresh();
    }

    function hide() {
        root.open = false;
    }
}
