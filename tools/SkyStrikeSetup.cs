using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("Sky Strike 3D — 2.3 New New Installer")]
[assembly: AssemblyProduct("Sky Strike 3D — 2.3 New New")]
[assembly: AssemblyDescription("Автономный установщик Sky Strike 3D — 2.3 New New Vulkan Edition")]
[assembly: AssemblyVersion("2.3.0.0")]
[assembly: AssemblyFileVersion("2.3.0.0")]

static class InstallerApp
{
    [STAThread]
    static int Main(string[] args)
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);

        // Silent automated test mode: --test-install <targetDir>
        if (args != null && args.Length >= 2 && args[0] == "--test-install")
        {
            try
            {
                InstallEngine.RunInstall(args[1], false, false, false, null);
                return 0;
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine(ex.ToString());
                return 1;
            }
        }

        Application.Run(new SetupForm());
        return 0;
    }
}

/// Zero-copy read-only window over a slice of a FileStream (reads appended ZIP directly without temp files!)
sealed class SubReadStream : Stream
{
    private readonly Stream _inner;
    private readonly long _offset;
    private readonly long _length;
    private long _pos;

    public SubReadStream(Stream inner, long offset, long length)
    {
        _inner = inner;
        _offset = offset;
        _length = length;
        _pos = 0;
        _inner.Position = _offset;
    }

    public override bool CanRead { get { return true; } }
    public override bool CanSeek { get { return true; } }
    public override bool CanWrite { get { return false; } }
    public override long Length { get { return _length; } }
    public override long Position
    {
        get { return _pos; }
        set { Seek(value, SeekOrigin.Begin); }
    }

    public override int Read(byte[] buffer, int offset, int count)
    {
        if (_pos >= _length) return 0;
        int toRead = (int)Math.Min(count, _length - _pos);
        if (_inner.Position != _offset + _pos) _inner.Position = _offset + _pos;
        int n = _inner.Read(buffer, offset, toRead);
        _pos += n;
        return n;
    }

    public override long Seek(long offset, SeekOrigin origin)
    {
        long next;
        switch (origin)
        {
            case SeekOrigin.Begin: next = offset; break;
            case SeekOrigin.Current: next = _pos + offset; break;
            case SeekOrigin.End: next = _length + offset; break;
            default: throw new ArgumentOutOfRangeException("origin");
        }
        if (next < 0) next = 0;
        if (next > _length) next = _length;
        _pos = next;
        _inner.Position = _offset + _pos;
        return _pos;
    }

    public override void Flush() { }
    public override void SetLength(long value) { throw new NotSupportedException(); }
    public override void Write(byte[] buffer, int offset, int count) { throw new NotSupportedException(); }
}

static class InstallEngine
{
    private static readonly byte[] Magic = Encoding.ASCII.GetBytes("SS3DSFX1"); // 8 bytes + Int64 offset + Int64 length = 24 bytes trailer

    public static bool TryFindEmbeddedZip(out string exePath, out long zipOffset, out long zipLength)
    {
        exePath = Process.GetCurrentProcess().MainModule.FileName;
        zipOffset = 0;
        zipLength = 0;
        try
        {
            using (var fs = new FileStream(exePath, FileMode.Open, FileAccess.Read, FileShare.Read))
            {
                if (fs.Length < 40) return false;
                fs.Seek(-24, SeekOrigin.End);
                byte[] tail = new byte[24];
                if (fs.Read(tail, 0, 24) != 24) return false;
                for (int i = 0; i < 8; i++)
                    if (tail[i] != Magic[i]) return false;
                long off = BitConverter.ToInt64(tail, 8);
                long len = BitConverter.ToInt64(tail, 16);
                if (off <= 0 || len <= 22 || off + len > fs.Length - 24) return false;
                zipOffset = off;
                zipLength = len;
                return true;
            }
        }
        catch { return false; }
    }

