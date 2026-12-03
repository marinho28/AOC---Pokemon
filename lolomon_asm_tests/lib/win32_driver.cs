using System;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

namespace LolomonE2E
{
    public class GameSession
    {
        public int ProcessId { get; internal set; }
        public IntPtr Hwnd { get; internal set; }
        public int ClientWidth { get; internal set; }
        public int ClientHeight { get; internal set; }
        public string WorkDir { get; internal set; }
        public Process Process { get; internal set; }

        public bool IsProcessAlive()
        {
            return Win32Driver.IsProcessAlive(this);
        }

        public bool CloseGame(int timeoutMs = 3000)
        {
            return Win32Driver.CloseGame(this, timeoutMs);
        }
    }

    public static class Win32Driver
    {
        private const string TargetWindowClass = "PokemonFireRedBattleWindow";
        private const int ExpectedWidth = 800;
        private const int ExpectedHeight = 600;

        private const uint WM_CLOSE = 0x0010;
        private const uint WM_ACTIVATE = 0x0006;
        private const uint WM_KILLFOCUS = 0x0008;
        private const uint WM_KEYDOWN = 0x0100;
        private const uint WM_KEYUP = 0x0101;
        private const uint WM_MOUSEMOVE = 0x0200;
        private const uint WM_LBUTTONDOWN = 0x0201;
        private const uint WM_LBUTTONUP = 0x0202;
        private const uint WM_RBUTTONUP = 0x0205;
        private const uint WM_MOUSELEAVE = 0x02A3;

        private const uint PW_CLIENTONLY = 0x00000001;
        private const uint PW_RENDERFULLCONTENT = 0x00000002;
        private const int SRCCOPY = 0x00CC0020;

        private const uint INPUT_MOUSE = 0;
        private const uint INPUT_KEYBOARD = 1;
        private const uint KEYEVENTF_KEYUP = 0x0002;
        private const uint MOUSEEVENTF_MOVE = 0x0001;

