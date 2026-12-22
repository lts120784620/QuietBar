using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;

namespace QuietBar
{
    // Minimal Windows SDK COM declarations. Unused methods preserve vtable order.
    // The runtime translates failing HRESULTs to exceptions.
    [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")]
    internal class MMDeviceEnumerator { }

    [ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface IDevices { void EnumAudioEndpoints(int flow, int mask, out ICollectionDevices devices); }

    [ComImport, Guid("0BD7A1BE-7A1A-44DB-8397-CC5392387B5E"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface ICollectionDevices
    {
        void GetCount(out int count);
        void Item(int index, out IDevice device);
    }

    [ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface IDevice
    {
        void Activate(ref Guid iid, int context, IntPtr options, [MarshalAs(UnmanagedType.IUnknown)] out object result);
    }

    [ComImport, Guid("77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface ISessionManager
    {
        void GetAudioSessionControl();
        void GetSimpleAudioVolume();
        void GetSessionEnumerator(out ISessions sessions);
    }

    [ComImport, Guid("E2F5BB11-0570-40CA-ACDD-3AA01277DEE8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface ISessions
    {
        void GetCount(out int count);
        void GetSession(int index, [MarshalAs(UnmanagedType.IUnknown)] out object control);
    }

    [ComImport, Guid("BFB7FF88-7239-4FC9-8FA2-07C950BE9C6D"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface ISession
    {
        void GetState(out int state);
        void GetDisplayName();
        void SetDisplayName();
        void GetIconPath();
        void SetIconPath();
        void GetGroupingParam();
        void SetGroupingParam();
        void RegisterAudioSessionNotification();
        void UnregisterAudioSessionNotification();
        void GetSessionIdentifier([MarshalAs(UnmanagedType.LPWStr)] out string id);
        void GetSessionInstanceIdentifier([MarshalAs(UnmanagedType.LPWStr)] out string id);
        void GetProcessId(out uint pid);
    }

    [ComImport, Guid("87CE5498-68D6-44E5-9215-6DA47EF883D8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface IVolume
    {
        void SetMasterVolume();
        void GetMasterVolume();
        void SetMute([MarshalAs(UnmanagedType.Bool)] bool mute, ref Guid context);
        void GetMute([MarshalAs(UnmanagedType.Bool)] out bool mute);
    }

    internal sealed class Audio : IChannel
    {
        readonly IVolume volume;
        public string Key { get; }
        public bool Active { get; }
        public bool Muted
        {
            get { volume.GetMute(out bool muted); return muted; }
            set { var context = Guid.Empty; volume.SetMute(value, ref context); }
        }

        Audio(string id, IVolume volume, bool active)
        {
            using (var hash = SHA256.Create())
                Key = Convert.ToBase64String(hash.ComputeHash(Encoding.UTF8.GetBytes(id)));
            this.volume = volume;
            Active = active;
        }

        // The visitor never retains COM references. Run on a thread-pool MTA.
        public static void Visit(Action<Audio> visit)
        {
            var devices = (IDevices)new MMDeviceEnumerator();
            ICollectionDevices outputs = null;
            try
            {
                devices.EnumAudioEndpoints(0, 1, out outputs); // render, active
                outputs.GetCount(out int count);
                for (int i = 0; i < count; ++i)
                {
                    IDevice device = null;
                    ISessions sessions = null;
                    object manager = null;
                    try
                    {
                        outputs.Item(i, out device);
                        Guid iid = typeof(ISessionManager).GUID;
                        device.Activate(ref iid, 23, IntPtr.Zero, out manager);
                        ((ISessionManager)manager).GetSessionEnumerator(out sessions);
                        sessions.GetCount(out int n);
                        for (int j = 0; j < n; ++j)
                        {
                            object control = null;
                            try
                            {
                                sessions.GetSession(j, out control);
                                var session = (ISession)control;
                                session.GetProcessId(out uint pid);
                                session.GetState(out int state);
                                if (pid == 0 || state == 2 || !IsSpotify(pid)) continue;
                                session.GetSessionIdentifier(out string id);
                                if (!string.IsNullOrWhiteSpace(id))
                                    visit(new Audio(id, (IVolume)control, state == 1));
                            }
                            finally { Release(control); }
                        }
                    }
                    finally { Release(sessions); Release(manager); Release(device); }
                }
            }
            finally { Release(outputs); Release(devices); }
        }

        static bool IsSpotify(uint pid)
        {
            try
            {
                using (Process p = Process.GetProcessById((int)pid))
                    return p.ProcessName.Equals("Spotify", StringComparison.OrdinalIgnoreCase);
            }
            catch (ArgumentException) { return false; }
            catch (InvalidOperationException) { return false; }
            catch (System.ComponentModel.Win32Exception) { return false; }
        }

        static void Release(object value)
        {
            if (value != null && Marshal.IsComObject(value)) Marshal.ReleaseComObject(value);
        }
    }
}