    public static string FindSourceFolder()
    {
        string baseDir = AppDomain.CurrentDomain.BaseDirectory;
        string sub1 = Path.Combine(baseDir, "SkyStrike3D");
        if (Directory.Exists(Path.Combine(sub1, "engine")) && Directory.Exists(Path.Combine(sub1, "project")))
            return sub1;
        string sub = Path.Combine(baseDir, "SkyStrike3D-AAA");
        if (Directory.Exists(Path.Combine(sub, "engine")) && Directory.Exists(Path.Combine(sub, "project")))
            return sub;
        if (Directory.Exists(Path.Combine(baseDir, "engine")) && Directory.Exists(Path.Combine(baseDir, "project")))
            return baseDir;
        return null;
    }

    public static string FindSourceZip()
    {
        string baseDir = AppDomain.CurrentDomain.BaseDirectory;
        foreach (string f in Directory.GetFiles(baseDir, "SkyStrike3D*.zip"))
            return f;
        return null;
    }

    private static void ExtractArchive(ZipArchive archive, string targetDir, Action<int, string> onProgress)
    {
        int total = Math.Max(1, archive.Entries.Count);
        int done = 0;
        long totalBytes = 0;
        foreach (var e in archive.Entries) totalBytes += Math.Max(1, e.Length);
        long doneBytes = 0;
        byte[] buf = new byte[1024 * 256];

        foreach (var entry in archive.Entries)
        {
            done++;
            string fullName = entry.FullName.Replace('/', '\\');
            string rel = fullName;
            if (rel.StartsWith("SkyStrike3D\\", StringComparison.OrdinalIgnoreCase))
                rel = rel.Substring("SkyStrike3D\\".Length);
            else if (rel.StartsWith("SkyStrike3D-AAA\\", StringComparison.OrdinalIgnoreCase))
                rel = rel.Substring("SkyStrike3D-AAA\\".Length);

            if (string.IsNullOrEmpty(rel) || rel.Equals("SkyStrike3D_Setup.exe", StringComparison.OrdinalIgnoreCase))
            {
                doneBytes += Math.Max(1, entry.Length);
                continue;
            }

            string targetFull = Path.GetFullPath(targetDir).TrimEnd('\\') + "\\";
            string dstPath = Path.GetFullPath(Path.Combine(targetDir, rel));
            if (!dstPath.StartsWith(targetFull, StringComparison.OrdinalIgnoreCase))
                continue;
            if (rel.EndsWith("\\"))
            {
                Directory.CreateDirectory(dstPath);
            }
            else
            {
                string dstSub = Path.GetDirectoryName(dstPath);
                if (!Directory.Exists(dstSub)) Directory.CreateDirectory(dstSub);
                using (var src = entry.Open())
                using (var dst = new FileStream(dstPath, FileMode.Create, FileAccess.Write, FileShare.None, buf.Length))
                {
                    int r;
                    while ((r = src.Read(buf, 0, buf.Length)) > 0)
                    {
                        dst.Write(buf, 0, r);
                        doneBytes += r;
                        if (onProgress != null && entry.Length > 4 * 1024 * 1024)
                        {
                            int p = 3 + (int)(87.0 * Math.Min(doneBytes, totalBytes) / Math.Max(1, totalBytes));
                            onProgress(p, "Распаковка: " + Path.GetFileName(rel));
                        }
                    }
                }
            }

            if (onProgress != null && (done % 4 == 0 || done == total))
            {
                int pct = 3 + (int)(87.0 * Math.Min(doneBytes, totalBytes) / Math.Max(1, totalBytes));
                onProgress(pct, "Распаковка (" + done + "/" + total + "): " + rel);
            }
        }
    }

