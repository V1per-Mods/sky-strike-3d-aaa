"""
Builds the single-file autonomous SkyStrike3D_Setup.exe (SFX GUI installer),
native SkyStrike3D.exe launcher, and SHA256SUMS.txt for GitHub Releases (v2.3).
Usage:
    python tools/build_release.py [--src "C:\\GAMES\\SkyStrike3D-AAA 2.0"] [--out "C:\\path\\to\\out"]
"""
import argparse, hashlib, os, shutil, struct, subprocess, sys, zipfile

CSC = r"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
SKIP_ROOT_FILES = {"Uninstall_SkyStrike3D.bat"}

def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        while True:
            b = f.read(4 * 1024 * 1024)
            if not b:
                break
            h.update(b)
    return h.hexdigest()

def compile_cs(src, out_exe, ico, refs):
    cmd = [CSC, "/nologo", "/target:winexe", "/optimize+", "/platform:x64", "/utf8output", f"/win32icon:{ico}"]
    for r in refs:
        cmd.append(f"/reference:{r}")
    cmd += [f"/out:{out_exe}", src]
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        print(res.stdout)
        print(res.stderr)
        sys.exit(res.returncode)

def main():
    default_root = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=default_root, help="Game directory containing engine/ and project/")
    ap.add_argument("--tools", default=os.path.dirname(os.path.abspath(__file__)), help="Directory containing C# sources")
    ap.add_argument("--out", default=os.path.join(os.path.expanduser("~"), "Downloads"), help="Output directory")
    ap.add_argument("--keep-zip", action="store_true", help="Keep intermediate portable ZIP alongside Setup EXE")
    args = ap.parse_args()

    src_root = os.path.abspath(args.src)
    tools_dir = os.path.abspath(args.tools)
    out_dir = os.path.abspath(args.out)
    os.makedirs(out_dir, exist_ok=True)

    ico = os.path.join(src_root, "project", "assets", "branding", "icon.ico")
    stub_exe = os.path.join(out_dir, "_SkyStrike3D_Setup_stub.exe")
    portable_zip = os.path.join(out_dir, "SkyStrike3D_2.3.5_Portable.zip")
    sfx_setup_exe = os.path.join(out_dir, "SkyStrike3D_Setup.exe")
    launcher_exe = os.path.join(src_root, "SkyStrike3D.exe")
    launcher2_exe = os.path.join(src_root, "SkyStrike3D_2.0.exe")

    print("1/4 Compiling SkyStrike3D.exe launcher & Setup SFX stub (v2.3)...")
    compile_cs(
        os.path.join(tools_dir, "SkyStrikeLauncher.cs"),
        launcher_exe,
        ico,
        ["System.Windows.Forms.dll"],
    )
    if os.path.exists(launcher2_exe):
        shutil.copy2(launcher_exe, launcher2_exe)

    compile_cs(
        os.path.join(tools_dir, "SkyStrikeSetup.cs"),
        stub_exe,
        ico,
        ["System.Windows.Forms.dll", "System.Drawing.dll", "System.IO.Compression.dll", "System.IO.Compression.FileSystem.dll"],
    )

    print("2/4 Packing clean Sky Strike 3D — 2.3 payload into ZIP...")
    if os.path.exists(portable_zip):
        os.remove(portable_zip)

    root_files = [
        "SkyStrike3D.exe",
        "PLAY_SKY_STRIKE_3D.bat",
        "СИСТЕМНЫЕ_ТРЕБОВАНИЯ.txt",
        "README.md",
        "SYSTEM_REQUIREMENTS.md",
        "LICENSE",
        "CREDITS.md",
    ]
    count = 0
    with zipfile.ZipFile(portable_zip, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
        for fn in root_files:
            fp = os.path.join(src_root, fn)
            if os.path.isfile(fp) and fn not in SKIP_ROOT_FILES:
                zf.write(fp, "SkyStrike3D/" + fn)
                count += 1
        for dname in ["engine", "project"]:
            base = os.path.join(src_root, dname)
            for cur, dirs, files in os.walk(base):
                rel_root = os.path.relpath(cur, src_root).replace("\\", "/")
                if rel_root == "project/.godot/editor" or rel_root.startswith("project/.godot/editor/"):
                    continue
                dirs[:] = sorted(d for d in dirs if not (rel_root == "project/.godot" and d == "editor"))
                for fn in sorted(files):
                    if fn.endswith((".tmp", ".bak", ".log")):
                        continue
                    fp = os.path.join(cur, fn)
                    zf.write(fp, "SkyStrike3D/" + rel_root + "/" + fn)
                    count += 1

    zip_size = os.path.getsize(portable_zip)
    print(f"    Payload ZIP ready: {count} files, {zip_size / (1024 * 1024):.1f} MB")

    print("3/4 Assembling single-file autonomous SkyStrike3D_Setup.exe...")
    if os.path.exists(sfx_setup_exe):
        os.remove(sfx_setup_exe)

    stub_size = os.path.getsize(stub_exe)
    chunk = 4 * 1024 * 1024
    with open(sfx_setup_exe, "wb") as out_f:
        with open(stub_exe, "rb") as sf:
            while True:
                b = sf.read(chunk)
                if not b:
                    break
                out_f.write(b)
        with open(portable_zip, "rb") as zf_raw:
            while True:
                b = zf_raw.read(chunk)
                if not b:
                    break
                out_f.write(b)
        # 24-byte trailer: magic 'SS3DSFX1' + int64 zipOffset + int64 zipLength
        out_f.write(b"SS3DSFX1" + struct.pack("<qq", stub_size, zip_size))

    os.remove(stub_exe)
    sfx_size = os.path.getsize(sfx_setup_exe)
    print(f"    SFX installer ready: {sfx_setup_exe} ({sfx_size / (1024 * 1024):.1f} MB)")

    print("4/4 Writing SHA256SUMS.txt...")
    sums_path = os.path.join(out_dir, "SHA256SUMS.txt")
    lines = [f"{sha256_file(sfx_setup_exe)}  SkyStrike3D_Setup.exe"]
    if args.keep_zip:
        lines.append(f"{sha256_file(portable_zip)}  SkyStrike3D_2.3.5_Portable.zip")
    else:
        os.remove(portable_zip)
    with open(sums_path, "w", encoding="utf-8", newline="\n") as sf:
        sf.write("\n".join(lines) + "\n")
    for l in lines:
        print("   ", l)

if __name__ == "__main__":
    main()
