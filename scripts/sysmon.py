#!/usr/bin/env python3
"""System monitor feed for the Quickshell Activity modal.

Prints one JSON object per line every INTERVAL seconds (default 1) until
killed. Everything comes from /proc and /sys, no extra tools needed:
CPU (total + per core, clock, temperature, core layout), memory, AMD GPU
(busy, VRAM, temperature, power), disks (usage + throughput), network
throughput and the process table (CPU% like top: 100 = one full core; GPU,
disk and network per process, see "Per-process counters").

Usage: sysmon.py [INTERVAL] [lite|full]. Quickshell runs it for the whole
session in "lite" mode, so the Activity sheet's charts already hold the
last minutes when it opens; lite skips the expensive parts (process table,
clock). Lines on stdin switch the mode: "full" answers at once with an
extra sample ("extra": true - live values only, not a history tick) and
then includes everything; "lite" drops back.
"""
import json
import os
import pwd
import select
import socket
import struct
import sys
import time

INTERVAL = float(sys.argv[1]) if len(sys.argv) > 1 else 1.0
FULL = (sys.argv[2] if len(sys.argv) > 2 else "full") == "full"
NCPU = os.cpu_count() or 1
PAGE = os.sysconf("SC_PAGE_SIZE")

GPU_NAMES = {  # PCI device ids; any other card gets a generic label
    "731F": "Radeon RX 5700 XT",
    "731E": "Radeon RX 5700",
    "73BF": "Radeon RX 6900 XT",
    "744C": "Radeon RX 7900 XTX",
}
REAL_FS = {"ext4", "ext3", "btrfs", "xfs", "f2fs", "ntfs", "ntfs3", "vfat", "exfat", "zfs"}


def read(path, default=""):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return default


def read_int(path, default=0):
    try:
        return int(read(path, default))
    except ValueError:
        return default


def find_hwmon(name):
    for h in os.listdir("/sys/class/hwmon"):
        p = f"/sys/class/hwmon/{h}"
        if read(f"{p}/name") == name:
            return p
    return ""


def find_gpu():
    for c in sorted(os.listdir("/sys/class/drm")):
        if not c.startswith("card") or "-" in c:
            continue
        dev = f"/sys/class/drm/{c}/device"
        if os.path.exists(f"{dev}/gpu_busy_percent"):
            uevent = read(f"{dev}/uevent")
            pci = ""
            for line in uevent.splitlines():
                if line.startswith("PCI_ID="):
                    pci = line.split("=", 1)[1].split(":")[-1].upper()
            hw = ""
            hdir = f"{dev}/hwmon"
            if os.path.isdir(hdir):
                subs = os.listdir(hdir)
                if subs:
                    hw = f"{hdir}/{subs[0]}"
            return dev, hw, GPU_NAMES.get(pci, "AMD Radeon")
    return "", "", ""


CPU_MODEL = "CPU"
for line in read("/proc/cpuinfo").splitlines():
    if line.startswith("model name"):
        CPU_MODEL = line.split(":", 1)[1].strip()
        for junk in (" 12-Core Processor", " 16-Core Processor", " 8-Core Processor",
                     " 6-Core Processor", "(R)", "(TM)", " CPU"):
            CPU_MODEL = CPU_MODEL.replace(junk, "")
        CPU_MODEL = " ".join(CPU_MODEL.split())
        break

CPU_HWMON = find_hwmon("k10temp") or find_hwmon("coretemp") or find_hwmon("zenpower")
GPU_DEV, GPU_HWMON, GPU_NAME = find_gpu()
HOST = socket.gethostname()
KERNEL = os.uname().release


def cpu_list(text):
    """"0-2,12-14" -> [0, 1, 2, 12, 13, 14]"""
    out = []
    for part in text.split(","):
        if "-" in part:
            a, b = part.split("-")
            out.extend(range(int(a), int(b) + 1))
        elif part.strip():
            out.append(int(part))
    return out