    public static void RunInstall(string targetDir, bool desktopShortcut, bool startMenuShortcut, bool registerUninstall, Action<int, string> onProgress)
    {
        if (string.IsNullOrWhiteSpace(targetDir))
            throw new Exception("Не указана папка установки.");

        Directory.CreateDirectory(targetDir);

        string selfExe;
        long zOff, zLen;
        if (TryFindEmbeddedZip(out selfExe, out zOff, out zLen))
        {
            if (onProgress != null) onProgress(2, "Открытие встроенного архива игры...");
            using (var fs = new FileStream(selfExe, FileMode.Open, FileAccess.Read, FileShare.Read, 1024 * 256))
            using (var sub = new SubReadStream(fs, zOff, zLen))
            using (var archive = new ZipArchive(sub, ZipArchiveMode.Read, true))
            {
                ExtractArchive(archive, targetDir, onProgress);
            }
        }
        else
        {
            string srcFolder = FindSourceFolder();
            string srcZip = FindSourceZip();
            if (srcFolder != null)
            {
                if (!string.Equals(Path.GetFullPath(srcFolder).TrimEnd('\\'), Path.GetFullPath(targetDir).TrimEnd('\\'), StringComparison.OrdinalIgnoreCase))
                {
                    string[] allFiles = Directory.GetFiles(srcFolder, "*", SearchOption.AllDirectories);
                    int total = Math.Max(1, allFiles.Length);
                    for (int i = 0; i < allFiles.Length; i++)
                    {
                        string srcFile = allFiles[i];
                        string rel = srcFile.Substring(srcFolder.Length).TrimStart('\\', '/');
                        string dstFile = Path.Combine(targetDir, rel);
                        string dstSub = Path.GetDirectoryName(dstFile);
                        if (!Directory.Exists(dstSub)) Directory.CreateDirectory(dstSub);
                        File.Copy(srcFile, dstFile, true);
                        if (onProgress != null && (i % 4 == 0 || i == total - 1))
                        {
                            int pct = 3 + (int)(87.0 * (i + 1) / total);
                            onProgress(pct, "Копирование (" + (i + 1) + "/" + total + "): " + rel);
                        }
                    }
                }
            }
            else if (srcZip != null)
            {
                using (var archive = ZipFile.OpenRead(srcZip))
                    ExtractArchive(archive, targetDir, onProgress);
            }
            else
            {
                throw new Exception(
                    "Не найден пакет файлов игры!\n\n" +
                    "Скачайте полный установщик SkyStrike3D_Setup.exe со страницы GitHub Releases."
                );
            }
        }

        // If upgrading an older v1.x installation in-place, clean legacy Godot 4.3 executables
        try
        {
            string engDir = Path.Combine(targetDir, "engine");
            if (Directory.Exists(engDir))
            {
                foreach (string oldEng in Directory.GetFiles(engDir, "Godot_v4.3*.exe"))
                {
                    try { File.Delete(oldEng); } catch { }
                }
            }
        }
        catch { }

        // Write clean Uninstall script inside targetDir
        string uninstBat = Path.Combine(targetDir, "Uninstall_SkyStrike3D.bat");
        File.WriteAllText(uninstBat,
            "@echo off\r\n" +
            "chcp 65001 >nul\r\n" +
            "title Удаление Sky Strike 3D — 2.3 New\r\n" +
            "echo Удаление ярлыков и записи реестра Sky Strike 3D — 2.3 New...\r\n" +
            "del /q \"%USERPROFILE%\\Desktop\\Sky Strike 3D.lnk\" 2>nul\r\n" +
            "rmdir /s /q \"%APPDATA%\\Microsoft\\Windows\\Start Menu\\Programs\\Sky Strike 3D\" 2>nul\r\n" +
            "reg delete \"HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\SkyStrike3D\" /f >nul 2>&1\r\n" +
            "reg delete \"HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\SkyStrike3D-AAA\" /f >nul 2>&1\r\n" +
            "echo.\r\n" +
            "echo Ярлыки удалены! Чтобы полностью очистить диск, удалите папку:\r\n" +
            "echo   %~dp0\r\n" +
            "pause\r\n",
            Encoding.UTF8
        );

        string exePath = Path.Combine(targetDir, "SkyStrike3D.exe");
        string icoPath = Path.Combine(targetDir, "project", "assets", "branding", "icon.ico");
        if (!File.Exists(icoPath)) icoPath = exePath;

        if (desktopShortcut && File.Exists(exePath))
        {
            if (onProgress != null) onProgress(93, "Создание ярлыка на Рабочем столе...");
            string desktop = Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);
            CreateShortcut(Path.Combine(desktop, "Sky Strike 3D.lnk"), exePath, targetDir, icoPath, "Sky Strike 3D — 2.3 New (Godot 4.7.2 Vulkan)");
        }

