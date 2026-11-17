using System;
using System.Runtime.InteropServices;
using System.Security.Cryptography.X509Certificates;
using System.Text.RegularExpressions;

namespace TrinityInstaller {
    static class SteamSignature {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct FileInfo { public uint Size; [MarshalAs(UnmanagedType.LPWStr)] public string Path; public IntPtr FileHandle, KnownSubject; }
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct TrustData {
            public uint Size; public IntPtr Policy, Sip; public uint Ui, Revocation, Choice; public IntPtr File; public uint StateAction; public IntPtr State, Url; public uint Flags, Context;
        }
        [DllImport("wintrust.dll", ExactSpelling = true, CharSet = CharSet.Unicode)]
        static extern int WinVerifyTrust(IntPtr window, [In] ref Guid action, [In] ref TrustData data);
        public static void Verify(string path) {
            var file = new FileInfo {Size = (uint)Marshal.SizeOf(typeof(FileInfo)), Path = path};
            IntPtr pointer = Marshal.AllocHGlobal(Marshal.SizeOf(typeof(FileInfo)));
            Marshal.StructureToPtr(file, pointer, false);
            var data = new TrustData {Size = (uint)Marshal.SizeOf(typeof(TrustData)), Ui = 2, Revocation = 1, Choice = 1, File = pointer, StateAction = 1, Flags = 0x80};
            var action = new Guid("00AAC56B-CD44-11D0-8CC2-00C04FC295EE");
            try {
                if (WinVerifyTrust(new IntPtr(-1), ref action, ref data) != 0) throw new Exception("Steam-Installer hat keine gültige Windows-Signatur.");
                using (var certificate = new X509Certificate2(X509Certificate.CreateFromSignedFile(path))) {
                    if (!Regex.IsMatch(certificate.Subject, @"(?i)(^|,\s*)O=Valve (Corp\.?|Corporation)(,|$)")) throw new Exception("Steam-Installer ist nicht von Valve signiert.");
                }
            } finally {
                data.StateAction = 2; WinVerifyTrust(new IntPtr(-1), ref action, ref data);
                Marshal.DestroyStructure(pointer, typeof(FileInfo)); Marshal.FreeHGlobal(pointer);
            }
        }
    }
}
