using System;
using System.Diagnostics;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace QuietBar
{
    // Only run on a fresh, disposable Windows CI account without Spotify.
    internal static class Desktop
    {
        internal static void Smoke()
        {
            if (Environment.GetEnvironmentVariable("GITHUB_ACTIONS") != "true" ||
                Process.GetProcessesByName("Spotify").Length != 0)
                throw new InvalidOperationException("Expected an isolated Windows runner.");
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.SetUnhandledExceptionMode(UnhandledExceptionMode.ThrowException);
            using (var show = new EventWaitHandle(false, EventResetMode.AutoReset))
            using (var window = new Panel(false))
            using (var timer = new System.Windows.Forms.Timer { Interval = 500 })
            {
                int stage = 0;
                var clock = Stopwatch.StartNew();
                window.Start(show, true);
                timer.Tick += (sender, args) =>
                {
                    if (clock.ElapsedMilliseconds > 10000) throw new TimeoutException("Tray smoke");
                    if (stage == 0)
                    {
                        if (window.Visible) throw new Exception("Unexpected window at login");
                        show.Set();
                        stage++;
                    }
                    else if (stage == 1 && window.Visible)
                    {
                        var picker = window.Controls.OfType<ComboBox>().Single();
                        picker.SelectedIndex = 1;
                        if (Preferences.Language != 1) throw new Exception("Language persistence");
                        picker.SelectedIndex = 2;
                        if (Preferences.Language != 2) throw new Exception("English persistence");
                        var pause = window.Controls.OfType<Button>().Single(b => b.Text == "Pause and restore");
                        pause.PerformClick();
                        if (pause.Text != "Enable auto mute") throw new Exception("Pause");
                        pause.PerformClick();
                        window.Close();
                        if (window.Visible) throw new Exception("Close to tray");
                        show.Set();
                        stage++;
                    }
                    else if (stage == 2 && window.Visible)
                    {
                        stage++;
                        timer.Stop();
                        Application.Exit();
                    }
                };
                timer.Start();
                Application.Run();
                if (stage != 3) throw new Exception("Tray loop terminated early");
            }
            Console.WriteLine("Login, tray reopen, language changes, pause and exit passed.");
            Task.Run(() =>
            {
                try
                {
                    Audio.Visit(c => { throw new Exception("Unexpected Spotify audio"); });
                    Console.WriteLine("Read-only Core Audio enumeration passed.");
                }
                catch (System.Runtime.InteropServices.COMException ex)
                {
                    // Hosted servers can have no audio service.
                    Console.WriteLine("Core Audio unavailable on runner: " + ex.HResult.ToString("X"));
                }
            }).GetAwaiter().GetResult();
        }
    }
}