def core_layout():
    """Threads grouped as the silicon is: complexes (CPUs sharing an L3)
    of cores (SMT siblings), e.g. [[[0, 12], [1, 13], [2, 14]], ...]."""
    base = "/sys/devices/system/cpu"
    groups, seen = [], set()
    for cpu in range(NCPU):
        if cpu in seen:
            continue
        l3 = read(f"{base}/cpu{cpu}/cache/index3/shared_cpu_list")
        members = cpu_list(l3) if l3 else list(range(NCPU))
        cores, taken = [], set()
        for m in members:
            if m in taken:
                continue
            sib = cpu_list(read(f"{base}/cpu{m}/topology/thread_siblings_list", str(m)))
            sib = [x for x in sib if x in members] or [m]
            cores.append(sib)
            taken.update(sib)
        groups.append(cores)
        seen.update(members)
    return groups


CORE_LAYOUT = core_layout()


def cpu_times():
    """[total, idle] for the aggregate line plus one pair per core."""
    out = []
    for line in read("/proc/stat").splitlines():
        if not line.startswith("cpu"):
            break
        f = line.split()
        vals = [int(x) for x in f[1:9]]
        total = sum(vals)
        idle = vals[3] + vals[4]
        out.append((total, idle))
    return out


def cpu_freq():
    mhz = []
    for line in read("/proc/cpuinfo").splitlines():
        if line.startswith("cpu MHz"):
            mhz.append(float(line.split(":", 1)[1]))
    return round(sum(mhz) / len(mhz)) if mhz else 0


def hwmon_temp(base, label_pref=("Tctl", "Tdie", "edge", "Package id 0")):
    if not base:
        return 0
    best = 0
    for f in os.listdir(base):
        if f.startswith("temp") and f.endswith("_label"):
            label = read(f"{base}/{f}")
            if label in label_pref:
                return read_int(f"{base}/{f.replace('_label', '_input')}") / 1000
    for f in os.listdir(base):
        if f.startswith("temp") and f.endswith("_input"):
            best = best or read_int(f"{base}/{f}") / 1000
    return best


def meminfo():
    m = {}
    for line in read("/proc/meminfo").splitlines():
        k, v = line.split(":", 1)
        m[k] = int(v.strip().split()[0]) * 1024
    total = m.get("MemTotal", 0)
    avail = m.get("MemAvailable", 0)
    return {
        "total": total,
        "used": total - avail,
        "avail": avail,
        "cached": m.get("Cached", 0) + m.get("Buffers", 0),
        "swapTotal": m.get("SwapTotal", 0),
        "swapUsed": m.get("SwapTotal", 0) - m.get("SwapFree", 0),
    }


def gpu():
    if not GPU_DEV:
        return None
    return {
        "name": GPU_NAME,
        "busy": read_int(f"{GPU_DEV}/gpu_busy_percent"),
        "vramUsed": read_int(f"{GPU_DEV}/mem_info_vram_used"),
        "vramTotal": read_int(f"{GPU_DEV}/mem_info_vram_total"),
        "temp": hwmon_temp(GPU_HWMON),
        "power": read_int(f"{GPU_HWMON}/power1_average") / 1e6 if GPU_HWMON else 0,
        "fan": read_int(f"{GPU_HWMON}/fan1_input") if GPU_HWMON else 0,
    }


def disks():
    seen = set()
    out = []
    for line in read("/proc/mounts").splitlines():
        dev, mnt, fs = line.split()[:3]
        if fs not in REAL_FS or dev in seen or mnt.startswith("/nix/store"):
            continue
        seen.add(dev)
        try:
            st = os.statvfs(mnt)
        except OSError:
            continue
        total = st.f_blocks * st.f_frsize
        free = st.f_bavail * st.f_frsize
        out.append({"dev": dev.replace("/dev/", ""), "mount": mnt, "fs": fs,
                    "total": total, "used": total - free})
    return out


def diskstats():
    rd = wr = 0
    for line in read("/proc/diskstats").splitlines():
        f = line.split()
        name = f[2]
        # whole devices only (no partitions)
        if name.startswith("nvme") and "p" in name[5:]:
            continue
        if name.startswith("sd") and name[-1].isdigit():
            continue
        if name.startswith(("loop", "zram", "dm-", "sr")):
            continue
        rd += int(f[5]) * 512
        wr += int(f[9]) * 512
    return rd, wr