        if (startMenuShortcut && File.Exists(exePath))
        {
            if (onProgress != null) onProgress(96, "Создание ярлыков в меню «Пуск»...");
            string sm = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs), "Sky Strike 3D");
            Directory.CreateDirectory(sm);
            CreateShortcut(Path.Combine(sm, "Sky Strike 3D.lnk"), exePath, targetDir, icoPath, "Sky Strike 3D — 2.3 New (Godot 4.7.2 Vulkan)");
            string batPath = Path.Combine(targetDir, "PLAY_SKY_STRIKE_3D.bat");
            if (File.Exists(batPath))
                CreateShortcut(Path.Combine(sm, "Sky Strike 3D (BAT запуск).lnk"), batPath, targetDir, icoPath, "Запуск через BAT");
            CreateShortcut(Path.Combine(sm, "Удалить Sky Strike 3D.lnk"), uninstBat, targetDir, icoPath, "Удалить ярлыки Sky Strike 3D");
        }

        if (registerUninstall && File.Exists(exePath))
        {
            try
            {
                if (onProgress != null) onProgress(98, "Регистрация в списке программ Windows...");
                using (var key = Registry.CurrentUser.CreateSubKey(@"Software\Microsoft\Windows\CurrentVersion\Uninstall\SkyStrike3D"))
                {
                    if (key != null)
                    {
                        key.SetValue("DisplayName", "Sky Strike 3D — 2.3 New New");
                        key.SetValue("DisplayVersion", "2.3 New");
                        key.SetValue("Publisher", "V1per-Mods (Open-Source)");
                        key.SetValue("DisplayIcon", icoPath);
                        key.SetValue("InstallLocation", targetDir);
                        key.SetValue("UninstallString", "\"" + uninstBat + "\"");
                        key.SetValue("EstimatedSize", 560000, RegistryValueKind.DWord);
                        key.SetValue("NoModify", 1, RegistryValueKind.DWord);
                        key.SetValue("NoRepair", 1, RegistryValueKind.DWord);
                    }
                }
            }
            catch { }
        }

        if (onProgress != null) onProgress(100, "Установка успешно завершена!");
    }

    static void CreateShortcut(string lnkPath, string targetPath, string workDir, string iconPath, string desc)
    {
        Type t = Type.GetTypeFromProgID("WScript.Shell");
        if (t == null) return;
        object shell = Activator.CreateInstance(t);
        object sc = t.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, shell, new object[] { lnkPath });
        Type st = sc.GetType();
        st.InvokeMember("TargetPath", BindingFlags.SetProperty, null, sc, new object[] { targetPath });
        st.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, sc, new object[] { workDir });
        st.InvokeMember("IconLocation", BindingFlags.SetProperty, null, sc, new object[] { iconPath + ",0" });
        st.InvokeMember("Description", BindingFlags.SetProperty, null, sc, new object[] { desc });
        st.InvokeMember("Save", BindingFlags.InvokeMethod, null, sc, null);
        Marshal.FinalReleaseComObject(sc);
        Marshal.FinalReleaseComObject(shell);
    }
}

class SetupForm : Form
{
    TextBox txtPath;
    CheckBox chkDesktop;
    CheckBox chkStartMenu;
    CheckBox chkLaunch;
    ProgressBar progress;
    Label lblStatus;
    Label lblMode;
    Button btnInstall;
    Button btnBrowse;
    Button btnClose;
    bool installing = false;
    bool finished = false;

    public SetupForm()
    {
        Text = "Установка Sky Strike 3D — 2.3 New New";
        Size = new Size(575, 430);
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = Color.FromArgb(13, 20, 33);
        ForeColor = Color.FromArgb(232, 240, 250);
        Font = new Font("Segoe UI", 9.5f);
        try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }

        var banner = new Panel { Dock = DockStyle.Top, Height = 92, BackColor = Color.FromArgb(17, 33, 58) };
        var accentLine = new Panel { Dock = DockStyle.Bottom, Height = 2, BackColor = Color.FromArgb(62, 188, 255) };
        banner.Controls.Add(accentLine);

