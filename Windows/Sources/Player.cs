using System;
using System.Diagnostics;
using System.Threading.Tasks;
using Windows.Media.Control;
using Manager = Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager;

namespace QuietBar
{
    internal sealed class Player
    {
        Manager manager;
        long retryAt;

        public Playback Read(long now)
        {
            bool installedProcess = false;
            string caption = "";
            foreach (var p in Process.GetProcessesByName("Spotify"))
            {
                using (p)
                {
                    installedProcess = true;
                    try
                    {
                        var name = p.MainWindowTitle;
                        if (name.Length > caption.Length) caption = name;
                    }
                    catch (InvalidOperationException) { }
                    catch (System.ComponentModel.Win32Exception) { }
                }
            }
            if (!installedProcess) { manager = null; return Playback.Offline; }

            string title = "", artist = "";
            bool? playing = null;
            if (now >= retryAt)
            {
                try
                {
                    if (manager == null)
                    {
                        var request = Manager.RequestAsync().AsTask();
                        if (!request.Wait(600)) throw new TimeoutException();
                        manager = request.Result;
                    }
                    foreach (var session in manager.GetSessions())
                    {
                        if (!Detection.SpotifyApp(session.SourceAppUserModelId)) continue;
                        var info = session.GetPlaybackInfo();
                        playing = info?.PlaybackStatus == GlobalSystemMediaTransportControlsSessionPlaybackStatus.Playing;
                        var props = session.TryGetMediaPropertiesAsync().AsTask();
                        if (!props.Wait(400)) throw new TimeoutException();
                        title = props.Result?.Title;
                        artist = props.Result?.Artist;
                        if (playing == true) break;
                    }
                }
                catch (Exception)
                {
                    // Media integration can be disabled. Keep window-based detection available.
                    manager = null;
                    retryAt = now + 15000;
                }
            }
            bool active = false;
            if (playing == false || (string.IsNullOrWhiteSpace(title) &&
                caption.Equals("Spotify Free", StringComparison.OrdinalIgnoreCase)))
                Audio.Visit(channel => active |= channel.Active);
            return Detection.Classify(caption, title, artist, playing, active);
        }
    }
}