def netdev():
    rx = tx = 0
    iface = ""
    for line in read("/proc/net/dev").splitlines()[2:]:
        name, rest = line.split(":", 1)
        name = name.strip()
        if name == "lo":
            continue
        f = rest.split()
        r, t = int(f[0]), int(f[8])
        if r + t > 0 and not iface:
            iface = name
        rx += r
        tx += t
    return iface, rx, tx


def users():
    cache = {}

    def name(uid):
        if uid not in cache:
            try:
                cache[uid] = pwd.getpwuid(uid).pw_name
            except KeyError:
                cache[uid] = str(uid)
        return cache[uid]
    return name


uname = users()


def clean_name(n):
    """Strip the Nix wrapper decoration (.foo-wrapped) from a process name."""
    if n.startswith("."):
        n = n[1:]
    for suffix in ("-wrapped", "-wrappe", "-wrapp", "-wrap", "-wra", "-wr", "-w"):
        if n.endswith(suffix):
            return n[:-len(suffix)]
    return n


# ---- Per-process counters ----
# All of them only grow; rates come from two snapshots. The kernel shows them
# for the user's own processes only, others report -1 (unknown, not idle).
#   GPU      busy time per engine and DRM client, from the fdinfo of the
#            open /dev/dri handles (amdgpu, i915 and others)
#   disk     /proc/<pid>/io: what really reached or left the disk
#   network  bytes of every TCP connection (sock_diag), given to whoever
#            holds the socket, plus the UDP bytes of the process. The kernel
#            has no counter for those; the isola-udp-counter service does it
#            while someone is connected. Without it only TCP counts.

def tcp_bytes():
    """{socket inode: bytes sent + received} of all connections that leave
    this machine."""
    out = {}
    try:
        nl = socket.socket(socket.AF_NETLINK, socket.SOCK_RAW, 4)  # NETLINK_SOCK_DIAG
    except OSError:
        return out
    with nl:
        nl.settimeout(0.5)
        for family in (socket.AF_INET, socket.AF_INET6):
            # inet_diag_req_v2 with INET_DIAG_INFO, every state but TIME_WAIT and LISTEN
            req = struct.pack("=BBBxI48x", family, socket.IPPROTO_TCP, 2, 0xFFF & ~(1 << 6 | 1 << 10))
            try:
                nl.send(struct.pack("=IHHII", 16 + len(req), 20, 0x301, family, 0) + req)
                done = False
                while not done:
                    data = nl.recv(1 << 18)
                    pos = 0
                    while pos + 16 <= len(data):
                        size, kind = struct.unpack_from("=IH", data, pos)
                        if kind in (2, 3) or size < 16:     # NLMSG_ERROR, NLMSG_DONE
                            done = True
                            break
                        _tcp_message(data, pos + 16, pos + size, out)
                        pos += (size + 3) & ~3
            except OSError:
                pass
    return out


def _tcp_message(data, pos, end, out):
    # inet_diag_msg: 4 bytes, ports, source and destination address, …, inode
    dst = data[pos + 24:pos + 40]
    if data[pos] == socket.AF_INET:
        local = dst[0] == 127
    else:
        local = dst == b"\0" * 15 + b"\1" or dst[:13] == b"\0" * 10 + b"\xff\xff\x7f"
    inode = struct.unpack_from("=I", data, pos + 68)[0]
    if local or not inode:
        return
    pos += 72
    while pos + 4 <= end:
        size, kind = struct.unpack_from("=HH", data, pos)
        if size < 4:
            return
        if kind == 2 and size >= 4 + 136:       # tcp_info: bytes_acked, bytes_received
            out[inode] = sum(struct.unpack_from("=QQ", data, pos + 4 + 120))
            return
        pos += (size + 3) & ~3


def open_handles(pid):
    """(socket inodes, {(GPU, client, engine): busy ns}), None if not allowed."""
    socks, engines = [], {}
    base = f"/proc/{pid}/fd"
    try:
        fds = os.listdir(base)
    except OSError:
        return None
    for fd in fds:
        try:
            target = os.readlink(f"{base}/{fd}")
        except OSError:
            continue
        if target.startswith("socket:["):
            socks.append(int(target[8:-1]))
        elif target.startswith("/dev/dri/"):
            dev = client = ""
            for line in read(f"/proc/{pid}/fdinfo/{fd}").splitlines():
                key, _, value = line.partition(":")
                if key == "drm-pdev":
                    dev = value.strip()
                elif key == "drm-client-id":
                    client = value.strip()
                elif key.startswith("drm-engine-") and value.endswith(" ns"):
                    # Several handles of one client report the same counter
                    engines[dev, client, key[11:]] = int(value[:-3])
    return socks, engines


