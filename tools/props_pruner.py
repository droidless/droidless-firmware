#!/usr/bin/env python3
"""droidless property pruner.

Reads an AOSP tree, scans every *.prop / *.rc / *.mk / *.bp / *.xml for
system property definitions, classifies them against a keep/allow list,
and writes a removal report + a ready-to-apply stripped prop overlay.

Conservative by design: it NEVER edits AOSP sources in place. It emits:
  out/strip/props_report.tsv     every property found, with a verdict
  out/strip/props_to_remove.txt  sorted list of props to drop
  out/strip/props_overlay.prop   new fragment written into the product

Verdicts:
  KEEP     security, boot, hardware identity, droidless contract
  REVIEW   unclear — printed, not removed
  DROP     telemetry, analytics, ads, vendor bloat, unused platform props

Usage:  props_pruner.py <aosp_root> <out_dir>
"""
import os, re, sys, collections

# Property-name prefix allowlist. Anything matching KEEP stays.
KEEP_PREFIXES = (
    "ro.build.", "ro.product.", "ro.hardware", "ro.boot.", "ro.arch",
    "ro.board.", "ro.soc.", "ro.zygote", "ro.debuggable", "ro.secure",
    "ro.treble.", "ro.vndk.", "ro.com.google", "ro.actionable_compatible",
    "ro.control_privapp_permissions", "ro.setupwizard", "ro.carrier",
    "ro.telephony.", "ro.radio.", "ro.cdma", "ro.gsm", "ro.ril.",
    "ro.sf.", "ro.screen.", "ro.kernel.", "ro.kernel.android.checkjni",
    "ro.opa", "persist.sys.", "persist.debug", "persist.log",
    "sys.usb.", "sys.powerctl", "service.bootanim.", "init.svc.",
    "dev.bootcomplete", "sys.boot_completed", "sys.shutdown.requested",
    "vold.", "ctl.start", "ctl.stop", "ro.crypto.", "ro.data.",
    "ro.WM", "ro.force", "ro.audio.", "ro.bluetooth.", "ro.wifi.",
    "ro.wlan.", "ro.ethernet.", "ro.android.", "ro.dalvik.",
    "ro.config.", "ro.lmk.", "ro.lowmemorykiller.", "ro.ksm.",
    "ro.vendor.", "ro.hardware.", "ro.fingerprint", "ro.adb.",
    "ro.droidless.",
)

# Known telemetry / analytics / ads / vendor bloat.
DROP_PATTERNS = (
    re.compile(r"google", re.I), re.compile(r"gms", re.I),
    re.compile(r"analytics", re.I), re.compile(r"telemetry", re.I),
    re.compile(r"advert", re.I), re.compile(r"\bad[_.-]", re.I),
    re.compile(r"crashlytics", re.I), re.compile(r"firebase", re.I),
    re.compile(r"facebook", re.I), re.compile(r"samsung", re.I),
    re.compile(r"miui|xiaomi", re.I), re.compile(r"oppo|coloros", re.I),
    re.compile(r"vivo", re.I), re.compile(r"oneplus", re.I),
    re.compile(r"spring", re.I), re.compile(r"oppo_f", re.I),
    re.compile(r"retaildemo", re.I), re.compile(r"ro\.setupwizard\.mode", re.I),
)

# Files worth scanning for property definitions.
SCAN_EXTS = (".prop", ".rc", ".mk", ".bp", ".xml")
SCAN_BASENAMES = ("build.prop", "default.prop", "system.prop", "product.prop",
                  "vendor.prop", "compile_props.mk", "compatible_props.mk")

PROP_RE = re.compile(r"^\s*([A-Za-z0-9_.\-]+)\s*[:=]\s*(.*)$")


def classify(name: str) -> str:
    for rx in DROP_PATTERNS:
        if rx.search(name):
            return "DROP"
    for p in KEEP_PREFIXES:
        if name.startswith(p) or name == p:
            return "KEEP"
    return "REVIEW"


def scan(root: str):
    found = collections.defaultdict(lambda: {"verdict": "REVIEW", "files": set()})
    for base, dirs, files in os.walk(root):
        # skip .repo metadata and out/
        dirs[:] = [d for d in dirs if d not in (".repo", ".git", "out", "prebuilts")]
        for fn in files:
            exts = os.path.splitext(fn)[1]
            if exts not in SCAN_EXTS and fn not in SCAN_BASENAMES:
                continue
            path = os.path.join(base, fn)
            try:
                if os.path.getsize(path) > 4_000_000:
                    continue
                with open(path, "r", errors="ignore") as f:
                    for line in f:
                        line = line.strip()
                        if not line or line.startswith("#"):
                            continue
                        m = PROP_RE.match(line)
                        if not m:
                            continue
                        name = m.group(1)
                        v = classify(name)
                        rec = found[name]
                        rec["files"].add(os.path.relpath(path, root))
                        # KEEP wins over DROP for obvious protected names
                        if rec["verdict"] != "KEEP":
                            rec["verdict"] = v
            except OSError:
                continue
    return found


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    root, outdir = sys.argv[1], sys.argv[2]
    os.makedirs(outdir, exist_ok=True)
    found = scan(root)
    report = os.path.join(outdir, "props_report.tsv")
    drop = os.path.join(outdir, "props_to_remove.txt")
    overlay = os.path.join(outdir, "props_overlay.prop")
    nkeep = ndrop = nreview = 0
    drops = []
    with open(report, "w") as rf:
        rf.write("property\tverdict\tnfiles\n")
        for name in sorted(found):
            rec = found[name]
            v = rec["verdict"]
            if v == "KEEP": nkeep += 1
            elif v == "DROP":
                ndrop += 1
                drops.append(name)
            else: nreview += 1
            rf.write(f"{name}\t{v}\t{len(rec['files'])}\n")
    with open(drop, "w") as df:
        df.write("\n".join(drops) + ("\n" if drops else ""))
    with open(overlay, "w") as of:
        of.write("# droidless stripped property overlay (generated)\n")
        of.write("ro.droidless.name=droidless\n")
        of.write("ro.droidless.version=15\n")
        of.write("ro.droidless.minimal=1\n")
        of.write("ro.droidless.telemetry=0\n")
        of.write("ro.droidless.analytics=0\n")
    print(f"scanned {len(found)} distinct properties")
    print(f"  KEEP   {nkeep}")
    print(f"  DROP   {ndrop}")
    print(f"  REVIEW {nreview}")
    print(f"report  {report}")
    print(f"drops   {drop}")
    print(f"overlay {overlay}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