        var lblTitle = new Label
        {
            Text = "✈  SKY STRIKE 3D — 2.0",
            Font = new Font("Segoe UI", 17.5f, FontStyle.Bold),
            ForeColor = Color.FromArgb(255, 206, 112),
            Location = new Point(22, 16),
            AutoSize = true
        };
        var lblSub = new Label
        {
            Text = "Godot 4.7.2 Vulkan · 12 самолётов 1:1 · 16 ЗРК · Пустыня 84×84 км · Онлайн 1v1 / 6×6",
            Font = new Font("Segoe UI", 8.6f),
            ForeColor = Color.FromArgb(215, 224, 236),
            Location = new Point(24, 54),
            AutoSize = true
        };
        banner.Controls.Add(lblTitle);
        banner.Controls.Add(lblSub);
        Controls.Add(banner);

        string sExe; long zO, zL;
        bool isSfx = InstallEngine.TryFindEmbeddedZip(out sExe, out zO, out zL);
        lblMode = new Label
        {
            Text = isSfx
                ? string.Format("● Полный автономный установщик 2.3 New ({0:0.0} МБ) · Нужно ~750 МБ на диске · Без прав админа", zL / (1024.0 * 1024.0))
                : "● Установщик 2.3 New · Нужно ~750 МБ на диске · Лицензия GNU GPL v3.0",
            Font = new Font("Segoe UI", 8.3f),
            ForeColor = Color.FromArgb(135, 198, 235),
            Location = new Point(24, 104),
            AutoSize = true
        };
        Controls.Add(lblMode);

        var lblDir = new Label
        {
            Text = "Папка установки игры:",
            Location = new Point(24, 130),
            AutoSize = true
        };
        Controls.Add(lblDir);

        txtPath = new TextBox
        {
            Text = @"C:\Games\SkyStrike3D",
            Location = new Point(24, 154),
            Size = new Size(418, 26),
            BackColor = Color.FromArgb(22, 33, 52),
            ForeColor = Color.White,
            BorderStyle = BorderStyle.FixedSingle
        };
        Controls.Add(txtPath);

        btnBrowse = new Button
        {
            Text = "Обзор...",
            Location = new Point(452, 153),
            Size = new Size(94, 27),
            FlatStyle = FlatStyle.Flat,
            BackColor = Color.FromArgb(30, 50, 78),
            ForeColor = Color.White
        };
        btnBrowse.FlatAppearance.BorderColor = Color.FromArgb(72, 142, 200);
        btnBrowse.Click += (s, e) =>
        {
            using (var fbd = new FolderBrowserDialog())
            {
                fbd.Description = "Выберите папку для установки Sky Strike 3D — 2.3 New";
                fbd.SelectedPath = txtPath.Text;
                if (fbd.ShowDialog() == DialogResult.OK)
                    txtPath.Text = fbd.SelectedPath.EndsWith("SkyStrike3D", StringComparison.OrdinalIgnoreCase)
                        ? fbd.SelectedPath
                        : Path.Combine(fbd.SelectedPath, "SkyStrike3D");
            }
        };
        Controls.Add(btnBrowse);

        chkDesktop = new CheckBox
        {
            Text = "Создать ярлык на Рабочем столе (SkyStrike3D.exe)",
            Checked = true,
            Location = new Point(26, 196),
            AutoSize = true
        };
        chkStartMenu = new CheckBox
        {
            Text = "Создать ярлыки в меню «Пуск» (EXE + BAT запуск + удаление)",
            Checked = true,
            Location = new Point(26, 224),
            AutoSize = true
        };
        chkLaunch = new CheckBox
        {
            Text = "Запустить Sky Strike 3D сразу после установки",
            Checked = true,
            Location = new Point(26, 252),
            AutoSize = true
        };
        Controls.Add(chkDesktop);
        Controls.Add(chkStartMenu);
        Controls.Add(chkLaunch);