def disk_bytes(pid):
    try:
        with open(f"/proc/{pid}/io") as f:
            io = dict(line.split(": ") for line in f.read().splitlines())
        return int(io["read_bytes"]) + int(io["write_bytes"])
    except (OSError, ValueError, KeyError):
        return None


class UdpCounter:
    """Client of modules/udp-counter.nix; connected only in full mode."""
    PATH = "/run/isola-udp-counter.sock"

    def __init__(self):
        self.sock = None

    def bytes(self):
        """{pid: bytes sent + received since the service started} or None"""
        try:
            if not self.sock:
                self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
                self.sock.settimeout(0.4)    # the first answer waits for its start
                self.sock.connect(self.PATH)
            self.sock.sendall(b"\n")
            data = b""
            while data != b"\n" and not data.endswith(b"\n\n"):
                chunk = self.sock.recv(1 << 16)
                if not chunk:
                    raise ConnectionError
                data += chunk
            return {pid: int(n) for pid, n in (line.split() for line in data.decode().splitlines() if line)}
        except (OSError, ValueError):
            self.close()        # a late answer must not be taken for the next one
            return None

    def close(self):
        if self.sock:
            self.sock.close()
            self.sock = None


UDP = UdpCounter()


class Procs:
    """The processes at one moment; rows() compares with an earlier one."""

    def __init__(self):
        self.t = time.monotonic()
        self.total = cpu_times()[0][0]
        self.tcp = tcp_bytes()
        self.udp = UDP.bytes()
        self.engines = {}
        self.procs = {}
        for pid in os.listdir("/proc"):
            if not pid.isdigit():
                continue
            try:
                with open(f"/proc/{pid}/stat") as f:
                    stat = f.read()
                rpar = stat.rfind(")")
                f = stat[rpar + 2:].split()
                p = {"comm": stat[stat.find("(") + 1:rpar],
                     "ticks": int(f[11]) + int(f[12]), "rss": int(f[21]) * PAGE,
                     "uid": os.stat(f"/proc/{pid}").st_uid,
                     "cmd": read(f"/proc/{pid}/cmdline").split("\0")[0]}
            except (OSError, ValueError, IndexError):
                continue
            p["disk"] = disk_bytes(pid)
            p["handles"] = open_handles(pid)
            if p["handles"]:
                self.engines.update(p["handles"][1])
            self.procs[pid] = p

    def rows(self, prev):
        out = []
        dt = max(self.t - prev.t, 1e-3)
        dt_ticks = self.total - prev.total
        for pid, p in self.procs.items():
            old = prev.procs.get(pid)
            cpu = 0.0
            if old and dt_ticks > 0:
                cpu = max(0, p["ticks"] - old["ticks"]) / dt_ticks * 100 * NCPU
            if p["rss"] == 0 and cpu == 0:
                continue  # kernel threads
            # comm is truncated to 15 chars; argv[0] un-truncates it, unless the
            # program rewrote its argv (chrome helpers) - then comm stays
            name = clean_name(p["comm"])
            cand = clean_name(os.path.basename(p["cmd"].split()[0])) if p["cmd"].strip() else ""
            if cand and cand.lower().startswith(name.lower()[:8]):
                name = cand
            disk = gpu = net = -1
            if p["disk"] is not None:
                before = old["disk"] if old and old["disk"] is not None else p["disk"]
                disk = round(max(0, p["disk"] - before) / dt)
            if p["handles"]:
                socks, engines = p["handles"]
                moved = sum(max(0, self.tcp[i] - prev.tcp.get(i, 0))
                            for i in set(socks) if i in self.tcp)
                if self.udp and prev.udp is not None:
                    moved += max(0, self.udp.get(pid, 0) - prev.udp.get(pid, 0))
                net = round(moved / dt)
                # Engines run side by side: the busiest one counts
                busy = {}
                for key, ns in engines.items():
                    d = max(0, ns - prev.engines.get(key, 0))
                    busy[key[2]] = busy.get(key[2], 0) + d
                gpu = round(min(100, max(busy.values(), default=0) / dt / 1e7), 1)
            out.append({"pid": int(pid), "name": name, "user": uname(p["uid"]),
                        "cpu": round(cpu, 1), "mem": p["rss"],
                        "gpu": gpu, "disk": disk, "net": net})
        return out


