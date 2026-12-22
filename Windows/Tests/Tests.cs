using System;
using System.Linq;

namespace QuietBar
{
    static class Tests
    {
        sealed class Channel : IChannel
        {
            public string Key { get; set; }
            public bool Muted { get; set; }
        }
        static int count;
        static void Check(bool ok, string label)
        {
            if (!ok) throw new Exception(label);
            count++;
        }

        static void Main()
        {
            Check(Detection.SpotifyApp(@"C:\Music\Spotify.exe"), "classic");
            Check(Detection.SpotifyApp("SpotifyAB.SpotifyMusic_zpdnekdrzrea0!Spotify"), "Store");
            Check(!Detection.SpotifyApp("FakeSpotify.exe"), "unrelated");
            Check(Detection.Classify("Advertisement", "", "", null, false) == Playback.Ad, "caption");
            Check(Detection.Classify("", "广告", "Spotify", true, true) == Playback.Ad, "localized");
            Check(Detection.Classify("Spotify Free", "", "", null, false) == Playback.Idle, "idle");
            Check(Detection.Classify("Spotify Free", "", "", null, true) == Playback.Ad, "free ad");
            Check(Detection.Classify("Artist - Advertisement", "Advertisement", "Artist", true, true)
                == Playback.Music, "credited track");
            Check(Detection.Classify("", "", "", true, true) == Playback.Unknown, "blank");
            Check(Detection.Classify("Song", "Song", "Singer", true, true) == Playback.Music, "no separator");
            Check(Detection.Classify("Spotify Free", "Track", "Artist", true, true) == Playback.Music, "music overrides generic caption");
            Check(Detection.Classify("Advertisement", "", "", false, false) == Playback.Idle, "paused");
            var a = new Channel { Key = "a" };
            var b = new Channel { Key = "b", Muted = true };
            Action<Action<IChannel>> visit = f => { f(a); f(b); };
            string[] saved = new string[0];
            var engine = new Engine(saved, keys => saved = keys);
            Check(engine.Step(Playback.Ad, true, 0, visit) == Status.Muted && a.Muted && b.Muted, "mute");
            engine.Step(Playback.Ad, true, 500, visit);
            Check(saved.SequenceEqual(new[] { "a" }), "ownership");
            engine.Step(Playback.Music, true, 1000, visit);
            Check(!a.Muted && b.Muted && !engine.Pending, "restore only owned channels");
            engine.Step(Playback.Ad, true, 2000, visit);
            a.Muted = false;
            engine.Step(Playback.Ad, true, 2500, visit);
            Check(engine.Step(Playback.Ad, true, 3000, visit) == Status.Manual && !a.Muted, "manual wins");
            engine.Step(Playback.Music, true, 3100, visit);
            engine.Step(Playback.Ad, true, 4000, visit);
            engine.Step(Playback.Unknown, true, 4500, visit);
            Check(a.Muted, "gap");
            engine.Step(Playback.Unknown, true, 7500, visit);
            Check(!a.Muted, "bounded unknown");
            engine.StartTest(8000);
            Check(engine.Step(Playback.Music, true, 8000, visit) == Status.Testing && a.Muted, "test");
            engine.Step(Playback.Music, true, 9999, visit);
            Check(a.Muted, "test in progress");
            engine.Step(Playback.Music, true, 10000, visit);
            Check(!a.Muted, "test ended");
            engine.Step(Playback.Ad, true, 11000, visit);
            var recovery = new Engine(saved, keys => saved = keys);
            recovery.Step(Playback.Music, true, 12000, visit);
            Check(!a.Muted && saved.Length == 0, "recovery");
            recovery.Step(Playback.Ad, true, 13000, visit);
            recovery.Step(Playback.Ad, false, 13500, visit);
            Check(!a.Muted && b.Muted, "pause");
            Check(recovery.Step(Playback.Ad, true, 14000, f => {}) == Status.NoAudio, "no local audio");
            Check(Preferences.Chinese(1) && !Preferences.Chinese(2), "language");
            Console.WriteLine("Passed " + count + " Windows checks");
        }
    }
}