        [StructLayout(LayoutKind.Sequential)]
        private struct RECT
        {
            public int Left;
            public int Top;
            public int Right;
            public int Bottom;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct MOUSEINPUT
        {
            public int dx;
            public int dy;
            public uint mouseData;
            public uint dwFlags;
            public uint time;
            public IntPtr dwExtraInfo;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct KEYBDINPUT
        {
            public ushort wVk;
            public ushort wScan;
            public uint dwFlags;
            public uint time;
            public IntPtr dwExtraInfo;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct HARDWAREINPUT
        {
            public uint uMsg;
            public ushort wParamL;
            public ushort wParamH;
        }

        [StructLayout(LayoutKind.Explicit)]
        private struct INPUTUNION
        {
            [FieldOffset(0)] public MOUSEINPUT mi;
            [FieldOffset(0)] public KEYBDINPUT ki;
            [FieldOffset(0)] public HARDWAREINPUT hi;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct INPUT
        {
            public uint type;
            public INPUTUNION U;
        }

        private delegate bool EnumWindowsProc(IntPtr hwnd, IntPtr lParam);

        [DllImport("user32.dll")]
        private static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

        [DllImport("user32.dll")]
        private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);

        [DllImport("user32.dll", CharSet = CharSet.Ansi)]
        private static extern int GetClassNameA(IntPtr hWnd, StringBuilder lpClassName, int nMaxCount);

        [DllImport("user32.dll")]
        private static extern bool IsWindowVisible(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern bool GetClientRect(IntPtr hWnd, out RECT lpRect);

        [DllImport("user32.dll")]
        private static extern bool PostMessage(IntPtr hWnd, uint msg, IntPtr wParam, IntPtr lParam);

        [DllImport("user32.dll")]
        private static extern uint MapVirtualKey(uint uCode, uint uMapType);

        [DllImport("user32.dll")]
        private static extern IntPtr GetForegroundWindow();

        [DllImport("user32.dll")]
        private static extern bool SetForegroundWindow(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern bool BringWindowToTop(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern bool AttachThreadInput(uint idAttach, uint idAttachTo, bool fAttach);

        [DllImport("kernel32.dll")]
        private static extern uint GetCurrentThreadId();

        [DllImport("user32.dll", SetLastError = true)]
        private static extern uint SendInput(uint nInputs, INPUT[] pInputs, int cbSize);

        [DllImport("user32.dll")]
        private static extern bool PrintWindow(IntPtr hwnd, IntPtr hdcBlt, uint nFlags);

        [DllImport("user32.dll")]
        private static extern IntPtr GetDC(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern int ReleaseDC(IntPtr hWnd, IntPtr hDC);

        [DllImport("gdi32.dll")]
        private static extern bool BitBlt(IntPtr hdcDest, int nXDest, int nYDest, int nWidth, int nHeight,
            IntPtr hdcSrc, int nXSrc, int nYSrc, int dwRop);

        private static bool? _interactiveInputCached;

        private static IntPtr MakeLParam(int low, int high)
        {
            return (IntPtr)(((high & 0xFFFF) << 16) | (low & 0xFFFF));
        }

        private static IntPtr FindGameWindow(int pid)
        {
            IntPtr found = IntPtr.Zero;
            EnumWindows((hwnd, lp) =>
            {
                uint winPid;
                GetWindowThreadProcessId(hwnd, out winPid);
                if (winPid != (uint)pid) return true;
                if (!IsWindowVisible(hwnd)) return true;

                StringBuilder cls = new StringBuilder(128);
                GetClassNameA(hwnd, cls, cls.Capacity);
                if (!string.Equals(cls.ToString(), TargetWindowClass, StringComparison.Ordinal))
                {
                    return true;
                }

                RECT rc;
                if (GetClientRect(hwnd, out rc))
                {
                    int w = rc.Right - rc.Left;
                    int h = rc.Bottom - rc.Top;
                    if (w == ExpectedWidth && h == ExpectedHeight)
                    {
                        found = hwnd;
                        return false;
                    }
                }
                return true;
            }, IntPtr.Zero);
            return found;
        }

        public static GameSession StartGame(string exePath, string workDir, int timeoutMs = 15000)
        {
            if (string.IsNullOrWhiteSpace(exePath) || !File.Exists(exePath))
            {
                throw new FileNotFoundException("Target executable not found: " + exePath);
            }
            if (string.IsNullOrWhiteSpace(workDir) || !Directory.Exists(workDir))
            {
                throw new DirectoryNotFoundException("Working directory not found: " + workDir);
            }

            ProcessStartInfo psi = new ProcessStartInfo();
            psi.FileName = Path.GetFullPath(exePath);
            psi.WorkingDirectory = Path.GetFullPath(workDir);
            psi.UseShellExecute = false;

            Process proc = Process.Start(psi);
            if (proc == null)
            {
                throw new InvalidOperationException("Failed to start process: " + exePath);
            }

            Stopwatch sw = Stopwatch.StartNew();
            IntPtr hwnd = IntPtr.Zero;

            try
            {
                while (sw.ElapsedMilliseconds < timeoutMs)
                {
                    if (proc.HasExited)
                    {
                        throw new InvalidOperationException(
                            string.Format("Process exited prematurely (ExitCode={0}) before window became visible.", proc.ExitCode));
                    }

                    hwnd = FindGameWindow(proc.Id);
                    if (hwnd != IntPtr.Zero)
                    {
                        break;
                    }
                    Thread.Sleep(50);
                }

                if (hwnd == IntPtr.Zero)
                {
                    throw new TimeoutException(
                        string.Format("Timed out after {0} ms waiting for visible {1} ({2}x{3}).",
                            timeoutMs, TargetWindowClass, ExpectedWidth, ExpectedHeight));
                }

                // Wait briefly for first non-all-black rendered frame
                bool frameReady = false;
                Stopwatch frameSw = Stopwatch.StartNew();
                while (frameSw.ElapsedMilliseconds < 2000)
                {
                    if (proc.HasExited)
                    {
                        throw new InvalidOperationException("Process exited while waiting for initial rendered frame.");
                    }
                    using (Bitmap bmp = CaptureClientBitmap(hwnd))
                    {
                        if (HasNonZeroRgb(bmp))
                        {
                            frameReady = true;
                            break;
                        }
                    }
                    Thread.Sleep(40);
                }

                if (!frameReady)
                {
                    throw new TimeoutException("Game window appeared but did not render a non-black frame within 2000 ms.");
                }

                RECT rc;
                GetClientRect(hwnd, out rc);

                return new GameSession
                {
                    ProcessId = proc.Id,
                    Hwnd = hwnd,
                    ClientWidth = rc.Right - rc.Left,
                    ClientHeight = rc.Bottom - rc.Top,
                    WorkDir = psi.WorkingDirectory,
                    Process = proc
                };
            }
            catch
            {
                try
                {
                    if (!proc.HasExited)
                    {
                        proc.Kill();
                        proc.WaitForExit(2000);
                    }
                }
                catch { }
                throw;
            }
        }

        private static bool HasNonZeroRgb(Bitmap bmp)
        {
            BitmapData bd = bmp.LockBits(
                new Rectangle(0, 0, bmp.Width, bmp.Height),
                ImageLockMode.ReadOnly,
                PixelFormat.Format32bppArgb);
            try
            {
                int stride = bd.Stride;
                int bytesCount = stride * bmp.Height;
                byte[] buf = new byte[bytesCount];
                Marshal.Copy(bd.Scan0, buf, 0, bytesCount);
                // Sample every 16th pixel for fast liveness check
                for (int i = 0; i + 2 < bytesCount; i += 64)
                {
                    if (buf[i] != 0 || buf[i + 1] != 0 || buf[i + 2] != 0)
                    {
                        return true;
                    }
                }
                return false;
            }
            finally
            {
                bmp.UnlockBits(bd);
            }
        }

        public static void WaitFrames(int frames)
        {
            if (frames <= 0) return;
            Thread.Sleep(frames * 17);
        }

        public static void SleepMs(int ms)
        {
            if (ms > 0) Thread.Sleep(ms);
        }

        public static bool HasInteractiveInput()
        {
            if (_interactiveInputCached.HasValue)
            {
                return _interactiveInputCached.Value;
            }

            try
            {
                INPUT[] inp = new INPUT[1];
                inp[0].type = INPUT_MOUSE;
                inp[0].U.mi = new MOUSEINPUT
                {
                    dx = 0,
                    dy = 0,
                    mouseData = 0,
                    dwFlags = MOUSEEVENTF_MOVE,
                    time = 0,
                    dwExtraInfo = IntPtr.Zero
                };
                uint sent = SendInput(1, inp, Marshal.SizeOf(typeof(INPUT)));
                _interactiveInputCached = (sent == 1);
            }
            catch
            {
                _interactiveInputCached = false;
            }
            return _interactiveInputCached.Value;
        }

        private static bool ForceForeground(IntPtr hwnd)
        {
            if (hwnd == IntPtr.Zero) return false;
            IntPtr fg = GetForegroundWindow();
            if (fg == hwnd) return true;

            uint fgPid;
            uint fgThread = (fg != IntPtr.Zero) ? GetWindowThreadProcessId(fg, out fgPid) : 0;
            uint curThread = GetCurrentThreadId();
            bool attached = false;
            try
            {
                if (fgThread != 0 && fgThread != curThread)
                {
                    attached = AttachThreadInput(curThread, fgThread, true);
                }
                BringWindowToTop(hwnd);
                SetForegroundWindow(hwnd);
                return GetForegroundWindow() == hwnd;
            }
            finally
            {
                if (attached)
                {
                    AttachThreadInput(curThread, fgThread, false);
                }
            }
        }

        private static uint SendInputKey(ushort vk, bool keyUp)
        {
            INPUT[] inp = new INPUT[1];
            inp[0].type = INPUT_KEYBOARD;
            inp[0].U.ki = new KEYBDINPUT
            {
                wVk = vk,
                wScan = (ushort)MapVirtualKey(vk, 0),
                dwFlags = keyUp ? KEYEVENTF_KEYUP : 0,
                time = 0,
                dwExtraInfo = IntPtr.Zero
            };
            return SendInput(1, inp, Marshal.SizeOf(typeof(INPUT)));
        }

        public static void SendKey(IntPtr hwnd, int vkCode, int holdMs = 50)
        {
            if (hwnd == IntPtr.Zero) throw new ArgumentException("Invalid HWND.");

            uint scan = MapVirtualKey((uint)vkCode, 0);
            uint lpDown = 1u | (scan << 16);
            uint lpUp = 1u | (scan << 16) | 0xC0000001u;

            if (holdMs > 120 && HasInteractiveInput() && ForceForeground(hwnd))
            {
                if (SendInputKey((ushort)vkCode, false) > 0)
                {
                    Thread.Sleep(holdMs);
                    SendInputKey((ushort)vkCode, true);
                    Thread.Sleep(20);
                    return;
                }
            }

            PostMessage(hwnd, WM_KEYDOWN, (IntPtr)vkCode, unchecked((IntPtr)(int)lpDown));
            if (holdMs > 350)
            {
                Stopwatch sw = Stopwatch.StartNew();
                while (sw.ElapsedMilliseconds < holdMs)
                {
                    int rem = holdMs - (int)sw.ElapsedMilliseconds;
                    int chunk = Math.Min(340, Math.Max(40, rem));
                    Thread.Sleep(chunk);
                    if (sw.ElapsedMilliseconds < holdMs)
                    {
                        PostMessage(hwnd, WM_KEYDOWN, (IntPtr)vkCode, unchecked((IntPtr)(int)lpDown));
                    }
                }
            }
            else
            {
                Thread.Sleep(Math.Max(holdMs, 40));
            }
            PostMessage(hwnd, WM_KEYUP, (IntPtr)vkCode, unchecked((IntPtr)(int)lpUp));
            Thread.Sleep(20);
        }

        public static void SendKeyCombo(IntPtr hwnd, int modifierVk, int vkCode, int holdMs = 50)
        {
            if (hwnd == IntPtr.Zero) throw new ArgumentException("Invalid HWND.");

            if (HasInteractiveInput() && ForceForeground(hwnd))
            {
                if (SendInputKey((ushort)modifierVk, false) > 0)
                {
                    try
                    {
                        SendInputKey((ushort)vkCode, false);
                        Thread.Sleep(Math.Max(holdMs, 50));
                        SendInputKey((ushort)vkCode, true);
                    }
                    finally
                    {
                        SendInputKey((ushort)modifierVk, true);
                    }
                    Thread.Sleep(20);
                    return;
                }
            }

            uint mScan = MapVirtualKey((uint)modifierVk, 0);
            uint mDown = 1u | (mScan << 16);
            uint mUp = 1u | (mScan << 16) | 0xC0000001u;
            PostMessage(hwnd, WM_KEYDOWN, (IntPtr)modifierVk, unchecked((IntPtr)(int)mDown));
            try
            {
                SendKey(hwnd, vkCode, holdMs);
            }
            finally
            {
                PostMessage(hwnd, WM_KEYUP, (IntPtr)modifierVk, unchecked((IntPtr)(int)mUp));
                Thread.Sleep(20);
            }
        }

        public static void MoveMouseClient(IntPtr hwnd, int x, int y)
        {
            if (hwnd == IntPtr.Zero) throw new ArgumentException("Invalid HWND.");
            PostMessage(hwnd, WM_MOUSEMOVE, IntPtr.Zero, MakeLParam(x, y));
            Thread.Sleep(25);
        }

        public static void ClickClient(IntPtr hwnd, int x, int y)
        {
            if (hwnd == IntPtr.Zero) throw new ArgumentException("Invalid HWND.");
            IntPtr lp = MakeLParam(x, y);
            PostMessage(hwnd, WM_MOUSEMOVE, IntPtr.Zero, lp);
            Thread.Sleep(25);
            PostMessage(hwnd, WM_LBUTTONDOWN, (IntPtr)1, lp);
            Thread.Sleep(60);
            PostMessage(hwnd, WM_LBUTTONUP, IntPtr.Zero, lp);
            Thread.Sleep(50);
        }

        public static void RightClickClient(IntPtr hwnd, int x, int y)
        {
            if (hwnd == IntPtr.Zero) throw new ArgumentException("Invalid HWND.");
            IntPtr lp = MakeLParam(x, y);
            PostMessage(hwnd, WM_MOUSEMOVE, IntPtr.Zero, lp);
            Thread.Sleep(25);
            PostMessage(hwnd, WM_RBUTTONUP, IntPtr.Zero, lp);
            Thread.Sleep(60);
        }

        public static void SendWindowMessage(IntPtr hwnd, uint msg, IntPtr wParam, IntPtr lParam)
        {
            if (hwnd == IntPtr.Zero) throw new ArgumentException("Invalid HWND.");
            PostMessage(hwnd, msg, wParam, lParam);
            Thread.Sleep(35);
        }

        public static Bitmap CaptureClientBitmap(IntPtr hwnd)
        {
            if (hwnd == IntPtr.Zero) throw new ArgumentException("Invalid HWND.");
            RECT rc;
            int w = ExpectedWidth;
            int h = ExpectedHeight;
            if (GetClientRect(hwnd, out rc))
            {
                int cw = rc.Right - rc.Left;
                int ch = rc.Bottom - rc.Top;
                if (cw > 0 && ch > 0)
                {
                    w = cw;
                    h = ch;
                }
            }

            Bitmap bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
            using (Graphics g = Graphics.FromImage(bmp))
            {
                IntPtr hdcDest = g.GetHdc();
                try
                {
                    bool ok = PrintWindow(hwnd, hdcDest, PW_CLIENTONLY | PW_RENDERFULLCONTENT);
                    if (!ok)
                    {
                        IntPtr hdcSrc = GetDC(hwnd);
                        if (hdcSrc != IntPtr.Zero)
                        {
                            try
                            {
                                BitBlt(hdcDest, 0, 0, w, h, hdcSrc, 0, 0, SRCCOPY);
                            }
                            finally
                            {
                                ReleaseDC(hwnd, hdcSrc);
                            }
                        }
                    }
                }
                finally
                {
                    g.ReleaseHdc(hdcDest);
                }
            }
            return bmp;
        }

        public static void CaptureClientPng(IntPtr hwnd, string outPngPath)
        {
            string full = Path.GetFullPath(outPngPath);
            string dir = Path.GetDirectoryName(full);
            if (!string.IsNullOrEmpty(dir))
            {
                Directory.CreateDirectory(dir);
            }
            using (Bitmap bmp = CaptureClientBitmap(hwnd))
            {
                bmp.Save(full, ImageFormat.Png);
            }
        }

        public static Color SamplePixelColor(IntPtr hwnd, int x, int y)
        {
            using (Bitmap bmp = CaptureClientBitmap(hwnd))
            {
                int cx = Math.Max(0, Math.Min(bmp.Width - 1, x));
                int cy = Math.Max(0, Math.Min(bmp.Height - 1, y));
                return bmp.GetPixel(cx, cy);
            }
        }

        public static int SamplePixel(IntPtr hwnd, int x, int y)
        {
            Color c = SamplePixelColor(hwnd, x, y);
            return (c.R << 16) | (c.G << 8) | c.B;
        }

        public static int SamplePixelFromPng(string pngPath, int x, int y)
        {
            using (Bitmap bmp = new Bitmap(pngPath))
            {
                int cx = Math.Max(0, Math.Min(bmp.Width - 1, x));
                int cy = Math.Max(0, Math.Min(bmp.Height - 1, y));
                Color c = bmp.GetPixel(cx, cy);
                return (c.R << 16) | (c.G << 8) | c.B;
            }
        }

        private static int[] RegionAverageRgbInternal(Bitmap bmp, int x, int y, int w, int h)
        {
            int x0 = Math.Max(0, x);
            int y0 = Math.Max(0, y);
            int x1 = Math.Min(bmp.Width, x + w);
            int y1 = Math.Min(bmp.Height, y + h);
            if (x1 <= x0 || y1 <= y0) return new int[] { 0, 0, 0 };

            BitmapData bd = bmp.LockBits(
                new Rectangle(x0, y0, x1 - x0, y1 - y0),
                ImageLockMode.ReadOnly,
                PixelFormat.Format32bppArgb);
            try
            {
                int rw = x1 - x0;
                int rh = y1 - y0;
                int stride = bd.Stride;
                byte[] buf = new byte[stride * rh];
                Marshal.Copy(bd.Scan0, buf, 0, buf.Length);

                long sumR = 0, sumG = 0, sumB = 0;
                long count = (long)rw * rh;
                for (int row = 0; row < rh; row++)
                {
                    int rowOff = row * stride;
                    for (int col = 0; col < rw; col++)
                    {
                        int off = rowOff + col * 4;
                        sumB += buf[off + 0];
                        sumG += buf[off + 1];
                        sumR += buf[off + 2];
                    }
                }
                return new int[]
                {
                    (int)(sumR / count),
                    (int)(sumG / count),
                    (int)(sumB / count)
                };
            }
            finally
            {
                bmp.UnlockBits(bd);
            }
        }

        public static int[] RegionAverageRgb(IntPtr hwnd, int x, int y, int w, int h)
        {
            using (Bitmap bmp = CaptureClientBitmap(hwnd))
            {
                return RegionAverageRgbInternal(bmp, x, y, w, h);
            }
        }

        public static int[] RegionAverageRgbFromPng(string pngPath, int x, int y, int w, int h)
        {
            using (Bitmap bmp = new Bitmap(pngPath))
            {
                return RegionAverageRgbInternal(bmp, x, y, w, h);
            }
        }

        private static int CountColorInBitmapRegion(Bitmap bmp, int x, int y, int w, int h,
            int rMin, int rMax, int gMin, int gMax, int bMin, int bMax)
        {
            int x0 = Math.Max(0, x);
            int y0 = Math.Max(0, y);
            int x1 = Math.Min(bmp.Width, x + w);
            int y1 = Math.Min(bmp.Height, y + h);
            if (x1 <= x0 || y1 <= y0) return 0;

            BitmapData bd = bmp.LockBits(
                new Rectangle(x0, y0, x1 - x0, y1 - y0),
                ImageLockMode.ReadOnly,
                PixelFormat.Format32bppArgb);
            try
            {
                int rw = x1 - x0;
                int rh = y1 - y0;
                int stride = bd.Stride;
                byte[] buf = new byte[stride * rh];
                Marshal.Copy(bd.Scan0, buf, 0, buf.Length);

                int hits = 0;
                for (int row = 0; row < rh; row++)
                {
                    int rowOff = row * stride;
                    for (int col = 0; col < rw; col++)
                    {
                        int off = rowOff + col * 4;
                        int b = buf[off + 0];
                        int g = buf[off + 1];
                        int r = buf[off + 2];
                        if (r >= rMin && r <= rMax && g >= gMin && g <= gMax && b >= bMin && b <= bMax)
                        {
                            hits++;
                        }
                    }
                }
                return hits;
            }
            finally
            {
                bmp.UnlockBits(bd);
            }
        }

        public static int CountColorInRegion(IntPtr hwnd, int x, int y, int w, int h,
            int rMin, int rMax, int gMin, int gMax, int bMin, int bMax)
        {
            using (Bitmap bmp = CaptureClientBitmap(hwnd))
            {
                return CountColorInBitmapRegion(bmp, x, y, w, h, rMin, rMax, gMin, gMax, bMin, bMax);
            }
        }

        public static int CountColorInPngRegion(string pngPath, int x, int y, int w, int h,
            int rMin, int rMax, int gMin, int gMax, int bMin, int bMax)
        {
            using (Bitmap bmp = new Bitmap(pngPath))
            {
                return CountColorInBitmapRegion(bmp, x, y, w, h, rMin, rMax, gMin, gMax, bMin, bMax);
            }
        }

        public static bool FramesDiffer(string pngA, string pngB)
        {
            return FrameDiffRatio(pngA, pngB, 0) > 0.0;
        }

        public static double FrameDiffRatio(string pngA, string pngB)
        {
            return FrameDiffRatio(pngA, pngB, 8);
        }

        public static double FrameDiffRatio(string pngA, string pngB, int channelThreshold)
        {
            using (Bitmap a = new Bitmap(pngA))
            using (Bitmap b = new Bitmap(pngB))
            {
                if (a.Width != b.Width || a.Height != b.Height) return 1.0;

                int w = a.Width;
                int h = a.Height;
                Rectangle rect = new Rectangle(0, 0, w, h);
                BitmapData da = a.LockBits(rect, ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
                BitmapData db = b.LockBits(rect, ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
                try
                {
                    int sa = da.Stride;
                    int sb = db.Stride;
                    byte[] ba = new byte[sa * h];
                    byte[] bb = new byte[sb * h];
                    Marshal.Copy(da.Scan0, ba, 0, ba.Length);
                    Marshal.Copy(db.Scan0, bb, 0, bb.Length);

                    long diffCount = 0;
                    long total = (long)w * h;
                    for (int row = 0; row < h; row++)
                    {
                        int oa = row * sa;
                        int ob = row * sb;
                        for (int col = 0; col < w; col++)
                        {
                            int pa = oa + col * 4;
                            int pb = ob + col * 4;
                            if (Math.Abs(ba[pa + 0] - bb[pb + 0]) > channelThreshold ||
                                Math.Abs(ba[pa + 1] - bb[pb + 1]) > channelThreshold ||
                                Math.Abs(ba[pa + 2] - bb[pb + 2]) > channelThreshold)
                            {
                                diffCount++;
                            }
                        }
                    }
                    return (double)diffCount / (double)total;
                }
                finally
                {
                    a.UnlockBits(da);
                    b.UnlockBits(db);
                }
            }
        }

        public static bool IsProcessAlive(GameSession session)
        {
            if (session == null || session.Process == null) return false;
            try
            {
                session.Process.Refresh();
                return !session.Process.HasExited;
            }
            catch
            {
                return false;
            }
        }

        public static bool CloseGame(GameSession session, int timeoutMs = 3000)
        {
            if (session == null || session.Process == null) return true;
            Process proc = session.Process;
            try
            {
                proc.Refresh();
                if (proc.HasExited) return true;

                if (session.Hwnd != IntPtr.Zero)
                {
                    PostMessage(session.Hwnd, WM_CLOSE, IntPtr.Zero, IntPtr.Zero);
                }

                if (proc.WaitForExit(Math.Max(100, timeoutMs)))
                {
                    return true;
                }

                try
                {
                    proc.Kill();
                    proc.WaitForExit(2000);
                }
                catch { }
                return false;
            }
            catch
            {
                try
                {
                    if (!proc.HasExited)
                    {
                        proc.Kill();
                        proc.WaitForExit(2000);
                    }
                }
                catch { }
                return false;
            }
        }
    }
}
