using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Windows.Forms;

[assembly: AssemblyTitle("Sky Strike 3D — 2.0")]
[assembly: AssemblyProduct("Sky Strike 3D — 2.0")]
[assembly: AssemblyDescription("Sky Strike 3D — 2.0 Vulkan Flight & Air-Defense Combat Simulator")]
[assembly: AssemblyVersion("2.2.0.0")]
[assembly: AssemblyFileVersion("2.2.0.0")]

static class Program
{
    [STAThread]
    static int Main(string[] args)
    {
        try
        {
            string baseDir = AppDomain.CurrentDomain.BaseDirectory;
            string engineExe = Path.Combine(baseDir, "engine", "Godot_v4.7.2-stable_win64.exe");
            string projectDir = Path.Combine(baseDir, "project");
            string projectFile = Path.Combine(projectDir, "project.godot");

            if (!File.Exists(engineExe) || !File.Exists(projectFile))
            {
                MessageBox.Show(
                    "Не найдены файлы движка или проекта!\n\n" +
                    "Убедитесь, что папки 'engine' (Godot 4.7.2-stable) и 'project' лежат рядом с SkyStrike3D.exe.\n\n" +
                    "Путь: " + baseDir,
                    "Sky Strike 3D — 2.0",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Error
                );
                return 1;
            }

            string extraArgs = "";
            if (args != null && args.Length > 0)
            {
                for (int i = 0; i < args.Length; i++)
                {
                    string a = args[i];
                    extraArgs += a.Contains(" ") ? (" \"" + a + "\"") : (" " + a);
                }
            }

            var psi = new ProcessStartInfo
            {
                FileName = engineExe,
                Arguments = "--path \"" + projectDir + "\"" + extraArgs,
                WorkingDirectory = baseDir,
                UseShellExecute = false
            };
            Process.Start(psi);
            return 0;
        }
        catch (Exception ex)
        {
            MessageBox.Show(
                "Ошибка запуска Sky Strike 3D — 2.0:\n" + ex.Message,
                "Sky Strike 3D — 2.0",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error
            );
            return 2;
        }
    }
}
