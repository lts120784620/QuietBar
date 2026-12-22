using System;
using System.Collections.Generic;
using System.Linq;

namespace QuietBar
{
    internal enum Playback { Offline, Idle, Unknown, Music, Ad }
    internal enum Status { Offline, Idle, Unknown, Music, Muted, Manual, AlreadyMuted, NoAudio, Testing, Paused, Error }

    internal static class Detection
    {
        // Do not infer ads just because the title is short, blank or missing a dash.
        static bool AdLabel(string value)
        {
            switch ((value ?? "").Trim().ToLowerInvariant())
            {
                case "advertisement": case "advertisements": case "spotify ad":
                case "spotify advertisement": case "ad break": case "广告":
                case "廣告": case "spotify 广告": case "spotify 廣告":
                case "werbung": case "publicité": case "publicidad": case "anuncio":
                case "pubblicità": case "reklame": case "reklam": case "広告":
                    return true;
                default: return false;
            }
        }

        internal static bool SpotifyApp(string id)
        {
            if (string.IsNullOrWhiteSpace(id)) return false;
            string name = id.Split('\\').Last().ToLowerInvariant();
            return name == "spotify" || name == "spotify.exe" ||
                name.StartsWith("spotifyab.spotifymusic_") || name == "spotify.spotify";
        }

        internal static Playback Classify(string caption, string title, string artist,
                                          bool? playing, bool audioActive)
        {
            caption = (caption ?? "").Trim();
            title = (title ?? "").Trim();
            artist = (artist ?? "").Trim();
            if (playing == false && !audioActive) return Playback.Idle;
            bool credited = artist.Length > 0 && !artist.Equals("Spotify", StringComparison.OrdinalIgnoreCase);
            if (AdLabel(caption) && !(credited && AdLabel(title))) return Playback.Ad;
            if (AdLabel(title) && !credited) return Playback.Ad;
            if (title.Length > 0 && credited) return Playback.Music;
            if (caption.Contains(" - ") || caption.Contains(" — ") || caption.Contains(" – "))
                return Playback.Music;
            if (audioActive && (title.Length == 0 || title.Equals("Spotify Free", StringComparison.OrdinalIgnoreCase)) &&
                caption.Equals("Spotify Free", StringComparison.OrdinalIgnoreCase)) return Playback.Ad;
            if (playing == true && title.Length > 0) return Playback.Music;
            if (!audioActive && playing != true) return Playback.Idle;
            return Playback.Unknown;
        }
    }

    internal interface IChannel
    {
        string Key { get; }
        bool Muted { get; set; }
    }

    internal sealed class Engine
    {
        readonly HashSet<string> owned;
        readonly HashSet<string> handsOff = new HashSet<string>();
        readonly Action<string[]> save;
        long? unknownSince;
        long? testUntil;
        public bool Pending => owned.Count != 0;
        public bool Testing => testUntil.HasValue;

        public Engine(IEnumerable<string> recovery, Action<string[]> persist)
        {
            owned = new HashSet<string>(recovery);
            save = persist;
        }

        public void StartTest(long now) { testUntil = now + 2000; }

        // All calls are serialized on the same worker. Never change the volume scalar.
        public Status Step(Playback mode, bool enabled, long now, Action<Action<IChannel>> visit)
        {
            if (!enabled || mode == Playback.Offline || now >= testUntil) testUntil = null;
            if (mode != Playback.Unknown) unknownSince = null;
            else if (!unknownSince.HasValue) unknownSince = now;

            bool ad = mode == Playback.Ad;
            bool mute = enabled && (Testing || ad);
            bool hold = enabled && !Testing && mode == Playback.Unknown &&
                        now - unknownSince.GetValueOrDefault() < 3000;
            if (!enabled || (!Testing && (mode == Playback.Music || mode == Playback.Offline)))
                handsOff.Clear();

            int found = 0;
            bool activeMute = false, manual = false;
            if (mute || Pending)
            {
                visit(channel =>
                {
                    found++;
                    var key = channel.Key;
                    bool muted = channel.Muted;
                    if (owned.Contains(key))
                    {
                        if (!muted)
                        {
                            // A manual unmute wins for the remainder of this break.
                            handsOff.Add(key);
                            owned.Remove(key);
                            save(owned.ToArray());
                        }
                        else if (!mute && !hold)
                        {
                            channel.Muted = false;
                            owned.Remove(key);
                            save(owned.ToArray());
                        }
                        else activeMute = true;
                    }
                    else if (mute && !handsOff.Contains(key))
                    {
                        if (muted) handsOff.Add(key);
                        else
                        {
                            owned.Add(key);
                            try { save(owned.ToArray()); }
                            catch { owned.Remove(key); throw; }
                            channel.Muted = true;
                            activeMute = true;
                        }
                    }
                    if (handsOff.Contains(key) && !channel.Muted) manual = true;
                });
            }
            if (!enabled) return Status.Paused;
            if (mute && found == 0) { testUntil = null; return Status.NoAudio; }
            if (activeMute) return Testing ? Status.Testing : Status.Muted;
            if (mute) { testUntil = null; return manual ? Status.Manual : Status.AlreadyMuted; }
            if (mode == Playback.Music) return Status.Music;
            if (mode == Playback.Idle) return Status.Idle;
            if (mode == Playback.Offline) return Status.Offline;
            return Status.Unknown;
        }
    }
}