class Sampler:
    """Rates need a delta: each sample is taken against the previous one."""

    def __init__(self):
        self.cpu = cpu_times()
        self.io = diskstats()
        self.net = netdev()
        self.t = time.monotonic()
        self.procs = None         # the last Procs, only in full mode

    def snapshot_procs(self):
        self.procs = Procs()

    def sample(self, full, commit=True):
        t = time.monotonic()
        dt = max(t - self.t, 1e-3)

        cur = cpu_times()
        usage = []
        for (tot, idle), (ptot, pidle) in zip(cur, self.cpu):
            d = tot - ptot
            usage.append(round(100 * (d - (idle - pidle)) / d, 1) if d > 0 else 0)

        io = diskstats()
        io_rate = {"read": (io[0] - self.io[0]) / dt, "write": (io[1] - self.io[1]) / dt}

        net = netdev()
        net_rate = {"iface": net[0], "rx": (net[1] - self.net[1]) / dt,
                    "tx": (net[2] - self.net[2]) / dt, "rxTotal": net[1], "txTotal": net[2]}

        load = read("/proc/loadavg").split()[:3]
        sample = {
            "host": {"name": HOST, "kernel": KERNEL,
                     "uptime": float(read("/proc/uptime", "0 0").split()[0]),
                     "load": [float(x) for x in load]},
            "cpu": {"model": CPU_MODEL, "threads": NCPU, "usage": usage[0],
                    "cores": usage[1:], "layout": CORE_LAYOUT,
                    "freq": cpu_freq() if full else 0, "temp": hwmon_temp(CPU_HWMON)},
            "mem": meminfo(),
            "gpu": gpu(),
            "disks": disks(),
            "io": io_rate,
            "net": net_rate,
        }
        if full:
            now = Procs()
            rows = now.rows(self.procs or now)
            self.procs = now
            rows.sort(key=lambda r: (-r["cpu"], -r["mem"]))
            sample["procs"] = rows[:400]
        if commit:
            self.cpu, self.io, self.net, self.t = cur, io, net, t
        return sample


def emit(sample):
    sys.stdout.write(json.dumps(sample, separators=(",", ":")) + "\n")
    sys.stdout.flush()


def main():
    full = FULL
    s = Sampler()
    if full:
        s.snapshot_procs()
    inputs = [sys.stdin] if not sys.stdin.isatty() else []
    deadline = time.monotonic() + 0.4  # the first sample needs a delta
    while True:
        # Sleep until the next tick, but wake up for mode switches
        wait = max(0.0, deadline - time.monotonic())
        ready = select.select(inputs, [], [], wait)[0] if inputs else time.sleep(wait)
        if ready:
            # Raw reads: a buffered readline could swallow a second command
            # that select() would then never report
            chunk = os.read(sys.stdin.fileno(), 4096)
            if not chunk:
                inputs = []          # stdin closed: keep the current mode
                continue
            for cmd in chunk.decode(errors="ignore").split():
                if cmd == "full" and not full:
                    full = True
                    # Answer at once: the process table needs a short delta
                    s.snapshot_procs()
                    time.sleep(0.25)
                    extra = s.sample(True, commit=False)
                    extra["extra"] = True
                    emit(extra)
                elif cmd == "lite":
                    full = False
                    s.procs = None
                    UDP.close()
            continue
        emit(s.sample(full))
        deadline += INTERVAL
        if deadline < time.monotonic():   # suspended or stalled: resync
            deadline = time.monotonic() + INTERVAL


if __name__ == "__main__":
    try:
        main()
    except (BrokenPipeError, KeyboardInterrupt):
        pass
