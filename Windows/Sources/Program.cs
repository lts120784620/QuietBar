using System;
using System.Diagnostics;
using System.Drawing;
using System.Linq;
using System.Reflection;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;

[assembly: AssemblyTitle("QuietBar")]
[assembly: AssemblyProduct("QuietBar")]
[assembly: AssemblyVersion("1.1.0.0")]
[assembly: AssemblyFileVersion("1.1.0.0")]

namespace QuietBar
{
    internal static class Program
    {
        [STAThread]
        static int Main(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            if (args.Length == 2 && args[0] == "--preview")
            {
                using (var window = new Panel(true))
                    window.Preview(args[1]);
                return 0;
            }
            using (var signal = new EventWaitHandle(false, EventResetMode.AutoReset, @"Local\QuietBar.Show", out bool first))
            {
                if (!first) { signal.Set(); return 0; }
                using (var window = new Panel(false))
                {
                    window.Start(signal, args.Contains("--login"));
                    Application.Run();
                }
            }
            return 0;
        }
    }

    internal sealed class Panel : Form
    {
        readonly Color teal = Color.FromArgb(11, 108, 89);
        readonly Color ink = Color.FromArgb(17, 42, 55);
        readonly Color secondary = Color.FromArgb(76, 96, 107);
        readonly Label subtitle, state, hint, language, footer;
        readonly Button pause, test, done;
        readonly ComboBox picker = new ComboBox();
        readonly CheckBox startup = new CheckBox();
        readonly NotifyIcon tray = new NotifyIcon();
        readonly ContextMenuStrip menu = new ContextMenuStrip();
        readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer();
        readonly Engine engine;
        readonly Player player = new Player();
        readonly Stopwatch clock = Stopwatch.StartNew();
        readonly object gate = new object();
        readonly bool preview;
        Status current = Status.Offline;
        volatile bool monitoring = true, quitting;
        bool busy, updating, tryTest;
        int choice;

        internal Panel(bool preview)
        {
            this.preview = preview;
            if (!preview)
            {
                engine = new Engine(Preferences.ReadRecovery(), Preferences.SaveRecovery);
                choice = Preferences.Language;
            }
            Text = "QuietBar";
            Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            AutoScaleMode = AutoScaleMode.Dpi;
            AutoScaleDimensions = new SizeF(96, 96);
            Font = new Font("Segoe UI", 10);
            BackColor = Color.White;
            StartPosition = FormStartPosition.CenterScreen;
            FormBorderStyle = FormBorderStyle.FixedSingle;
            MaximizeBox = false;
            ClientSize = new Size(500, 416);
            var banner = new System.Windows.Forms.Panel { BackColor = ink, Bounds = new Rectangle(0, 0, 500, 104) };
            Controls.Add(banner);
            banner.Paint += (s, e) =>
            {
                float scale = banner.Width / 500f;
                e.Graphics.ScaleTransform(scale, scale);
                e.Graphics.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
                using (var pen = new Pen(Color.FromArgb(123, 238, 199), 5))
                {
                    pen.StartCap = pen.EndCap = System.Drawing.Drawing2D.LineCap.Round;
                    int i = 0;
                    foreach (int h in new[] { 4, 9, 5, 14, 23, 10, 16, 28, 17, 9, 14, 6, 3, 1, 1, 1 })
                    {
                        int x = 311 + i++ * 10;
                        int v = current == Status.Muted || current == Status.Testing ? 1 : h;
                        e.Graphics.DrawLine(pen, x, 52 - v, x, 52 + v);
                    }
                }
            };
            Label brand = Caption(banner, 26, 13, 260, 48, 23, true, Color.White);
            brand.Text = "QuietBar";
            subtitle = Caption(banner, 29, 61, 276, 28, 10, false, Color.FromArgb(181, 224, 221));
            state = Caption(this, 26, 120, 450, 30, 12, true, teal);
            hint = Caption(this, 26, 154, 448, 53, 10, false, secondary);
            pause = ActionButton(26, 213, 216, true, (s, e) => Toggle());
            test = ActionButton(254, 213, 220, false, (s, e) => Test());
            language = Caption(this, 26, 274, 200, 30, 10, true, ink);
            picker.DropDownStyle = ComboBoxStyle.DropDownList;
            picker.SetBounds(254, 274, 220, 32);
            picker.SelectedIndexChanged += (s, e) =>
            {
                if (updating || picker.SelectedIndex < 0) return;
                choice = picker.SelectedIndex;
                if (!preview) Preferences.Language = choice;
                Translate();
            };
            Controls.Add(picker);
            startup.SetBounds(29, 312, 431, 31);
            startup.ForeColor = ink;
            startup.Click += (s, e) => SetLogin(startup.Checked);
            Controls.Add(startup);
            footer = Caption(this, 26, 364, 320, 32, 9, false, secondary);
            done = ActionButton(354, 357, 120, false, (s, e) => Hide());
            AcceptButton = done;
            tray.Icon = Icon;
            tray.DoubleClick += (s, e) => Present();
            tray.ContextMenuStrip = menu;
            menu.Opening += (s, e) => { if (!preview) SyncLogin(); };
            Translate();
        }