        lblStatus = new Label
        {
            Text = "Готово к установке. Оба запуска (EXE и BAT) и лицензии будут скопированы в папку игры.",
            Location = new Point(24, 290),
            Size = new Size(522, 22),
            ForeColor = Color.FromArgb(148, 228, 186)
        };
        Controls.Add(lblStatus);

        progress = new ProgressBar
        {
            Location = new Point(24, 316),
            Size = new Size(522, 20),
            Minimum = 0,
            Maximum = 100,
            Value = 0
        };
        Controls.Add(progress);

        btnInstall = new Button
        {
            Text = "🚀 УСТАНОВИТЬ ИГРУ",
            Location = new Point(24, 348),
            Size = new Size(380, 36),
            FlatStyle = FlatStyle.Flat,
            BackColor = Color.FromArgb(22, 134, 86),
            ForeColor = Color.White,
            Font = new Font("Segoe UI", 10f, FontStyle.Bold)
        };
        btnInstall.FlatAppearance.BorderColor = Color.FromArgb(64, 214, 146);
        btnInstall.Click += OnInstallClick;
        Controls.Add(btnInstall);

        btnClose = new Button
        {
            Text = "Отмена",
            Location = new Point(416, 348),
            Size = new Size(130, 36),
            FlatStyle = FlatStyle.Flat,
            BackColor = Color.FromArgb(44, 52, 66),
            ForeColor = Color.White
        };
        btnClose.FlatAppearance.BorderColor = Color.FromArgb(95, 110, 130);
        btnClose.Click += (s, e) => { if (!installing) Close(); };
        Controls.Add(btnClose);
    }

    void OnInstallClick(object sender, EventArgs e)
    {
        if (finished)
        {
            string exe = Path.Combine(txtPath.Text.Trim(), "SkyStrike3D.exe");
            if (File.Exists(exe))
                Process.Start(new ProcessStartInfo { FileName = exe, WorkingDirectory = txtPath.Text.Trim(), UseShellExecute = true });
            Close();
            return;
        }
        if (installing) return;

        string target = txtPath.Text.Trim();
        bool desk = chkDesktop.Checked;
        bool sm = chkStartMenu.Checked;
        bool launch = chkLaunch.Checked;

        installing = true;
        btnInstall.Enabled = false;
        btnBrowse.Enabled = false;
        btnClose.Enabled = false;
        txtPath.Enabled = false;

        ThreadPool.QueueUserWorkItem(_ =>
        {
            try
            {
                InstallEngine.RunInstall(target, desk, sm, true, (pct, msg) =>
                {
                    if (!IsHandleCreated) return;
                    BeginInvoke((Action)(() =>
                    {
                        progress.Value = Math.Max(0, Math.Min(100, pct));
                        lblStatus.Text = msg;
                    }));
                });

                BeginInvoke((Action)(() =>
                {
                    installing = false;
                    finished = true;
                    btnInstall.Enabled = true;
                    btnClose.Enabled = true;
                    btnInstall.Text = "▶ ЗАПУСТИТЬ SKY STRIKE 3D";
                    btnClose.Text = "Готово";
                    lblStatus.ForeColor = Color.FromArgb(88, 245, 152);
                    lblStatus.Text = "✅ Игра установлена в " + target;
                    if (launch)
                    {
                        string exe = Path.Combine(target, "SkyStrike3D.exe");
                        if (File.Exists(exe))
                            Process.Start(new ProcessStartInfo { FileName = exe, WorkingDirectory = target, UseShellExecute = true });
                        Close();
                    }
                }));
            }
            catch (Exception ex)
            {
                BeginInvoke((Action)(() =>
                {
                    installing = false;
                    btnInstall.Enabled = true;
                    btnBrowse.Enabled = true;
                    btnClose.Enabled = true;
                    txtPath.Enabled = true;
                    lblStatus.ForeColor = Color.FromArgb(255, 110, 96);
                    lblStatus.Text = "❌ Ошибка: " + ex.Message;
                    MessageBox.Show(ex.Message, "Ошибка установки", MessageBoxButtons.OK, MessageBoxIcon.Error);
                }));
            }
        });
    }
}
