using System;
using System.Globalization;
using System.Windows.Forms;
using Microsoft.Win32;

namespace QuietBar
{
    internal static class Preferences
    {
        const string Path = @"HKEY_CURRENT_USER\Software\QuietBar";
        const string Startup = @"Software\Microsoft\Windows\CurrentVersion\Run";
        public static int Language
        {
            get
            {
                int current = Registry.GetValue(Path, "Language", 0) as int? ?? 0;
                return current >= 0 && current <= 2 ? current : 0;
            }
            set { Registry.SetValue(Path, "Language", value); }
        }
        public static bool Chinese(int language)
        {
            return language == 1 || (language == 0 && CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "zh");
        }
        public static string[] ReadRecovery()
        {
            return Registry.GetValue(Path, "MutedSessions", null) as string[] ?? new string[0];
        }
        public static void SaveRecovery(string[] keys)
        {
            Registry.SetValue(Path, "MutedSessions", keys, RegistryValueKind.MultiString);
        }
        public static bool AtLogin
        {
            get { return Registry.GetValue(@"HKEY_CURRENT_USER\" + Startup, "QuietBar", null) != null; }
            set
            {
                using (var key = Registry.CurrentUser.CreateSubKey(Startup))
                {
                    if (value) key.SetValue("QuietBar", "\"" + Application.ExecutablePath + "\" --login");
                    else key.DeleteValue("QuietBar", false);
                }
            }
        }
    }
}