        Label Caption(Control owner, int x, int y, int w, int h, float size, bool bold, Color color)
        {
            var label = new Label {
                Bounds = new Rectangle(x, y, w, h), ForeColor = color, TextAlign = ContentAlignment.MiddleLeft,
                Font = new Font("Segoe UI", size, bold ? FontStyle.Bold : FontStyle.Regular)
            };
            owner.Controls.Add(label);
            return label;
        }

        Button ActionButton(int x, int y, int width, bool primary, EventHandler action)
        {
            var b = new Button { Bounds = new Rectangle(x, y, width, 39), FlatStyle = FlatStyle.Flat,
                BackColor = primary ? teal : Color.White, ForeColor = primary ? Color.White : ink,
                Cursor = Cursors.Hand };
            b.FlatAppearance.BorderColor = primary ? teal : Color.FromArgb(198, 211, 217);
            b.Click += action;
            Controls.Add(b);
            return b;
        }

        string T(string en, string cn) => Preferences.Chinese(choice) ? cn : en;

        void Translate()
        {
            updating = true;
            subtitle.Text = T("Automatic mute for Spotify", "为 Spotify 自动静音广告");
            hint.Text = T("Play a song in Spotify on this PC to test. Closing this window keeps QuietBar running in the notification area.",
                          "请在本机 Spotify 播放歌曲后测试。关闭窗口后，QuietBar 会留在系统托盘，双击图标可重新打开。");
            language.Text = T("Language", "语言");
            picker.AccessibleName = language.Text;
            picker.Items.Clear();
            picker.Items.AddRange(new[] { T("System", "跟随系统"), "简体中文", "English" });
            picker.SelectedIndex = choice;
            updating = false;
            startup.Text = T("Launch at login", "登录时启动");
            pause.Text = monitoring ? T("Pause and restore", "暂停并恢复音量") : T("Enable auto mute", "启用自动静音");
            test.Text = T("Test mute for 2 seconds", "测试静音 2 秒");
            footer.Text = "v1.1.0   ·   " + T("Only Spotify audio is affected", "仅调节 Spotify 会话");
            done.Text = T("Done", "完成");
            while (menu.Items.Count > 0) menu.Items[0].Dispose();
            menu.Items.Add("QuietBar   v1.1.0").Enabled = false;
            menu.Items.Add("").Enabled = false;
            menu.Items.Add(new ToolStripSeparator());
            menu.Items.Add(T("Settings…", "设置…"), null, (s, e) => Present());
            menu.Items.Add(pause.Text, null, (s, e) => Toggle());
            menu.Items.Add(test.Text, null, (s, e) => Test());
            menu.Items.Add(startup.Text, null, (s, e) => SetLogin(!startup.Checked));
            var languages = new ToolStripMenuItem(language.Text);
            for (int i = 0; i < picker.Items.Count; i++)
            {
                int index = i;
                var option = new ToolStripMenuItem(picker.Items[i].ToString()) { Checked = index == choice };
                option.Click += (s, e) => BeginInvoke((Action)(() => picker.SelectedIndex = index));
                languages.DropDownItems.Add(option);
            }
            menu.Items.Add(languages);
            menu.Items.Add(new ToolStripSeparator());
            menu.Items.Add(T("Quit QuietBar", "退出 QuietBar"), null, (s, e) => CloseApp());
            if (!preview) SyncLogin();
            Render(current);
        }

        void SyncLogin()
        {
            startup.Checked = Preferences.AtLogin;
            ((ToolStripMenuItem)menu.Items[6]).Checked = startup.Checked;
        }

        void SetLogin(bool enabled)
        {
            if (preview) return;
            try { Preferences.AtLogin = enabled; }
            catch (Exception) { MessageBox.Show(T("Could not change launch at login.", "无法更新登录启动设置。"), Text); }
            SyncLogin();
        }

