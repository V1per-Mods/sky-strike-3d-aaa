"""
Builds the single-file autonomous SkyStrike3D_Setup.exe (SFX GUI installer)
and portable ZIP for GitHub Releases (v1.2.0).
"""
import os, struct, subprocess, sys, zipfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CSC = r"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
ICO = os.path.join(ROOT, "project", "assets", "branding", "icon.ico")
OUT_DIR = os.path.join(os.path.expanduser("~"), "Downloads")

STUB_EXE = os.path.join(os.environ.get("TEMP", "."), "SkyStrike3D_Setup_stub.exe")
PORTABLE_ZIP = os.path.join(OUT_DIR, "SkyStrike3D_AAA_v1.2_Full.zip")
SFX_SETUP_EXE = os.path.join(OUT_DIR, "SkyStrike3D_Setup.exe")

def compile_cs(src, out_exe, refs):
    cmd = [CSC, "/nologo", "/target:winexe", "/optimize+", "/platform:x64", f"/win32icon:{ICO}"]
    for r in refs:
        cmd.append(f"/reference:{r}")
    cmd += [f"/out:{out_exe}", src]
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        print(res.stdout)
        print(res.stderr)
        sys.exit(res.returncode)

print("1/3 Compiling SkyStrike3D.exe launcher & Setup SFX stub...")
compile_cs(
    os.path.join(ROOT, "tools", "SkyStrikeLauncher.cs"),
    os.path.join(ROOT, "SkyStrike3D.exe"),
    ["System.Windows.Forms.dll"],
)
compile_cs(
    os.path.join(ROOT, "tools", "SkyStrikeSetup.cs"),
    STUB_EXE,
    ["System.Windows.Forms.dll", "System.Drawing.dll", "System.IO.Compression.dll", "System.IO.Compression.FileSystem.dll"],
)

print("2/3 Packing clean game payload into Portable ZIP...")
if os.path.exists(PORTABLE_ZIP):
    os.remove(PORTABLE_ZIP)

root_files = [
    "SkyStrike3D.exe",
    "PLAY_SKY_STRIKE_3D.bat",
    "README_ДРУГУ.txt",
    "README.md",
    "LICENSE",
    "CREDITS.md",
]
count = 0
with zipfile.ZipFile(PORTABLE_ZIP, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
    for fn in root_files:
        fp = os.path.join(ROOT, fn)
        if os.path.isfile(fp):
            zf.write(fp, "SkyStrike3D-AAA/" + fn)
            count += 1
    for dname in ["engine", "project"]:
        base = os.path.join(ROOT, dname)
        for cur, dirs, files in os.walk(base):
            rel_root = os.path.relpath(cur, ROOT).replace("\\", "/")
            if rel_root == "project/.godot/editor" or rel_root.startswith("project/.godot/editor/"):
                continue
            dirs[:] = [d for d in dirs if not (rel_root == "project/.godot" and d == "editor")]
            for fn in files:
                fp = os.path.join(cur, fn)
                zf.write(fp, "SkyStrike3D-AAA/" + rel_root + "/" + fn)
                count += 1

zip_size = os.path.getsize(PORTABLE_ZIP)
print(f"    Portable ZIP ready: {count} files, {zip_size / (1024*1024):.1f} MB")

print("3/3 Assembling single-file autonomous SkyStrike3D_Setup.exe...")
if os.path.exists(SFX_SETUP_EXE):
    os.remove(SFX_SETUP_EXE)

stub_size = os.path.getsize(STUB_EXE)
CHUNK = 4 * 1024 * 1024
with open(SFX_SETUP_EXE, "wb") as out_f:
    with open(STUB_EXE, "rb") as sf:
        while True:
            b = sf.read(CHUNK)
            if not b: break
            out_f.write(b)
    with open(PORTABLE_ZIP, "rb") as zf_raw:
        while True:
            b = zf_raw.read(CHUNK)
            if not b: break
            out_f.write(b)
    # 24-byte trailer: magic 'SS3DSFX1' + uint64 zipOffset + uint64 zipLength
    out_f.write(b"SS3DSFX1" + struct.pack("<qq", stub_size, zip_size))

os.remove(STUB_EXE)
sfx_size = os.path.getsize(SFX_SETUP_EXE)
print(f"    Autonomous SFX installer ready: {SFX_SETUP_EXE} ({sfx_size / (1024*1024):.1f} MB)")