        void Render(Status value)
        {
            current = value;
            string text;
            switch (value)
            {
                case Status.Music: text = T("Music playing", "正在播放音乐"); break;
                case Status.Idle: text = T("Waiting for playback", "等待播放"); break;
                case Status.Unknown: text = T("Waiting for track info", "等待曲目信息"); break;
                case Status.Muted: text = T("Ad muted", "广告已静音"); break;
                case Status.AlreadyMuted: text = T("Spotify is already muted", "Spotify 已经静音"); break;
                case Status.Manual: text = T("Keeping your manual volume", "保留手动音量"); break;
                case Status.Paused: text = T("Auto mute paused", "自动静音已暂停"); break;
                case Status.Testing: text = T("Testing mute for 2 seconds", "正在测试静音 2 秒"); break;
                case Status.NoAudio: text = T("Play Spotify on this PC first", "请先在本机播放 Spotify"); break;
                case Status.Error: text = T("Check Spotify and your audio device", "请检查 Spotify 和音频设备"); break;
                default: text = T("Waiting for Spotify", "等待 Spotify 启动"); break;
            }
            state.Text = menu.Items[1].Text = text;
            tray.Text = "QuietBar · " + text;
            test.Enabled = menu.Items[5].Enabled = monitoring && value != Status.Testing && value != Status.Muted;
            Controls[0].Invalidate();
        }

        void Present() { Show(); WindowState = FormWindowState.Normal; Activate(); }
        void Toggle()
        {
            monitoring = !monitoring;
            tryTest = false;
            pause.Text = monitoring ? T("Pause and restore", "暂停并恢复音量") : T("Enable auto mute", "启用自动静音");
            menu.Items[4].Text = pause.Text;
            Poll();
        }
        void Test() { if (test.Enabled) { tryTest = true; Poll(); } }

        internal void Start(EventWaitHandle signal, bool quiet)
        {
            var handle = Handle;
            tray.Visible = true;
            if (!quiet) Present();
            timer.Interval = 250;
            timer.Tick += (s, e) => { if (signal.WaitOne(0)) Present(); if (clock.ElapsedMilliseconds >= next) Poll(); };
            timer.Start();
            Poll();
        }

        long next;
        static void Channels(Action<IChannel> visit) => Audio.Visit(c => visit(c));

        async void Poll()
        {
            next = 0;
            if (busy || quitting) return;
            busy = true;
            bool enabled = monitoring, startTest = tryTest;
            tryTest = false;
            var value = Status.Error;
            try
            {
                value = await Task.Run(() =>
                {
                    var mode = enabled ? player.Read(clock.ElapsedMilliseconds) : Playback.Idle;
                    lock (gate)
                    {
                        if (quitting || enabled != monitoring) return Status.Paused;
                        if (startTest && mode != Playback.Ad && mode != Playback.Offline)
                            engine.StartTest(clock.ElapsedMilliseconds);
                        return engine.Step(mode, enabled, clock.ElapsedMilliseconds, Channels);
                    }
                });
            }
            catch (Exception) { value = Status.Error; }
            finally { busy = false; }
            if (quitting) return;
            if (enabled != monitoring || tryTest) { Poll(); return; }
            Render(value);
            next = clock.ElapsedMilliseconds + (engine.Testing ? 180 : value == Status.Offline ||
                value == Status.Paused ? 2600 : value == Status.Error ? 1500 : 450);
        }

        void Restore()
        {
            quitting = true;
            timer.Stop();
            tray.Visible = false;
            try
            {
                Task.Run(() =>
                {
                    lock (gate) engine.Step(Playback.Offline, false, clock.ElapsedMilliseconds, Channels);
                }).Wait(2000);
            }
            catch (Exception) { /* Retry persisted mute records on the next launch. */ }
        }

        void CloseApp() { Restore(); Application.Exit(); }

        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            if (e.CloseReason == CloseReason.UserClosing && !quitting) { e.Cancel = true; Hide(); return; }
            if (!quitting && !preview) Restore();
            base.OnFormClosing(e);
        }

        internal void Preview(string path)
        {
            Show();
            foreach (var lang in new[] { 1, 2 })
            {
                picker.SelectedIndex = lang;
                Render(Status.Music);
                Application.DoEvents();
                using (var image = new Bitmap(Width, Height))
                {
                    DrawToBitmap(image, new Rectangle(Point.Empty, Size));
                    image.Save(System.IO.Path.Combine(path, lang == 1 ? "zh.png" : "en.png"));
                }
            }
            Hide();
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) { timer.Dispose(); tray.Dispose(); menu.Dispose(); }
            base.Dispose(disposing);
        }
    }
}
