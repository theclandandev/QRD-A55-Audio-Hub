
# QRD_SPLASH_START
function Show-QrdSplashScreen {
    try {
        if ((@([Environment]::GetCommandLineArgs()) -match '^(?i)--?tray$').Count -gt 0) { return }
        if (@(Get-Process -Name "QRD_A55_Audio_Hub" -ErrorAction SilentlyContinue).Count -gt 1) { return }

        Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase

        $dirs = @()
        if ($PSScriptRoot) { $dirs += $PSScriptRoot }
        try {
            $procDir = Split-Path -Parent ([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName)
            if ($procDir -and ($procDir -notmatch '\\WindowsPowerShell\\')) { $dirs += $procDir }
        } catch {}
        $dirs += "C:\QRD_A55_Hub"

        $imgPath = $null
        foreach ($d in ($dirs | Select-Object -Unique)) {
            foreach ($n in @("splash_qrd.png", "splash.png", "icone.png", "qrd_a55.ico")) {
                $cand = Join-Path $d $n
                if (Test-Path -LiteralPath $cand) { $imgPath = $cand; break }
            }
            if ($imgPath) { break }
        }

        $splashXml = '<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Width="420" Height="370" WindowStartupLocation="CenterScreen" WindowStyle="None" AllowsTransparency="True" Background="Transparent" ShowInTaskbar="False" Topmost="True" ResizeMode="NoResize"><Border x:Name="SplashCard" Margin="26" CornerRadius="24" Background="#F213161C" BorderBrush="#2EFFFFFF" BorderThickness="1" Opacity="0" RenderTransformOrigin="0.5,0.5"><Border.RenderTransform><ScaleTransform ScaleX="0.93" ScaleY="0.93"/></Border.RenderTransform><Border.Effect><DropShadowEffect Color="#000000" Opacity="0.55" BlurRadius="20" ShadowDepth="5" Direction="270"/></Border.Effect><Grid Margin="24,22,24,22"><Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions><Grid Grid.Row="0" Margin="0,4,0,6"><Ellipse Width="168" Height="168" HorizontalAlignment="Center" VerticalAlignment="Center"><Ellipse.Fill><RadialGradientBrush><GradientStop Color="#3030D158" Offset="0.0"/><GradientStop Color="#0030D158" Offset="1.0"/></RadialGradientBrush></Ellipse.Fill></Ellipse><Image x:Name="SplashImg" MaxWidth="175" MaxHeight="175" Stretch="Uniform" HorizontalAlignment="Center" VerticalAlignment="Center" RenderOptions.BitmapScalingMode="HighQuality"/></Grid><TextBlock Grid.Row="1" Text="QRD A55 Audio Hub" FontFamily="Segoe UI" FontSize="19" FontWeight="SemiBold" Foreground="#F5F7FA" HorizontalAlignment="Center" Margin="0,4,0,2"/><TextBlock Grid.Row="2" Text="Iniciando &#225;udio e perfis..." FontFamily="Segoe UI" FontSize="11.5" Foreground="#9AA3B2" HorizontalAlignment="Center" Margin="0,0,0,16"/><Border Grid.Row="3" Width="210" Height="4" CornerRadius="2" Background="#22FFFFFF" HorizontalAlignment="Center" ClipToBounds="True"><Border x:Name="SplashBar" Width="0" Height="4" CornerRadius="2" Background="#FF30D158" HorizontalAlignment="Left"/></Border></Grid></Border></Window>'

        $reader = New-Object System.Xml.XmlNodeReader ([xml]$splashXml)
        $win    = [Windows.Markup.XamlReader]::Load($reader)
        $card   = $win.FindName("SplashCard")
        $img    = $win.FindName("SplashImg")
        $bar    = $win.FindName("SplashBar")
        $scale  = $card.RenderTransform

        if ($imgPath -and (Test-Path -LiteralPath $imgPath)) {
            $bi = New-Object System.Windows.Media.Imaging.BitmapImage
            $bi.BeginInit()
            $bi.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
            $bi.UriSource = [System.Uri]::new($imgPath, [System.UriKind]::Absolute)
            $bi.EndInit()
            $bi.Freeze()
            $img.Source = $bi
        }

        $script:QrdSplashState = @{
            Win     = $win
            Card    = $card
            Bar     = $bar
            Scale   = $scale
            Closing = $false
            Timer   = $null
            CloseFn = $null
        }

        $closeFn = {
            $st = $script:QrdSplashState
            if (-not $st -or $st.Closing) { return }
            $st.Closing = $true
            if ($st.Timer) { $st.Timer.Stop() }
            $easeIn = New-Object System.Windows.Media.Animation.CubicEase
            $easeIn.EasingMode = [System.Windows.Media.Animation.EasingMode]::EaseIn
            $dOut = [System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(240))
            $fadeOut = New-Object System.Windows.Media.Animation.DoubleAnimation([double]0, $dOut)
            $fadeOut.EasingFunction = $easeIn
            $sOut = New-Object System.Windows.Media.Animation.DoubleAnimation([double]1.03, $dOut)
            $sOut.EasingFunction = $easeIn
            $fadeOut.Add_Completed({
                try { if ($script:QrdSplashState -and $script:QrdSplashState.Win) { $script:QrdSplashState.Win.Close() } } catch {}
            })
            $st.Card.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fadeOut)
            $st.Scale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleXProperty, $sOut)
            $st.Scale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleYProperty, $sOut)
        }
        $script:QrdSplashState.CloseFn = $closeFn

        $win.Add_MouseLeftButtonDown({
            if ($script:QrdSplashState -and $script:QrdSplashState.CloseFn) {
                & $script:QrdSplashState.CloseFn
            }
        })

        $win.Add_Loaded({
            $st = $script:QrdSplashState
            $easeOut = New-Object System.Windows.Media.Animation.CubicEase
            $easeOut.EasingMode = [System.Windows.Media.Animation.EasingMode]::EaseOut
            $easeInOut = New-Object System.Windows.Media.Animation.CubicEase
            $easeInOut.EasingMode = [System.Windows.Media.Animation.EasingMode]::EaseInOut

            $dIn = [System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(280))
            $fadeIn = New-Object System.Windows.Media.Animation.DoubleAnimation([double]0, [double]1, $dIn)
            $fadeIn.EasingFunction = $easeOut
            $sIn = New-Object System.Windows.Media.Animation.DoubleAnimation([double]0.93, [double]1.0, $dIn)
            $sIn.EasingFunction = $easeOut

            $dBar = [System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(950))
            $barAnim = New-Object System.Windows.Media.Animation.DoubleAnimation([double]0, [double]210, $dBar)
            $barAnim.EasingFunction = $easeInOut

            $st.Card.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fadeIn)
            $st.Scale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleXProperty, $sIn)
            $st.Scale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleYProperty, $sIn)
            $st.Bar.BeginAnimation([System.Windows.FrameworkElement]::WidthProperty, $barAnim)

            $timer = New-Object System.Windows.Threading.DispatcherTimer
            $timer.Interval = [TimeSpan]::FromMilliseconds(1000)
            $timer.Add_Tick({
                if ($script:QrdSplashState -and $script:QrdSplashState.CloseFn) {
                    & $script:QrdSplashState.CloseFn
                }
            })
            $st.Timer = $timer
            $timer.Start()
        })

        [void]$win.ShowDialog()
    } catch {} finally {
        $script:QrdSplashState = $null
    }
}
Show-QrdSplashScreen
# QRD_SPLASH_END
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing

$csharpCode = @'
using System;
using System.Text;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Runtime.InteropServices;
using System.Windows.Forms;

public class AudioControl {
    [ComImport]
    [Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")]
    private class MMDeviceEnumerator {}

    [Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IMMDeviceEnumerator {
        int NotImpl1();
        [PreserveSig]
        int GetDefaultAudioEndpoint(int dataFlow, int role, out IMMDevice ppDevice);
    }

    [Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IMMDevice {
        [PreserveSig]
        int Activate(ref Guid iid, int dwClsCtx, IntPtr pActivationParams, [MarshalAs(UnmanagedType.IUnknown)] out object ppInterface);
        [PreserveSig]
        int OpenPropertyStore(int stgmAccess, out IntPtr ppProperties);
        [PreserveSig]
        int GetId([MarshalAs(UnmanagedType.LPWStr)] out string ppstrId);
    }

    [Guid("5CDF2C82-841E-4546-9722-0CF74078229A"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IAudioEndpointVolume {
        int RegisterControlChangeNotify(IntPtr pNotify);
        int UnregisterControlChangeNotify(IntPtr pNotify);
        int GetChannelCount(out uint pnChannelCount);
        int SetMasterVolumeLevel(float fLevelDB, ref Guid pguidEventContext);
        int SetMasterVolumeLevelScalar(float fLevel, ref Guid pguidEventContext);
        int GetMasterVolumeLevel(out float pfLevelDB);
        int GetMasterVolumeLevelScalar(out float pfLevel);
        int SetChannelVolumeLevel(uint nChannel, float fLevelDB, ref Guid pguidEventContext);
        int SetChannelVolumeLevelScalar(uint nChannel, float fLevel, ref Guid pguidEventContext);
        int GetChannelVolumeLevel(uint nChannel, out float pfLevelDB);
        int GetChannelVolumeLevelScalar(uint nChannel, out float pfLevel);
        int SetMute([MarshalAs(UnmanagedType.Bool)] bool bMute, ref Guid pguidEventContext);
        int GetMute([MarshalAs(UnmanagedType.Bool)] out bool pbMute);
    }

    [Guid("C02216F6-8C67-4B5B-9D00-D008E73E0064"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IAudioMeterInformation {
        [PreserveSig]
        int GetPeakValue(out float pfPeak);
    }

    private static IMMDevice GetDefaultDevice(int dataFlow) {
        IMMDeviceEnumerator enumerator = null;
        try {
            enumerator = (IMMDeviceEnumerator)(new MMDeviceEnumerator());
            IMMDevice dev;
            if (enumerator.GetDefaultAudioEndpoint(dataFlow, 1, out dev) != 0) return null;
            return dev;
        } finally {
            if (enumerator != null) Marshal.ReleaseComObject(enumerator);
        }
    }

    public static string GetDefaultDeviceGuid(int dataFlow) {
        IMMDevice dev = null;
        try {
            dev = GetDefaultDevice(dataFlow);
            if (dev == null) return "";
            string rawId;
            if (dev.GetId(out rawId) != 0 || string.IsNullOrEmpty(rawId)) return "";
            int lastDot = rawId.LastIndexOf('.');
            return (lastDot >= 0 && lastDot + 1 < rawId.Length) ? rawId.Substring(lastDot + 1) : rawId;
        } catch {
            return "";
        } finally {
            if (dev != null) Marshal.ReleaseComObject(dev);
        }
    }

    private static IAudioEndpointVolume GetEndpoint(int dataFlow) {
        IMMDevice dev = null;
        try {
            dev = GetDefaultDevice(dataFlow);
            if (dev == null) return null;
            Guid iid = new Guid("5CDF2C82-841E-4546-9722-0CF74078229A");
            object ep;
            if (dev.Activate(ref iid, 23, IntPtr.Zero, out ep) != 0 || ep == null) return null;
            return (IAudioEndpointVolume)ep;
        } finally {
            if (dev != null) Marshal.ReleaseComObject(dev);
        }
    }

    public static int GetMasterVolume() {
        IAudioEndpointVolume ep = null;
        try {
            ep = GetEndpoint(0);
            if (ep == null) return 50;
            float level;
            ep.GetMasterVolumeLevelScalar(out level);
            return (int)Math.Round(level * 100);
        } catch {
            return 50;
        } finally {
            if (ep != null) Marshal.ReleaseComObject(ep);
        }
    }

    public static void SetMasterVolume(int percent) {
        IAudioEndpointVolume ep = null;
        try {
            ep = GetEndpoint(0);
            if (ep == null) return;
            Guid empty = Guid.Empty;
            ep.SetMasterVolumeLevelScalar(percent / 100.0f, ref empty);
        } catch {} finally {
            if (ep != null) Marshal.ReleaseComObject(ep);
        }
    }

    public static bool GetMicMute() {
        IAudioEndpointVolume ep = null;
        try {
            ep = GetEndpoint(1);
            if (ep == null) return false;
            bool muted;
            ep.GetMute(out muted);
            return muted;
        } catch {
            return false;
        } finally {
            if (ep != null) Marshal.ReleaseComObject(ep);
        }
    }

    public static bool ToggleMicMute() {
        IAudioEndpointVolume ep = null;
        try {
            ep = GetEndpoint(1);
            if (ep == null) return false;
            bool muted;
            ep.GetMute(out muted);
            Guid empty = Guid.Empty;
            ep.SetMute(!muted, ref empty);
            return !muted;
        } catch {
            return false;
        } finally {
            if (ep != null) Marshal.ReleaseComObject(ep);
        }
    }

    public static float GetMicPeak() {
        IMMDevice dev = null;
        IAudioMeterInformation meter = null;
        try {
            dev = GetDefaultDevice(1);
            if (dev == null) return 0f;
            Guid iid = new Guid("C02216F6-8C67-4B5B-9D00-D008E73E0064");
            object obj;
            if (dev.Activate(ref iid, 23, IntPtr.Zero, out obj) != 0 || obj == null) return 0f;
            meter = (IAudioMeterInformation)obj;
            float peak = 0f;
            if (meter.GetPeakValue(out peak) != 0) return 0f;
            if (peak < 0f) return 0f;
            return peak > 1f ? 1f : peak;
        } catch {
            return 0f;
        } finally {
            if (meter != null) Marshal.ReleaseComObject(meter);
            if (dev != null) Marshal.ReleaseComObject(dev);
        }
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct WAVEHDR {
        public IntPtr lpData;
        public uint dwBufferLength;
        public uint dwBytesRecorded;
        public IntPtr dwUser;
        public uint dwFlags;
        public uint dwLoops;
        public IntPtr lpNext;
        public IntPtr reserved;
    }

    [DllImport("winmm.dll")]
    private static extern int waveInPrepareHeader(IntPtr hWaveIn, ref WAVEHDR lpWaveHdr, uint uSize);
    [DllImport("winmm.dll")]
    private static extern int waveInAddBuffer(IntPtr hWaveIn, ref WAVEHDR lpWaveHdr, uint uSize);
    [DllImport("winmm.dll")]
    private static extern int waveInUnprepareHeader(IntPtr hWaveIn, ref WAVEHDR lpWaveHdr, uint uSize);

    public static float GetWaveInPeak() {
        IntPtr hWave = IntPtr.Zero;
        IntPtr bufPtr = IntPtr.Zero;
        try {
            ushort[] chs = new ushort[] { 1, 2 };
            WAVEFORMATEX fmt = new WAVEFORMATEX();
            bool opened = false;
            foreach (ushort ch in chs) {
                fmt = new WAVEFORMATEX {
                    wFormatTag = 1,
                    nChannels = ch,
                    nSamplesPerSec = 16000,
                    wBitsPerSample = 16,
                    nBlockAlign = (ushort)(ch * 2),
                    nAvgBytesPerSec = (uint)(16000 * ch * 2),
                    cbSize = 0
                };
                if (waveInOpen(out hWave, 0, ref fmt, IntPtr.Zero, IntPtr.Zero, 0) == 0 && hWave != IntPtr.Zero) {
                    opened = true;
                    break;
                }
                hWave = IntPtr.Zero;
            }
            if (!opened) return 0f;

            int samples = 1600;
            int bytes = samples * fmt.nBlockAlign;
            bufPtr = Marshal.AllocHGlobal(bytes);
            byte[] zeroBuf = new byte[bytes];
            Marshal.Copy(zeroBuf, 0, bufPtr, bytes);
            WAVEHDR hdr = new WAVEHDR { lpData = bufPtr, dwBufferLength = (uint)bytes };
            uint hdrSize = (uint)Marshal.SizeOf(typeof(WAVEHDR));
            if (waveInPrepareHeader(hWave, ref hdr, hdrSize) != 0) return 0f;
            if (waveInAddBuffer(hWave, ref hdr, hdrSize) != 0) return 0f;
            if (waveInStart(hWave) != 0) return 0f;

            System.Threading.Thread.Sleep(55);
            waveInStop(hWave);
            waveInUnprepareHeader(hWave, ref hdr, hdrSize);

            int recordedBytes = (int)hdr.dwBytesRecorded;
            if (recordedBytes < fmt.nBlockAlign * 64) return 0f;
            int count = recordedBytes / 2;
            short[] pcm = new short[count];
            Marshal.Copy(bufPtr, pcm, 0, count);

            double sumSq = 0.0;
            for (int i = 0; i < count; i++) {
                double norm = pcm[i] / 32768.0;
                sumSq += norm * norm;
            }
            double rms = Math.Sqrt(sumSq / count);
            return (float)Math.Min(1.0, rms * 4.5);
        } catch {
            return 0f;
        } finally {
            if (hWave != IntPtr.Zero) { try { waveInClose(hWave); } catch {} }
            if (bufPtr != IntPtr.Zero) { try { Marshal.FreeHGlobal(bufPtr); } catch {} }
        }
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct WAVEFORMATEX {
        public ushort wFormatTag;
        public ushort nChannels;
        public uint nSamplesPerSec;
        public uint nAvgBytesPerSec;
        public ushort nBlockAlign;
        public ushort wBitsPerSample;
        public ushort cbSize;
    }

    [DllImport("winmm.dll")]
    private static extern int waveInOpen(out IntPtr hWaveIn, uint uDeviceID, ref WAVEFORMATEX lpFormat, IntPtr dwCallback, IntPtr dwInstance, uint dwFlags);
    [DllImport("winmm.dll")]
    private static extern int waveInStart(IntPtr hWaveIn);
    [DllImport("winmm.dll")]
    private static extern int waveInStop(IntPtr hWaveIn);
    [DllImport("winmm.dll")]
    private static extern int waveInClose(IntPtr hWaveIn);

    private static IntPtr _hWaveIn = IntPtr.Zero;

            public static void StartMicMonitor() {
        if (_hWaveIn != IntPtr.Zero) return;
        try {
            ushort[] channels = new ushort[] { 2, 1 };
            foreach (ushort ch in channels) {
                WAVEFORMATEX fmt = new WAVEFORMATEX {
                    wFormatTag = 1,
                    nChannels = ch,
                    nSamplesPerSec = 48000,
                    wBitsPerSample = 16,
                    nBlockAlign = (ushort)(ch * 2),
                    nAvgBytesPerSec = (uint)(48000 * ch * 2),
                    cbSize = 0
                };
                if (waveInOpen(out _hWaveIn, 0, ref fmt, IntPtr.Zero, IntPtr.Zero, 0) == 0 && _hWaveIn != IntPtr.Zero) {
                    waveInStart(_hWaveIn);
                    return;
                }
                _hWaveIn = IntPtr.Zero;
            }
        } catch { _hWaveIn = IntPtr.Zero; }
    }

    public static void StopMicMonitor() {
        if (_hWaveIn == IntPtr.Zero) return;
        try {
            waveInStop(_hWaveIn);
            waveInClose(_hWaveIn);
        } catch {}
        _hWaveIn = IntPtr.Zero;
    }

    [DllImport("user32.dll")]
    private static extern IntPtr GetForegroundWindow();

    [DllImport("user32.dll")]
    private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    private static extern int GetWindowText(IntPtr hWnd, StringBuilder lpString, int nMaxCount);

    public static string[] GetActiveAppInfo() {
        try {
            IntPtr hwnd = GetForegroundWindow();
            if (hwnd == IntPtr.Zero) return new string[] { "", "" };
            uint pid = 0;
            GetWindowThreadProcessId(hwnd, out pid);
            if (pid == 0) return new string[] { "", "" };
            StringBuilder sb = new StringBuilder(256);
            GetWindowText(hwnd, sb, 256);
            using (Process p = Process.GetProcessById((int)pid)) {
                return new string[] { p.ProcessName ?? "", sb.ToString() ?? "" };
            }
        } catch { return new string[] { "", "" }; }
    }

    private const int GWL_EXSTYLE       = -20;
    private const int WS_EX_TRANSPARENT = 0x00000020;
    private const int WS_EX_TOOLWINDOW  = 0x00000080;
    private const int WS_EX_NOACTIVATE  = 0x08000000;

    [DllImport("user32.dll")]
    private static extern int GetWindowLong(IntPtr hWnd, int nIndex);

    [DllImport("user32.dll")]
    private static extern int SetWindowLong(IntPtr hWnd, int nIndex, int dwNewLong);

    public static void MakeClickThroughOverlay(IntPtr hwnd) {
        try {
            if (hwnd == IntPtr.Zero) return;
            int exStyle = GetWindowLong(hwnd, GWL_EXSTYLE);
            SetWindowLong(hwnd, GWL_EXSTYLE, exStyle | WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE);
        } catch {}
    }
    private static volatile float _bgMicPeak = 0f;
    private static volatile bool _bgMicRunning = false;
    private static System.Threading.Thread _bgMicThread = null;

    public static void StartBackgroundMicThread() {
        if (_bgMicRunning) return;
        _bgMicRunning = true;
        _bgMicThread = new System.Threading.Thread(() => {
            while (_bgMicRunning) {
                float p = GetWaveInPeak();
                _bgMicPeak = p;
                int slept = 0;
                while (_bgMicRunning && slept < 140) {
                    System.Threading.Thread.Sleep(20);
                    slept += 20;
                }
            }
        });
        _bgMicThread.IsBackground = true;
        _bgMicThread.Start();
    }

    public static void StopBackgroundMicThread() {
        _bgMicRunning = false;
        _bgMicPeak = 0f;
    }

    public static float GetCachedWaveInPeak() {
        return _bgMicPeak;
    }

    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);

    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool UnregisterHotKey(IntPtr hWnd, int id);
}

public class DarkColorTable : ProfessionalColorTable {
    public override Color ToolStripDropDownBackground { get { return Color.FromArgb(255, 25, 25, 29); } }
    public override Color MenuBorder                  { get { return Color.FromArgb(255, 52, 52, 58); } }
    public override Color MenuItemBorder              { get { return Color.FromArgb(255, 64, 64, 72); } }
    public override Color MenuItemSelected            { get { return Color.FromArgb(255, 44, 44, 48); } }
    public override Color ImageMarginGradientBegin    { get { return Color.FromArgb(255, 25, 25, 29); } }
    public override Color ImageMarginGradientMiddle   { get { return Color.FromArgb(255, 25, 25, 29); } }
    public override Color ImageMarginGradientEnd      { get { return Color.FromArgb(255, 25, 25, 29); } }
    public override Color SeparatorDark               { get { return Color.FromArgb(255, 46, 46, 52); } }
    public override Color SeparatorLight              { get { return Color.FromArgb(255, 25, 25, 29); } }
    public override Color CheckBackground             { get { return Color.Transparent; } }
    public override Color CheckSelectedBackground     { get { return Color.Transparent; } }
    public override Color CheckPressedBackground      { get { return Color.Transparent; } }
}

public class DarkMenuRenderer : ToolStripProfessionalRenderer {
    public DarkMenuRenderer() : base(new DarkColorTable()) {
        this.RoundedEdges = false;
    }

    protected override void OnRenderItemText(ToolStripItemTextRenderEventArgs e) {
        e.TextColor = e.Item.ForeColor;
        base.OnRenderItemText(e);
    }

    protected override void OnRenderItemCheck(ToolStripItemImageRenderEventArgs e) {
        e.Graphics.SmoothingMode = SmoothingMode.AntiAlias;
        Rectangle r = e.ImageRectangle;
        using (Pen p = new Pen(Color.FromArgb(255, 48, 209, 88), 2.0f)) {
            p.StartCap = LineCap.Round;
            p.EndCap   = LineCap.Round;
            p.LineJoin = LineJoin.Round;
            Point[] pts = new Point[] {
                new Point(r.Left + 3, r.Top + r.Height / 2),
                new Point(r.Left + r.Width / 2 - 1, r.Bottom - 4),
                new Point(r.Right - 3, r.Top + 4)
            };
            e.Graphics.DrawLines(p, pts);
        }
    }

    protected override void OnRenderSeparator(ToolStripSeparatorRenderEventArgs e) {
        int y = e.Item.Height / 2;
        using (Pen p = new Pen(Color.FromArgb(255, 46, 46, 52), 1.0f)) {
            e.Graphics.DrawLine(p, 10, y, e.Item.Width - 10, y);
        }
    }
}
'@

if ((-not ("AudioControl" -as [type])) -or (-not ("DarkMenuRenderer" -as [type]))) {
    Add-Type -TypeDefinition $csharpCode -ReferencedAssemblies "System.Windows.Forms", "System.Drawing"
}

$mutexName   = "Local\QRD_A55_Audio_Hub_SingleInstance"
$showEvtName = "Local\QRD_A55_Audio_Hub_ShowWindow"
$createdNew  = $false
$script:AppMutex = New-Object System.Threading.Mutex($true, $mutexName, [ref]$createdNew)
if (-not $createdNew) {
    try {
        $evt = [System.Threading.EventWaitHandle]::OpenExisting($showEvtName)
        $evt.Set() | Out-Null
        $evt.Dispose()
    } catch {}
    exit 0
}
$script:ShowEvent = New-Object System.Threading.EventWaitHandle($false, [System.Threading.EventResetMode]::AutoReset, $showEvtName)

$cliArgs     = [Environment]::GetCommandLineArgs()
$startInTray = ($cliArgs -contains "--tray") -or ($cliArgs -contains "-tray")

$exePath = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
if ($exePath -and ($exePath -notmatch 'powershell|pwsh')) {
    $appDir = [System.IO.Path]::GetDirectoryName($exePath)
} elseif ($PSScriptRoot) {
    $appDir = $PSScriptRoot
} else {
    $appDir = "C:\QRD_A55_Hub"
}
if (-not (Test-Path $appDir)) { New-Item -ItemType Directory -Path $appDir -Force | Out-Null }

$statePath    = Join-Path $appDir "hub_state.json"
$iconPath     = Join-Path $appDir "qrd_a55.ico"
$iconPng      = Join-Path $appDir "qrd_a55_256.png"
$autoTaskName = "QRD_A55_Audio_Hub_AutoStart"

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="QRD A55 Audio Hub"
        Height="774" Width="964"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        ShowInTaskbar="True" WindowStartupLocation="CenterScreen"
        ResizeMode="CanMinimize" UseLayoutRounding="True" SnapsToDevicePixels="True"
        TextOptions.TextFormattingMode="Ideal" TextOptions.TextRenderingMode="ClearType"
        FontFamily="Segoe UI Variable Display, Segoe UI Variable Text, Segoe UI">
  <Window.Resources>
    <Style x:Key="WinCtrlBtn" TargetType="Button">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid Width="30" Height="30">
              <Ellipse Fill="#14FFFFFF"/>
              <Ellipse x:Name="hover" Fill="#26FFFFFF" Opacity="0"/>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Grid>
            <ControlTemplate.Triggers>
              <EventTrigger RoutedEvent="MouseEnter"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="hover" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.15"/></Storyboard></BeginStoryboard></EventTrigger>
              <EventTrigger RoutedEvent="MouseLeave"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="hover" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.20"/></Storyboard></BeginStoryboard></EventTrigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="WinCloseBtn" TargetType="Button">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid Width="30" Height="30">
              <Ellipse Fill="#14FFFFFF"/>
              <Ellipse x:Name="hover" Fill="#CCFF453A" Opacity="0"/>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Grid>
            <ControlTemplate.Triggers>
              <EventTrigger RoutedEvent="MouseEnter"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="hover" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.15"/></Storyboard></BeginStoryboard></EventTrigger>
              <EventTrigger RoutedEvent="MouseLeave"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="hover" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.20"/></Storyboard></BeginStoryboard></EventTrigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="SegTabBtn" TargetType="Button">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid Background="Transparent" Height="36">
              <Border x:Name="hov" Background="#0EFFFFFF" CornerRadius="9" Opacity="0"/>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Grid>
            <ControlTemplate.Triggers>
              <EventTrigger RoutedEvent="MouseEnter"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.14"/></Storyboard></BeginStoryboard></EventTrigger>
              <EventTrigger RoutedEvent="MouseLeave"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.18"/></Storyboard></BeginStoryboard></EventTrigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="GlassCardBtn" TargetType="Button">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid>
              <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="16" Padding="14,12"/>
              <Border x:Name="hov" Background="#0DFFFFFF" CornerRadius="16" Opacity="0"/>
              <ContentPresenter HorizontalAlignment="Stretch" VerticalAlignment="Stretch" Margin="16,12"/>
            </Grid>
            <ControlTemplate.Triggers>
              <EventTrigger RoutedEvent="MouseEnter"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.16"/></Storyboard></BeginStoryboard></EventTrigger>
              <EventTrigger RoutedEvent="MouseLeave"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.20"/></Storyboard></BeginStoryboard></EventTrigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="hov" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="MiniChipBtn" TargetType="Button">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid>
              <Border x:Name="bg" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="9"/>
              <Border x:Name="hov" Background="#14FFFFFF" CornerRadius="9" Opacity="0"/>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="10,4.5"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="hov" Property="Opacity" Value="1"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="hov" Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="PrimaryPillBtn" TargetType="Button">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid>
              <Border x:Name="bd" Background="#F5F5F7" CornerRadius="10" Padding="16,8"/>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="16,8"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Opacity" Value="0.88"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="bd" Property="Opacity" Value="0.72"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="SecondaryPillBtn" TargetType="Button">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid>
              <Border Background="#18FFFFFF" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="10" Padding="14,8"/>
              <Border x:Name="hov" Background="#16FFFFFF" CornerRadius="10" Opacity="0"/>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="14,8"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="hov" Property="Opacity" Value="1"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="hov" Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="AppleThumb" TargetType="Thumb">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Thumb">
            <Grid Width="20" Height="20" Background="Transparent">
              <Ellipse x:Name="halo" Width="20" Height="20" Fill="#28FFFFFF" Opacity="0"/>
              <Ellipse x:Name="knob" Width="15" Height="15" Fill="#F5F5F7" RenderTransformOrigin="0.5,0.5">
                <Ellipse.RenderTransform><ScaleTransform x:Name="knobScale" ScaleX="1" ScaleY="1"/></Ellipse.RenderTransform>
                <Ellipse.Effect><DropShadowEffect BlurRadius="6" ShadowDepth="1.5" Opacity="0.45" Color="#000000"/></Ellipse.Effect>
              </Ellipse>
            </Grid>
            <ControlTemplate.Triggers>
              <EventTrigger RoutedEvent="MouseEnter"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="knobScale" Storyboard.TargetProperty="ScaleX" To="1.16" Duration="0:0:0.14"/><DoubleAnimation Storyboard.TargetName="knobScale" Storyboard.TargetProperty="ScaleY" To="1.16" Duration="0:0:0.14"/><DoubleAnimation Storyboard.TargetName="halo" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.14"/></Storyboard></BeginStoryboard></EventTrigger>
              <EventTrigger RoutedEvent="MouseLeave"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="knobScale" Storyboard.TargetProperty="ScaleX" To="1.0" Duration="0:0:0.18"/><DoubleAnimation Storyboard.TargetName="knobScale" Storyboard.TargetProperty="ScaleY" To="1.0" Duration="0:0:0.18"/><DoubleAnimation Storyboard.TargetName="halo" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.18"/></Storyboard></BeginStoryboard></EventTrigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="SliderTrackBtn" TargetType="RepeatButton">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="IsTabStop" Value="False"/>
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"/></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="AppleHSlider" TargetType="Slider">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Height" Value="24"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Slider">
            <Grid VerticalAlignment="Center" Height="24">
              <Border Height="4" CornerRadius="2" Background="#2C2C30" VerticalAlignment="Center" Margin="8,0"/>
              <Track x:Name="PART_Track" VerticalAlignment="Center">
                <Track.DecreaseRepeatButton>
                  <RepeatButton Command="Slider.DecreaseLarge" OverridesDefaultStyle="True" Focusable="False" IsTabStop="False">
                    <RepeatButton.Template><ControlTemplate TargetType="RepeatButton"><Border Height="4" CornerRadius="2,0,0,2" Background="#E5E5EA" VerticalAlignment="Center" Margin="8,0,0,0"/></ControlTemplate></RepeatButton.Template>
                  </RepeatButton>
                </Track.DecreaseRepeatButton>
                <Track.IncreaseRepeatButton><RepeatButton Command="Slider.IncreaseLarge" Style="{StaticResource SliderTrackBtn}"/></Track.IncreaseRepeatButton>
                <Track.Thumb><Thumb Style="{StaticResource AppleThumb}"/></Track.Thumb>
              </Track>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="AppleVSlider" TargetType="Slider">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Orientation" Value="Vertical"/>
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Width" Value="28"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Slider">
            <Grid HorizontalAlignment="Center" Width="28">
              <Border Width="4" CornerRadius="2" Background="#2A2A2E" HorizontalAlignment="Center" Margin="0,8"/>
              <Border Width="14" Height="1" Background="#2EFFFFFF" HorizontalAlignment="Center" VerticalAlignment="Center"/>
              <Track x:Name="PART_Track" HorizontalAlignment="Center">
                <Track.DecreaseRepeatButton>
                  <RepeatButton Command="Slider.DecreaseLarge" OverridesDefaultStyle="True" Focusable="False" IsTabStop="False">
                    <RepeatButton.Template><ControlTemplate TargetType="RepeatButton"><Border Width="4" CornerRadius="0,0,2,2" Background="#B8D4FF" HorizontalAlignment="Center" Margin="0,0,0,8"/></ControlTemplate></RepeatButton.Template>
                  </RepeatButton>
                </Track.DecreaseRepeatButton>
                <Track.IncreaseRepeatButton><RepeatButton Command="Slider.IncreaseLarge" Style="{StaticResource SliderTrackBtn}"/></Track.IncreaseRepeatButton>
                <Track.Thumb><Thumb Style="{StaticResource AppleThumb}"/></Track.Thumb>
              </Track>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="AppleProgress" TargetType="ProgressBar">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Height" Value="5"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ProgressBar">
            <Grid Height="{TemplateBinding Height}">
              <Border x:Name="PART_Track" Background="#22FFFFFF" CornerRadius="2.5"/>
              <Border x:Name="PART_Indicator" Background="{TemplateBinding Foreground}" CornerRadius="2.5" HorizontalAlignment="Left"/>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Grid x:Name="WindowShell" Margin="22" Opacity="0" RenderTransformOrigin="0.5,0.5">
    <Grid.RenderTransform><TranslateTransform x:Name="CardSlide" Y="12"/></Grid.RenderTransform>
    <Border CornerRadius="22" Background="#111113">
      <Border.Effect><DropShadowEffect BlurRadius="28" ShadowDepth="8" Direction="270" Opacity="0.6" Color="#000000"/></Border.Effect>
    </Border>
    <Border CornerRadius="22" BorderBrush="#24FFFFFF" BorderThickness="1">
      <Border.Background>
        <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
          <GradientStop Color="#17171A" Offset="0"/>
          <GradientStop Color="#101012" Offset="1"/>
        </LinearGradientBrush>
      </Border.Background>
      <Grid>
        <Grid Margin="28,22,28,24">
          <Grid.RowDefinitions>
            <RowDefinition Height="52"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="122"/>
          </Grid.RowDefinitions>

          <Grid x:Name="HeaderDrag" Grid.Row="0" Background="Transparent">
            <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
              <Image x:Name="HeaderIcon" Width="40" Height="40" Margin="0,0,14,0" RenderOptions.BitmapScalingMode="HighQuality" VerticalAlignment="Center"/>
              <StackPanel VerticalAlignment="Center">
                <StackPanel Orientation="Horizontal">
                  <TextBlock Text="QRD A55" Foreground="#F5F5F7" FontSize="20" FontWeight="SemiBold"/>
                  <TextBlock Text=" Audio Hub" Foreground="#8E8E93" FontSize="20" FontWeight="Light"/>
                </StackPanel>
                <StackPanel Orientation="Horizontal" Margin="0,2,0,0">
                  <Ellipse x:Name="HeadsetDot" Width="6" Height="6" Fill="#30D158" Margin="0,0,6,0" VerticalAlignment="Center"/>
                  <TextBlock x:Name="HeadsetStatusText" Text="Conectado &#183; 2.4 GHz" Foreground="#8E8E93" FontSize="11.5"/>
                  <TextBlock Text="   &#183;   " Foreground="#48484A" FontSize="11"/>
                  <Ellipse x:Name="StatusDot" Width="6" Height="6" Fill="#30D158" Margin="0,0,6,0" VerticalAlignment="Center"/>
                  <TextBlock x:Name="StatusText" Text="Motor de &#225;udio ativo" Foreground="#8E8E93" FontSize="11.5"/>
                </StackPanel>
              </StackPanel>
            </StackPanel>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
              <Button x:Name="BtnMinimize" Style="{StaticResource WinCtrlBtn}" Margin="0,0,8,0" ToolTip="Minimizar">
                <TextBlock Text="&#8211;" Foreground="#D1D1D6" FontSize="14" Margin="0,-2,0,0"/>
              </Button>
              <Button x:Name="BtnClose" Style="{StaticResource WinCloseBtn}" ToolTip="Ocultar na bandeja do sistema">
                <TextBlock Text="&#215;" Foreground="#D1D1D6" FontSize="16" Margin="0,-2,0,0"/>
              </Button>
            </StackPanel>
          </Grid>

          <StackPanel Grid.Row="1" Margin="0,16,0,14">
            <Border Background="#0EFFFFFF" BorderBrush="#18FFFFFF" BorderThickness="1" CornerRadius="13" Padding="4">
              <Grid x:Name="SegGrid">
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition x:Name="ColCustom" Width="0"/>
                </Grid.ColumnDefinitions>
                <Border x:Name="ActivePill" Grid.Column="0" CornerRadius="9.5" Background="#2C2C30" BorderBrush="#26FFFFFF" BorderThickness="1">
                  <Border.RenderTransform><TranslateTransform x:Name="PillTranslate" X="0"/></Border.RenderTransform>
                  <Border.Effect><DropShadowEffect BlurRadius="8" ShadowDepth="1.5" Opacity="0.32" Color="#000000"/></Border.Effect>
                </Border>
                <Button x:Name="BtnPreset0" Grid.Column="0" Style="{StaticResource SegTabBtn}"><TextBlock x:Name="TabTxt0" Text="Competitivo" Foreground="#F5F5F7" FontSize="13" FontWeight="SemiBold"/></Button>
                <Button x:Name="BtnPreset1" Grid.Column="1" Style="{StaticResource SegTabBtn}"><TextBlock x:Name="TabTxt1" Text="Imers&#227;o" Foreground="#8E8E93" FontSize="13" FontWeight="Normal"/></Button>
                <Button x:Name="BtnPreset2" Grid.Column="2" Style="{StaticResource SegTabBtn}"><TextBlock x:Name="TabTxt2" Text="M&#250;sica" Foreground="#8E8E93" FontSize="13" FontWeight="Normal"/></Button>
                <Button x:Name="BtnPreset3" Grid.Column="3" Style="{StaticResource SegTabBtn}"><TextBlock x:Name="TabTxt3" Text="Refer&#234;ncia" Foreground="#8E8E93" FontSize="13" FontWeight="Normal"/></Button>
                <Button x:Name="BtnPreset4" Grid.Column="4" Style="{StaticResource SegTabBtn}" Visibility="Collapsed"><TextBlock x:Name="TabTxt4" Text="Personalizado" Foreground="#8E8E93" FontSize="13" FontWeight="Normal"/></Button>
              </Grid>
            </Border>
            <TextBlock x:Name="ProfileDesc" Text="Passos e detalhes t&#225;ticos em evid&#234;ncia, com graves controlados." Foreground="#8E8E93" FontSize="12" HorizontalAlignment="Center" Margin="0,9,0,0"/>
            <Border Background="#0AFFFFFF" BorderBrush="#15FFFFFF" BorderThickness="1" CornerRadius="12" Padding="12,7" Margin="0,10,0,0">
              <Grid>
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                  <Button x:Name="BtnAutoToggle" Style="{StaticResource MiniChipBtn}" Background="#1630D158" BorderBrush="#3830D158">
                    <StackPanel Orientation="Horizontal">
                      <Ellipse x:Name="AutoDot" Width="6" Height="6" Fill="#30D158" Margin="0,0,6,0" VerticalAlignment="Center"/>
                      <TextBlock x:Name="AutoToggleTxt" Text="Auto-Perfil: Ativo" Foreground="#E5E5EA" FontSize="11.5" FontWeight="Medium"/>
                    </StackPanel>
                  </Button>
                  <TextBlock Text="  &#183;  " Foreground="#48484A" FontSize="11.5" VerticalAlignment="Center"/>
                  <TextBlock x:Name="AutoStatusText" Text="Aguardando jogo vinculado..." Foreground="#8E8E93" FontSize="11.5" VerticalAlignment="Center"/>
                </StackPanel>
                <Button x:Name="BtnOpenAutoRules" Style="{StaticResource MiniChipBtn}" Background="#12FFFFFF" BorderBrush="#20FFFFFF" HorizontalAlignment="Right" VerticalAlignment="Center">
                  <TextBlock x:Name="BtnAutoRulesTxt" Text="+ Vincular jogo (0)" Foreground="#F5F5F7" FontSize="11.5" FontWeight="Medium"/>
                </Button>
              </Grid>
            </Border>
          </StackPanel>

          <Border Grid.Row="2" Background="#0AFFFFFF" BorderBrush="#16FFFFFF" BorderThickness="1" CornerRadius="18" Padding="24,16,24,14">
            <Grid>
              <Grid.RowDefinitions>
                <RowDefinition Height="32"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="22"/>
                <RowDefinition Height="18"/>
              </Grid.RowDefinitions>
              <Grid Grid.Row="0" Margin="0,0,0,4">
                <TextBlock Text="Equalizador" Foreground="#F5F5F7" FontSize="14.5" FontWeight="SemiBold" VerticalAlignment="Center"/>
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                  <TextBlock Text="Preamp" Foreground="#8E8E93" FontSize="12" VerticalAlignment="Center" Margin="0,0,8,0"/>
                  <Slider x:Name="SliderPreamp" Style="{StaticResource AppleHSlider}" Width="128" Minimum="-12" Maximum="6" Value="-5.5" TickFrequency="0.5" IsSnapToTickEnabled="True" VerticalAlignment="Center"/>
                  <TextBlock x:Name="ValPreamp" Text="-5.5 dB" Foreground="#E5E5EA" FontSize="12" FontWeight="Medium" Width="56" TextAlignment="Right" VerticalAlignment="Center"/>
                </StackPanel>
              </Grid>
              <UniformGrid Grid.Row="1" Columns="10" Rows="1" Margin="0,8,0,6">
                <Slider x:Name="Sl0" Style="{StaticResource AppleVSlider}" Minimum="-12" Maximum="12" Value="-4" TickFrequency="0.5" IsSnapToTickEnabled="True" HorizontalAlignment="Center"/>
                <Slider x:Name="Sl1" Style="{StaticResource AppleVSlider}" Minimum="-12" Maximum="12" Value="-4" TickFrequency="0.5" IsSnapToTickEnabled="True" HorizontalAlignment="Center"/>
                <Slider x:Name="Sl2" Style="{StaticResource AppleVSlider}" Minimum="-12" Maximum="12" Value="-2" TickFrequency="0.5" IsSnapToTickEnabled="True" HorizontalAlignment="Center"/>
                <Slider x:Name="Sl3" Style="{StaticResource AppleVSlider}" Minimum="-12" Maximum="12" Value="0" TickFrequency="0.5" IsSnapToTickEnabled="True" HorizontalAlignment="Center"/>
                <Slider x:Name="Sl4" Style="{StaticResource AppleVSlider}" Minimum="-12" Maximum="12" Value="0" TickFrequency="0.5" IsSnapToTickEnabled="True" HorizontalAlignment="Center"/>
                <Slider x:Name="Sl5" Style="{StaticResource AppleVSlider}" Minimum="-12" Maximum="12" Value="0" TickFrequency="0.5" IsSnapToTickEnabled="True" HorizontalAlignment="Center"/>
                <Slider x:Name="Sl6" Style="{StaticResource AppleVSlider}" Minimum="-12" Maximum="12" Value="3.5" TickFrequency="0.5" IsSnapToTickEnabled="True" HorizontalAlignment="Center"/>
                <Slider x:Name="Sl7" Style="{StaticResource AppleVSlider}" Minimum="-12" Maximum="12" Value="5.5" TickFrequency="0.5" IsSnapToTickEnabled="True" HorizontalAlignment="Center"/>
                <Slider x:Name="Sl8" Style="{StaticResource AppleVSlider}" Minimum="-12" Maximum="12" Value="4" TickFrequency="0.5" IsSnapToTickEnabled="True" HorizontalAlignment="Center"/>
                <Slider x:Name="Sl9" Style="{StaticResource AppleVSlider}" Minimum="-12" Maximum="12" Value="1.5" TickFrequency="0.5" IsSnapToTickEnabled="True" HorizontalAlignment="Center"/>
              </UniformGrid>
              <UniformGrid Grid.Row="2" Columns="10" Rows="1">
                <TextBlock x:Name="Lb0" Text="-4.0" Foreground="#E5E5EA" FontSize="11.5" FontWeight="Medium" HorizontalAlignment="Center"/>
                <TextBlock x:Name="Lb1" Text="-4.0" Foreground="#E5E5EA" FontSize="11.5" FontWeight="Medium" HorizontalAlignment="Center"/>
                <TextBlock x:Name="Lb2" Text="-2.0" Foreground="#E5E5EA" FontSize="11.5" FontWeight="Medium" HorizontalAlignment="Center"/>
                <TextBlock x:Name="Lb3" Text="0.0" Foreground="#E5E5EA" FontSize="11.5" FontWeight="Medium" HorizontalAlignment="Center"/>
                <TextBlock x:Name="Lb4" Text="0.0" Foreground="#E5E5EA" FontSize="11.5" FontWeight="Medium" HorizontalAlignment="Center"/>
                <TextBlock x:Name="Lb5" Text="0.0" Foreground="#E5E5EA" FontSize="11.5" FontWeight="Medium" HorizontalAlignment="Center"/>
                <TextBlock x:Name="Lb6" Text="+3.5" Foreground="#E5E5EA" FontSize="11.5" FontWeight="Medium" HorizontalAlignment="Center"/>
                <TextBlock x:Name="Lb7" Text="+5.5" Foreground="#E5E5EA" FontSize="11.5" FontWeight="Medium" HorizontalAlignment="Center"/>
                <TextBlock x:Name="Lb8" Text="+4.0" Foreground="#E5E5EA" FontSize="11.5" FontWeight="Medium" HorizontalAlignment="Center"/>
                <TextBlock x:Name="Lb9" Text="+1.5" Foreground="#E5E5EA" FontSize="11.5" FontWeight="Medium" HorizontalAlignment="Center"/>
              </UniformGrid>
              <UniformGrid Grid.Row="3" Columns="10" Rows="1">
                <TextBlock Text="31 Hz" Foreground="#6E6E73" FontSize="10.5" HorizontalAlignment="Center"/>
                <TextBlock Text="62 Hz" Foreground="#6E6E73" FontSize="10.5" HorizontalAlignment="Center"/>
                <TextBlock Text="125 Hz" Foreground="#6E6E73" FontSize="10.5" HorizontalAlignment="Center"/>
                <TextBlock Text="250 Hz" Foreground="#6E6E73" FontSize="10.5" HorizontalAlignment="Center"/>
                <TextBlock Text="500 Hz" Foreground="#6E6E73" FontSize="10.5" HorizontalAlignment="Center"/>
                <TextBlock Text="1 kHz" Foreground="#6E6E73" FontSize="10.5" HorizontalAlignment="Center"/>
                <TextBlock Text="2 kHz" Foreground="#6E6E73" FontSize="10.5" HorizontalAlignment="Center"/>
                <TextBlock Text="4 kHz" Foreground="#6E6E73" FontSize="10.5" HorizontalAlignment="Center"/>
                <TextBlock Text="8 kHz" Foreground="#6E6E73" FontSize="10.5" HorizontalAlignment="Center"/>
                <TextBlock Text="16 kHz" Foreground="#6E6E73" FontSize="10.5" HorizontalAlignment="Center"/>
              </UniformGrid>
            </Grid>
          </Border>

          <Grid Grid.Row="3" Margin="0,14,0,0">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="1.12*"/>
              <ColumnDefinition Width="1.18*"/>
              <ColumnDefinition Width="1.45*"/>
              <ColumnDefinition Width="0.78*"/>
            </Grid.ColumnDefinitions>

            <Border Grid.Column="0" Background="#0AFFFFFF" BorderBrush="#16FFFFFF" BorderThickness="1" CornerRadius="16" Padding="17,13" Margin="0,0,6,0">
              <Grid>
                <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
                <Grid Grid.Row="0">
                  <TextBlock Text="Volume" Foreground="#8E8E93" FontSize="12" VerticalAlignment="Center"/>
                  <TextBlock x:Name="ValVol" Text="50%" Foreground="#F5F5F7" FontSize="19" FontWeight="Light" HorizontalAlignment="Right"/>
                </Grid>
                <Slider x:Name="SliderVol" Grid.Row="1" Style="{StaticResource AppleHSlider}" Minimum="0" Maximum="100" Value="50" TickFrequency="1" IsSnapToTickEnabled="True" VerticalAlignment="Bottom"/>
              </Grid>
            </Border>

            <Border Grid.Column="1" Background="#0AFFFFFF" BorderBrush="#16FFFFFF" BorderThickness="1" CornerRadius="16" Padding="17,13" Margin="5,0,5,0">
              <Grid>
                <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
                <Grid Grid.Row="0">
                  <TextBlock x:Name="BatTitle" Text="Bateria estimada" Foreground="#8E8E93" FontSize="12" VerticalAlignment="Center"/>
                  <TextBlock x:Name="BatPercent" Text="100%" Foreground="#F5F5F7" FontSize="19" FontWeight="Light" HorizontalAlignment="Right"/>
                </Grid>
                <ProgressBar x:Name="BatBar" Grid.Row="1" Style="{StaticResource AppleProgress}" Minimum="0" Maximum="100" Value="100" Foreground="#30D158" Margin="0,12,0,0"/>
                <TextBlock x:Name="BatSub" Grid.Row="2" Text="~35.0 h restantes" Foreground="#8E8E93" FontSize="11" VerticalAlignment="Bottom"/>
              </Grid>
            </Border>

            <Border x:Name="MicCardBorder" Grid.Column="2" Background="#0AFFFFFF" BorderBrush="#16FFFFFF" BorderThickness="1" CornerRadius="16" Padding="16,11" Margin="5,0,5,0">
              <Grid>
                <Grid.RowDefinitions>
                  <RowDefinition Height="Auto"/>
                  <RowDefinition Height="*"/>
                  <RowDefinition Height="Auto"/>
                </Grid.RowDefinitions>
                <Grid Grid.Row="0">
                  <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                    <Ellipse x:Name="MicDot" Width="7" Height="7" Fill="#30D158" Margin="0,0,7,0" VerticalAlignment="Center"/>
                    <TextBlock Text="Microfone" Foreground="#8E8E93" FontSize="12" VerticalAlignment="Center"/>
                  </StackPanel>
                  <Button x:Name="BtnMicMute" Style="{StaticResource MiniChipBtn}" Background="#1630D158" BorderBrush="#3830D158" HorizontalAlignment="Right" VerticalAlignment="Center">
                    <TextBlock x:Name="MicMuteTxt" Text="Ativo" Foreground="#E5E5EA" FontSize="11" FontWeight="Medium"/>
                  </Button>
                </Grid>
                <Grid Grid.Row="1" VerticalAlignment="Center">
                  <Border Background="#22FFFFFF" CornerRadius="3" Height="6">
                    <Border x:Name="MicMeterFill" Background="#30D158" CornerRadius="3" Height="6" RenderTransformOrigin="0,0.5">
                      <Border.RenderTransform><ScaleTransform x:Name="MicMeterScale" ScaleX="0" ScaleY="1"/></Border.RenderTransform>
                    </Border>
                  </Border>
                </Grid>
                <Grid Grid.Row="2">
                  <Button x:Name="BtnMicClean" Style="{StaticResource MiniChipBtn}" Background="#12FFFFFF" BorderBrush="#20FFFFFF" HorizontalAlignment="Left" VerticalAlignment="Center" ToolTip="Corta graves abafados e refor&#231;a clareza da voz no Equalizer APO">
                    <StackPanel Orientation="Horizontal">
                      <Ellipse x:Name="MicCleanDot" Width="5.5" Height="5.5" Fill="#6E6E73" Margin="0,0,6,0" VerticalAlignment="Center"/>
                      <TextBlock x:Name="MicCleanTxt" Text="Voz limpa" Foreground="#8E8E93" FontSize="10.5" FontWeight="Medium"/>
                    </StackPanel>
                  </Button>
                  <TextBlock x:Name="MicLevelTxt" Text="0%" Foreground="#6E6E73" FontSize="10.5" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                </Grid>
              </Grid>
            </Border>

            <Button x:Name="BtnWinSound" Grid.Column="3" Style="{StaticResource GlassCardBtn}" Background="#0AFFFFFF" BorderBrush="#16FFFFFF" Margin="6,0,0,0">
              <Grid>
                <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
                <TextBlock Grid.Row="0" Text="Sa&#237;da" Foreground="#8E8E93" FontSize="12"/>
                <StackPanel Grid.Row="1" VerticalAlignment="Bottom">
                  <TextBlock Text="Espacial" Foreground="#F5F5F7" FontSize="18" FontWeight="Light"/>
                  <TextBlock Text="Windows Sonic" Foreground="#6E6E73" FontSize="10.5" Margin="0,2,0,0"/>
                </StackPanel>
              </Grid>
            </Button>
          </Grid>
        </Grid>

        <Border x:Name="CustomNoticeOverlay" Background="#BA09090B" CornerRadius="22" Panel.ZIndex="50" Visibility="Collapsed" Opacity="0">
          <Border Background="#1C1C20" BorderBrush="#2EFFFFFF" BorderThickness="1" CornerRadius="18" Width="430" Padding="26,24" HorizontalAlignment="Center" VerticalAlignment="Center" RenderTransformOrigin="0.5,0.5">
            <Border.RenderTransform><ScaleTransform x:Name="CustomNoticeScale" ScaleX="0.94" ScaleY="0.94"/></Border.RenderTransform>
            <Border.Effect><DropShadowEffect BlurRadius="26" ShadowDepth="10" Opacity="0.65" Color="#000000"/></Border.Effect>
            <StackPanel>
              <TextBlock x:Name="CustomNoticeTitle" Text="Perfil personalizado" Foreground="#F5F5F7" FontSize="17" FontWeight="SemiBold"/>
              <TextBlock x:Name="CustomNoticeBody" Text="Voc&#234; ajustou o &#225;udio manualmente. Uma nova aba Personalizado ser&#225; aberta para o seu perfil." Foreground="#B8B8BE" FontSize="13" TextWrapping="Wrap" Margin="0,10,0,22" LineHeight="19"/>
              <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                <Button x:Name="BtnCustomCancel" Style="{StaticResource SecondaryPillBtn}" Margin="0,0,10,0">
                  <TextBlock Text="Cancelar" Foreground="#E5E5EA" FontSize="12.5" FontWeight="Medium"/>
                </Button>
                <Button x:Name="BtnCustomConfirm" Style="{StaticResource PrimaryPillBtn}">
                  <TextBlock x:Name="CustomConfirmTxt" Text="Abrir aba" Foreground="#111113" FontSize="12.5" FontWeight="SemiBold"/>
                </Button>
              </StackPanel>
            </StackPanel>
          </Border>
        </Border>

        <Border x:Name="AutoProfileOverlay" Background="#C209090B" CornerRadius="22" Panel.ZIndex="60" Visibility="Collapsed" Opacity="0">
          <Border Background="#19191D" BorderBrush="#2EFFFFFF" BorderThickness="1" CornerRadius="20" Width="610" Padding="26,24" HorizontalAlignment="Center" VerticalAlignment="Center" RenderTransformOrigin="0.5,0.5">
            <Border.RenderTransform><ScaleTransform x:Name="AutoModalScale" ScaleX="0.95" ScaleY="0.95"/></Border.RenderTransform>
            <Border.Effect><DropShadowEffect BlurRadius="28" ShadowDepth="10" Opacity="0.7" Color="#000000"/></Border.Effect>
            <StackPanel>
              <Grid>
                <TextBlock Text="Troca Autom&#225;tica por Jogo ou App" Foreground="#F5F5F7" FontSize="17" FontWeight="SemiBold" VerticalAlignment="Center"/>
                <Button x:Name="BtnCloseAutoModal" Style="{StaticResource WinCtrlBtn}" HorizontalAlignment="Right">
                  <TextBlock Text="&#215;" Foreground="#D1D1D6" FontSize="16" Margin="0,-2,0,0"/>
                </Button>
              </Grid>
              <TextBlock Text="Vincule um jogo ou programa a um perfil. O Hub alterna sozinho ao abrir, mostra um aviso discreto e restaura ao sair." Foreground="#8E8E93" FontSize="12" TextWrapping="Wrap" Margin="0,6,0,16"/>
              <Grid Margin="0,0,0,6">
                <TextBlock Text="Aplicativos abertos agora (clique para selecionar):" Foreground="#B8B8BE" FontSize="11.5" VerticalAlignment="Center"/>
                <Button x:Name="BtnRefreshApps" Style="{StaticResource MiniChipBtn}" Background="#12FFFFFF" BorderBrush="#20FFFFFF" HorizontalAlignment="Right">
                  <TextBlock Text="Atualizar lista" Foreground="#D1D1D6" FontSize="11"/>
                </Button>
              </Grid>
              <Border Background="#111114" BorderBrush="#1CFFFFFF" BorderThickness="1" CornerRadius="11" Padding="6" Height="104" Margin="0,0,0,12">
                <ScrollViewer VerticalScrollBarVisibility="Auto"><WrapPanel x:Name="RunningAppsPanel"/></ScrollViewer>
              </Border>
              <TextBlock Text="Nome do processo ou jogo (ex: Fortnite, Deadlock, re4, Spotify):" Foreground="#B8B8BE" FontSize="11.5" Margin="0,0,0,6"/>
              <Border Background="#111114" BorderBrush="#24FFFFFF" BorderThickness="1" CornerRadius="10" Padding="10,7" Margin="0,0,0,14">
                <TextBox x:Name="TxtProcInput" Background="Transparent" BorderThickness="0" Foreground="#F5F5F7" CaretBrush="#F5F5F7" FontSize="12.5"/>
              </Border>
              <TextBlock Text="Perfil de &#225;udio vinculado:" Foreground="#B8B8BE" FontSize="11.5" Margin="0,0,0,7"/>
              <Grid Margin="0,0,0,16">
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <WrapPanel Grid.Column="0" VerticalAlignment="Center">
                  <Button x:Name="BtnRuleProf0" Style="{StaticResource MiniChipBtn}" Background="#2C2C30" BorderBrush="#44FFFFFF" Margin="0,0,6,4"><TextBlock Text="Competitivo" Foreground="#F5F5F7" FontSize="11.5" FontWeight="SemiBold"/></Button>
                  <Button x:Name="BtnRuleProf1" Style="{StaticResource MiniChipBtn}" Background="#12FFFFFF" BorderBrush="#20FFFFFF" Margin="0,0,6,4"><TextBlock Text="Imers&#227;o" Foreground="#8E8E93" FontSize="11.5"/></Button>
                  <Button x:Name="BtnRuleProf2" Style="{StaticResource MiniChipBtn}" Background="#12FFFFFF" BorderBrush="#20FFFFFF" Margin="0,0,6,4"><TextBlock Text="M&#250;sica" Foreground="#8E8E93" FontSize="11.5"/></Button>
                  <Button x:Name="BtnRuleProf3" Style="{StaticResource MiniChipBtn}" Background="#12FFFFFF" BorderBrush="#20FFFFFF" Margin="0,0,6,4"><TextBlock Text="Refer&#234;ncia" Foreground="#8E8E93" FontSize="11.5"/></Button>
                  <Button x:Name="BtnRuleProf4" Style="{StaticResource MiniChipBtn}" Background="#12FFFFFF" BorderBrush="#20FFFFFF" Margin="0,0,6,4" Visibility="Collapsed"><TextBlock Text="Personalizado" Foreground="#8E8E93" FontSize="11.5"/></Button>
                </WrapPanel>
                <Button x:Name="BtnAddAutoRule" Grid.Column="1" Style="{StaticResource PrimaryPillBtn}" Margin="10,0,0,4" VerticalAlignment="Center">
                  <TextBlock Text="Vincular" Foreground="#111113" FontSize="12" FontWeight="SemiBold"/>
                </Button>
              </Grid>
              <Grid Margin="0,0,0,6">
                <TextBlock Text="Regras configuradas:" Foreground="#B8B8BE" FontSize="11.5" VerticalAlignment="Center"/>
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                  <Button x:Name="BtnAutoStart" Style="{StaticResource MiniChipBtn}" Background="#12FFFFFF" BorderBrush="#20FFFFFF" Margin="0,0,6,0">
                    <StackPanel Orientation="Horizontal">
                      <Ellipse x:Name="AutoStartDot" Width="5.5" Height="5.5" Fill="#6E6E73" Margin="0,0,6,0" VerticalAlignment="Center"/>
                      <TextBlock x:Name="AutoStartTxt" Text="Iniciar c/ Windows" Foreground="#8E8E93" FontSize="11"/>
                    </StackPanel>
                  </Button>
                  <Button x:Name="BtnTestToast" Style="{StaticResource MiniChipBtn}" Background="#12FFFFFF" BorderBrush="#20FFFFFF">
                    <TextBlock Text="Testar aviso na tela" Foreground="#D1D1D6" FontSize="11"/>
                  </Button>
                </StackPanel>
              </Grid>
              <Border Background="#111114" BorderBrush="#1CFFFFFF" BorderThickness="1" CornerRadius="11" Padding="8" Height="118">
                <ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel x:Name="AutoRulesListPanel"/></ScrollViewer>
              </Border>
            </StackPanel>
          </Border>
        </Border>
      </Grid>
    </Border>
  </Grid>
</Window>
'@

[xml]$toastXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        Topmost="True" ShowInTaskbar="False" ShowActivated="False"
        Focusable="False" IsHitTestVisible="False" ResizeMode="NoResize"
        Width="428" SizeToContent="Height"
        UseLayoutRounding="True" SnapsToDevicePixels="True"
        TextOptions.TextFormattingMode="Ideal" TextOptions.TextRenderingMode="ClearType"
        FontFamily="Segoe UI Variable Display, Segoe UI Variable Text, Segoe UI">
  <Grid x:Name="ToastShell" Margin="24" Opacity="0">
    <Grid.RenderTransform><TranslateTransform x:Name="ToastSlide" Y="-14"/></Grid.RenderTransform>
    <Border CornerRadius="18" Background="#EB121215">
      <Border.Effect><DropShadowEffect BlurRadius="22" ShadowDepth="6" Direction="270" Opacity="0.62" Color="#000000"/></Border.Effect>
    </Border>
    <Border CornerRadius="18" BorderBrush="#2CFFFFFF" BorderThickness="1" Padding="15,12,17,11">
      <Border.Background>
        <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
          <GradientStop Color="#F01B1B1F" Offset="0"/>
          <GradientStop Color="#F0111114" Offset="1"/>
        </LinearGradientBrush>
      </Border.Background>
      <Grid>
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>
        <Grid Grid.Row="0">
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="Auto"/>
            <ColumnDefinition Width="*"/>
          </Grid.ColumnDefinitions>
          <Image x:Name="ToastIcon" Grid.Column="0" Width="36" Height="36" Margin="0,0,13,0" VerticalAlignment="Center" RenderOptions.BitmapScalingMode="HighQuality"/>
          <StackPanel Grid.Column="1" VerticalAlignment="Center">
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="*"/>
              </Grid.ColumnDefinitions>
              <Ellipse x:Name="ToastDot" Grid.Column="0" Width="6" Height="6" Fill="#30D158" Margin="0,0,6,0" VerticalAlignment="Center"/>
              <TextBlock x:Name="ToastTag" Grid.Column="1" Text="Perfil alterado" Foreground="#8E8E93" FontSize="11" TextTrimming="CharacterEllipsis"/>
            </Grid>
            <TextBlock x:Name="ToastTitle" Text="Competitivo" Foreground="#F5F5F7" FontSize="15.5" FontWeight="SemiBold" Margin="0,1,0,0" TextTrimming="CharacterEllipsis"/>
            <TextBlock x:Name="ToastSub" Text="Configura&#231;&#227;o aplicada" Foreground="#B8B8BE" FontSize="11.5" Margin="0,1,0,0" TextTrimming="CharacterEllipsis"/>
          </StackPanel>
        </Grid>
        <Border Grid.Row="1" Background="#1CFFFFFF" CornerRadius="1" Height="2" Margin="0,10,0,0">
          <Border x:Name="ToastBar" Background="#30D158" CornerRadius="1" Height="2" Opacity="0.78" RenderTransformOrigin="0,0.5">
            <Border.RenderTransform><ScaleTransform x:Name="ToastBarScale" ScaleX="1" ScaleY="1"/></Border.RenderTransform>
          </Border>
        </Border>
      </Grid>
    </Border>
  </Grid>
</Window>
'@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

$toastReader = New-Object System.Xml.XmlNodeReader $toastXaml
$toastWindow = [Windows.Markup.XamlReader]::Load($toastReader)
$toastWindow.Add_SourceInitialized({
    $hwnd = (New-Object System.Windows.Interop.WindowInteropHelper $toastWindow).Handle
    [AudioControl]::MakeClickThroughOverlay($hwnd)
})

$toastShell    = $toastWindow.FindName("ToastShell")
$toastSlide    = $toastWindow.FindName("ToastSlide")
$toastIcon     = $toastWindow.FindName("ToastIcon")
$toastDot      = $toastWindow.FindName("ToastDot")
$toastTag      = $toastWindow.FindName("ToastTag")
$toastTitle    = $toastWindow.FindName("ToastTitle")
$toastSub      = $toastWindow.FindName("ToastSub")
$toastBar      = $toastWindow.FindName("ToastBar")
$toastBarScale = $toastWindow.FindName("ToastBarScale")

$headerIcon = $window.FindName("HeaderIcon")
$headerImg  = $null
if (Test-Path $iconPng) {
    try {
        $bi = New-Object System.Windows.Media.Imaging.BitmapImage
        $bi.BeginInit()
        $bi.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
        $bi.UriSource = [Uri]$iconPng
        $bi.EndInit()
        $bi.Freeze()
        $headerImg = $bi
    } catch {}
}
if (($null -eq $headerImg) -and (Test-Path $iconPath)) {
    try {
        $dec = [System.Windows.Media.Imaging.BitmapDecoder]::Create(
            [Uri]$iconPath,
            [System.Windows.Media.Imaging.BitmapCreateOptions]::PreservePixelFormat,
            [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
        )
        $headerImg = $dec.Frames | Sort-Object { $_.PixelWidth } -Descending | Select-Object -First 1
    } catch {}
}
if ($null -ne $headerImg) {
    $window.Icon       = $headerImg
    $headerIcon.Source = $headerImg
    $toastIcon.Source  = $headerImg
} else {
    $toastIcon.Visibility = [System.Windows.Visibility]::Collapsed
}

$eqConfigPath = "C:\Program Files\EqualizerAPO\config\config.txt"
$freqs        = @(31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000)
$sliders      = 0..9 | ForEach-Object { $window.FindName("Sl$_") }
$labels       = 0..9 | ForEach-Object { $window.FindName("Lb$_") }
$tabTxts      = 0..4 | ForEach-Object { $window.FindName("TabTxt$_") }
$ruleProfBtns = 0..4 | ForEach-Object { $window.FindName("BtnRuleProf$_") }

$windowShell         = $window.FindName("WindowShell")
$cardSlide           = $window.FindName("CardSlide")
$segGrid             = $window.FindName("SegGrid")
$colCustom           = $window.FindName("ColCustom")
$btnPreset4          = $window.FindName("BtnPreset4")
$pillTranslate       = $window.FindName("PillTranslate")
$profileDesc         = $window.FindName("ProfileDesc")
$sliderPreamp        = $window.FindName("SliderPreamp")
$valPreamp           = $window.FindName("ValPreamp")
$statusDot           = $window.FindName("StatusDot")
$statusText          = $window.FindName("StatusText")
$hsDot               = $window.FindName("HeadsetDot")
$hsText              = $window.FindName("HeadsetStatusText")
$batTitle            = $window.FindName("BatTitle")
$batPercent          = $window.FindName("BatPercent")
$batBar              = $window.FindName("BatBar")
$batSub              = $window.FindName("BatSub")
$micCardBorder       = $window.FindName("MicCardBorder")
$micDot              = $window.FindName("MicDot")
$btnMicMute          = $window.FindName("BtnMicMute")
$micMuteTxt          = $window.FindName("MicMuteTxt")
$micMeterFill        = $window.FindName("MicMeterFill")
$micMeterScale       = $window.FindName("MicMeterScale")
$btnMicClean         = $window.FindName("BtnMicClean")
$micCleanDot         = $window.FindName("MicCleanDot")
$micCleanTxt         = $window.FindName("MicCleanTxt")
$micLevelTxt         = $window.FindName("MicLevelTxt")
$customNoticeOverlay = $window.FindName("CustomNoticeOverlay")
$customNoticeScale   = $window.FindName("CustomNoticeScale")
$customNoticeTitle   = $window.FindName("CustomNoticeTitle")
$customNoticeBody    = $window.FindName("CustomNoticeBody")
$customConfirmTxt    = $window.FindName("CustomConfirmTxt")
$autoProfileOverlay  = $window.FindName("AutoProfileOverlay")
$autoModalScale      = $window.FindName("AutoModalScale")
$btnAutoToggle       = $window.FindName("BtnAutoToggle")
$autoDot             = $window.FindName("AutoDot")
$autoToggleTxt       = $window.FindName("AutoToggleTxt")
$autoStatusText      = $window.FindName("AutoStatusText")
$btnAutoRulesTxt     = $window.FindName("BtnAutoRulesTxt")
$runningAppsPanel    = $window.FindName("RunningAppsPanel")
$txtProcInput        = $window.FindName("TxtProcInput")
$autoRulesListPanel  = $window.FindName("AutoRulesListPanel")
$btnAutoStart        = $window.FindName("BtnAutoStart")
$autoStartDot        = $window.FindName("AutoStartDot")
$autoStartTxt        = $window.FindName("AutoStartTxt")
$sliderVol           = $window.FindName("SliderVol")
$valVol              = $window.FindName("ValVol")

$inv = [System.Globalization.CultureInfo]::InvariantCulture
$script:IsUpdatingUI          = $false
$script:IsUpdatingVol         = $false
$script:WaitingCustomConfirm  = $false
$script:PendingPreamp         = -5.5
$script:PendingBands          = @(-4.0, -4.0, -2.0, 0.0, 0.0, 0.0, 3.5, 5.5, 4.0, 1.5)
$script:IsClosing             = $false
$script:ForceExit             = $false
$script:TrayHintShown         = $false
$script:WasHeadsetConnected   = $false
$script:SelectedRuleProfIdx   = 0
$script:SelectedRuleLabel     = ""
$script:AutoIsOverriding      = $false
$script:AutoActiveRuleProc    = ""
$script:BaseProfileBeforeAuto = 0
$script:MicIsMuted            = $false
$script:MicDisplayLevel       = 0.0
$script:NotifyIcon            = $null
$script:TrayMenu              = $null

$presets = @(
    @{ Name = "Competitivo"; Desc = "Foco em passos (2-4 kHz) com graves contidos e preamp -5.5 dB."; Preamp = -5.5; Bands = @(-3.0, -2.5, -1.5, -1.0, -0.5, 1.0, 3.0, 4.0, 2.5, 0.5) },
    @{ Name = "Imersao";     Desc = "Subgrave controlado e medios limpos para campanha e terror."; Preamp = -5.5; Bands = @(3.5, 2.5, 1.0, -0.5, -1.0, 0.0, 1.0, 1.5, 2.5, 1.5) },
    @{ Name = "Musica";      Desc = "Curva equilibrada estilo Harman com agudos suaves."; Preamp = -4.0; Bands = @(2.0, 1.5, 0.5, -0.5, 0.0, 0.5, 1.0, 1.5, 2.0, 1.0) },
    @{ Name = "Referencia";  Desc = "Resposta neutra com margem de seguranca para conferencia."; Preamp = -3.0; Bands = @(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0) }
)

$script:State = [PSCustomObject]@{
    UsedMinutes     = 0.0
    HasCustomTab    = $false
    ProfileIndex    = 0
    ProfileName     = $presets[0].Name
    Preamp          = -5.5
    Bands           = @(-4.0, -4.0, -2.0, 0.0, 0.0, 0.0, 3.5, 5.5, 4.0, 1.5)
    CustomPreamp    = -5.5
    CustomBands     = @(-4.0, -4.0, -2.0, 0.0, 0.0, 0.0, 3.5, 5.5, 4.0, 1.5)
    AutoEnabled     = $true
    MicCleanEnabled = $false
    AutoRules       = @()
}

if (Test-Path $statePath) {
    try {
        $loaded = Get-Content $statePath -Raw | ConvertFrom-Json
        if ($null -ne $loaded.UsedMinutes) { $script:State.UsedMinutes = [double]$loaded.UsedMinutes }
        if ($null -ne $loaded.Preamp) { $script:State.Preamp = [double]$loaded.Preamp }
        if ($null -ne $loaded.Bands -and $loaded.Bands.Count -eq 10) { $script:State.Bands = @($loaded.Bands | ForEach-Object { [double]$_ }) }
        if ($null -ne $loaded.CustomPreamp) { $script:State.CustomPreamp = [double]$loaded.CustomPreamp } else { $script:State.CustomPreamp = $script:State.Preamp }
        if ($null -ne $loaded.CustomBands -and $loaded.CustomBands.Count -eq 10) { $script:State.CustomBands = @($loaded.CustomBands | ForEach-Object { [double]$_ }) } else { $script:State.CustomBands = @($script:State.Bands) }
        if ($null -ne $loaded.HasCustomTab) { $script:State.HasCustomTab = [bool]$loaded.HasCustomTab }
        if ($null -ne $loaded.AutoEnabled) { $script:State.AutoEnabled = [bool]$loaded.AutoEnabled }
        if ($null -ne $loaded.MicCleanEnabled) { $script:State.MicCleanEnabled = [bool]$loaded.MicCleanEnabled }
        if ($null -ne $loaded.AutoRules) {
            $script:State.AutoRules = @($loaded.AutoRules | ForEach-Object {
                [PSCustomObject]@{
                    Process      = [string]$_.Process
                    Label        = [string]$_.Label
                    ProfileIndex = [int]$_.ProfileIndex
                    ProfileName  = [string]$_.ProfileName
                }
            })
        }
        if ($null -ne $loaded.ProfileIndex) { $script:State.ProfileIndex = [int]$loaded.ProfileIndex }
        if ($script:State.ProfileIndex -eq -1) {
            $script:State.HasCustomTab = $true
            $script:State.ProfileIndex = 4
            $script:State.CustomPreamp = $script:State.Preamp
            $script:State.CustomBands  = @($script:State.Bands)
        }
        if ($script:State.ProfileIndex -ge 4) {
            $script:State.HasCustomTab = $true
            $script:State.ProfileIndex = 4
            $script:State.ProfileName  = "Personalizado"
        } elseif ($script:State.ProfileIndex -ge 0 -and $script:State.ProfileIndex -le 3) {
            $script:State.ProfileName  = $presets[$script:State.ProfileIndex].Name
        } else {
            $script:State.ProfileIndex = 0
            $script:State.ProfileName  = $presets[0].Name
        }
    } catch {}
}

$script:BaseProfileBeforeAuto = $script:State.ProfileIndex

function Save-HubState {
    try { $script:State | ConvertTo-Json -Depth 4 | Set-Content -Path $statePath -Encoding UTF8 } catch {}
}

function Get-ProfileDisplayName([int]$idx) {
    if ($idx -eq 4 -and $script:State.HasCustomTab) { return "Personalizado" }
    if ($idx -ge 0 -and $idx -le 3) { return $presets[$idx].Name }
    return $presets[0].Name
}

function Update-TrayTooltip {
    if ($null -eq $script:NotifyIcon) { return }
    $tip = "QRD A55 " + [char]183 + " " + $script:State.ProfileName
    if ($script:MicIsMuted) { $tip += " (Mic Mudo)" }
    if ($tip.Length -gt 63) { $tip = $tip.Substring(0, 63) }
    $script:NotifyIcon.Text = $tip
}

function Get-AutoStartEnabled {
    try {
        return ($null -ne (Get-ScheduledTask -TaskName $autoTaskName -ErrorAction SilentlyContinue))
    } catch { return $false }
}

function Refresh-AutoStartUI {
    $on = Get-AutoStartEnabled
    if ($on) {
        $autoStartDot.Fill         = "#30D158"
        $autoStartTxt.Foreground   = "#E5E5EA"
        $btnAutoStart.Background   = "#1630D158"
        $btnAutoStart.BorderBrush  = "#3830D158"
    } else {
        $autoStartDot.Fill         = "#6E6E73"
        $autoStartTxt.Foreground   = "#8E8E93"
        $btnAutoStart.Background   = "#12FFFFFF"
        $btnAutoStart.BorderBrush  = "#20FFFFFF"
    }
    return $on
}

function Toggle-AutoStart {
    $enabled = Get-AutoStartEnabled
    try {
        if ($enabled) {
            Unregister-ScheduledTask -TaskName $autoTaskName -Confirm:$false -ErrorAction Stop
            Show-ProfileToast ("Inicializa" + [char]231 + [char]227 + "o desativada") ("O Hub n" + [char]227 + "o abre mais com o Windows") "Sistema" "#8E8E93"
        } else {
            $exeTarget = Join-Path $appDir "QRD_A55_Audio_Hub.exe"
            if (-not (Test-Path $exeTarget)) {
                Show-ProfileToast ("Compile o execut" + [char]225 + "vel") ("QRD_A55_Audio_Hub.exe n" + [char]227 + "o encontrado") "Sistema" "#FF9F0A"
                return
            }
            $curUser   = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
            $action    = New-ScheduledTaskAction -Execute $exeTarget -Argument "--tray" -WorkingDirectory $appDir
            $trigger   = New-ScheduledTaskTrigger -AtLogOn -User $curUser
            $principal = New-ScheduledTaskPrincipal -UserId $curUser -LogonType Interactive -RunLevel Highest
            $settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit ([TimeSpan]::Zero)
            Register-ScheduledTask -TaskName $autoTaskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
            Show-ProfileToast "Iniciar com o Windows ativo" ("Abre silencioso perto do rel" + [char]243 + "gio (sem UAC)") "Sistema" "#30D158"
        }
    } catch {
        Show-ProfileToast ("Permiss" + [char]227 + "o necess" + [char]225 + "ria") "Abra o Hub como Administrador para alterar" "Sistema" "#FF453A"
    }
    Refresh-AutoStartUI | Out-Null
}

function New-SmoothAnim([double]$from, [double]$to, [double]$ms, [bool]$useQuartic = $false) {
    $dur  = New-Object System.Windows.Duration ([TimeSpan]::FromMilliseconds($ms))
    $anim = New-Object System.Windows.Media.Animation.DoubleAnimation($from, $to, $dur)
    $ease = if ($useQuartic) { New-Object System.Windows.Media.Animation.QuarticEase } else { New-Object System.Windows.Media.Animation.CubicEase }
    $ease.EasingMode = [System.Windows.Media.Animation.EasingMode]::EaseOut
    $anim.EasingFunction = $ease
    return $anim
}

$script:ToastHoldTimer          = New-Object System.Windows.Threading.DispatcherTimer
$script:ToastHoldTimer.Interval = [TimeSpan]::FromMilliseconds(3500)
$script:ToastHideTimer          = New-Object System.Windows.Threading.DispatcherTimer
$script:ToastHideTimer.Interval = [TimeSpan]::FromMilliseconds(520)

$script:ToastHoldTimer.Add_Tick({
    $script:ToastHoldTimer.Stop()
    $fadeOut  = New-SmoothAnim ([double]$toastShell.Opacity) 0.0 480
    $slideOut = New-SmoothAnim ([double]$toastSlide.Y) -10.0 480
    $toastShell.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fadeOut)
    $toastSlide.BeginAnimation([System.Windows.Media.TranslateTransform]::YProperty, $slideOut)
    $script:ToastHideTimer.Start()
})

$script:ToastHideTimer.Add_Tick({
    $script:ToastHideTimer.Stop()
    if ($toastWindow.IsVisible) { $toastWindow.Hide() }
})

function Show-ProfileToast([string]$title, [string]$subtitle, [string]$tagText, [string]$accentHex = "#30D158") {
    $script:ToastHoldTimer.Stop()
    $script:ToastHideTimer.Stop()

    $toastTitle.Text     = $title
    $toastSub.Text       = $subtitle
    $toastTag.Text       = $tagText
    $toastDot.Fill       = $accentHex
    $toastBar.Background = $accentHex

    $wa = [System.Windows.SystemParameters]::WorkArea
    $toastWindow.Left = [math]::Round($wa.Left + (($wa.Width - $toastWindow.Width) / 2.0))
    $toastWindow.Top  = [math]::Round($wa.Top + 18)

    if (-not $toastWindow.IsVisible) {
        $toastShell.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $null)
        $toastSlide.BeginAnimation([System.Windows.Media.TranslateTransform]::YProperty, $null)
        $toastShell.Opacity = 0.0
        $toastSlide.Y       = -14.0
        $toastWindow.Show()
    }

    $fadeIn  = New-SmoothAnim ([double]$toastShell.Opacity) 1.0 260
    $slideIn = New-SmoothAnim ([double]$toastSlide.Y) 0.0 300 $true
    $barDur  = New-Object System.Windows.Duration ([TimeSpan]::FromMilliseconds(3500))
    $barAnim = New-Object System.Windows.Media.Animation.DoubleAnimation(1.0, 0.0, $barDur)

    $toastShell.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fadeIn)
    $toastSlide.BeginAnimation([System.Windows.Media.TranslateTransform]::YProperty, $slideIn)
    $toastBarScale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleXProperty, $barAnim)

    $script:ToastHoldTimer.Start()
}

function Update-EngineStatus {
    if (Test-Path (Split-Path $eqConfigPath)) {
        $statusDot.Fill  = "#30D158"
        $statusText.Text = "Motor de " + [char]225 + "udio ativo"
    } else {
        $statusDot.Fill  = "#FF9F0A"
        $statusText.Text = "Equalizer APO ausente"
    }
}

function Get-HeadsetInfo {
    $batKey    = '{104EA319-6EE2-4701-BD47-8DDBF425BBE5} 2'
    $connected = $false
    $connMode  = "Offline"
    $realBat   = -1
    try {
        $devs = Get-PnpDevice -PresentOnly -ErrorAction Stop | Where-Object { $_.FriendlyName -match 'QRDGAME|QRD A55' }
        if ($devs) {
            $connected = $true
            $isBt      = ($devs | Where-Object { $_.InstanceId -match 'BTHENUM|BTHLE' })
            $connMode  = if ($isBt) { "Bluetooth" } else { "2.4 GHz" }
            foreach ($d in $devs) {
                $prop = Get-PnpDeviceProperty -InstanceId $d.InstanceId -KeyName $batKey -ErrorAction SilentlyContinue
                if ($null -ne $prop -and $null -ne $prop.Data -and $prop.Data -is [ValueType]) {
                    $v = [int]$prop.Data
                    if ($v -ge 0 -and $v -le 100) { $realBat = $v; break }
                }
            }
        }
    } catch {}
    return [PSCustomObject]@{ Connected = $connected; Mode = $connMode; RealBat = $realBat }
}

function Refresh-BatteryAndStatus {
    $info = Get-HeadsetInfo
    if ($info.Connected) {
        $hsDot.Fill  = "#30D158"
        $hsText.Text = "Conectado " + [char]183 + " " + $info.Mode
        if (-not $script:WasHeadsetConnected -and $script:State.MicCleanEnabled) {
            Write-EqConfig ([double]$script:State.Preamp) $script:State.Bands $script:State.ProfileName
        }
    } else {
        $hsDot.Fill  = "#FF9F0A"
        $hsText.Text = "Headset offline"
    }
    $script:WasHeadsetConnected = $info.Connected
    if ($info.RealBat -ge 0) {
        $pct             = $info.RealBat
        $batTitle.Text   = "Bateria"
        $batPercent.Text = "$pct%"
        $batBar.Value    = $pct
        $batSub.Text     = "Bluetooth " + [char]183 + " leitura real"
    } else {
        $maxMins         = 35.0 * 60.0
        $remMins         = [math]::Max(0.0, ($maxMins - $script:State.UsedMinutes))
        $pct             = [int][math]::Min(100, [math]::Round(($remMins / $maxMins) * 100))
        $remHours        = [math]::Round($remMins / 60.0, 1).ToString("0.0", $inv)
        $batTitle.Text   = "Bateria estimada"
        $batPercent.Text = "$pct%"
        $batBar.Value    = $pct
        $batSub.Text     = "~${remHours} h restantes"
    }
    if ($pct -ge 50) { $batBar.Foreground = "#30D158" } elseif ($pct -ge 21) { $batBar.Foreground = "#FF9F0A" } else { $batBar.Foreground = "#FF453A" }
}

function Update-EqLabels([double]$pre, $vals) {
    $valPreamp.Text = $pre.ToString("0.0", $inv) + " dB"
    for ($i = 0; $i -lt 10; $i++) {
        $v = [math]::Round([double]$vals[$i], 1)
        $prefix = if ($v -gt 0) { "+" } else { "" }
        $labels[$i].Text = $prefix + $v.ToString("0.0", $inv)
    }
}

function Write-EqConfig([double]$pre, $vals, [string]$profileName) {
    $pairs = @()
    for ($i = 0; $i -lt 10; $i++) {
        $v = [math]::Round([double]$vals[$i], 1)
        $pairs += "$($freqs[$i]) $($v.ToString('0.0', $inv))"
    }
    $eqLine = "GraphicEQ: " + ($pairs -join "; ")

    if ($script:State.MicCleanEnabled) {
        $renderGuid  = [AudioControl]::GetDefaultDeviceGuid(0)
        $captureGuid = [AudioControl]::GetDefaultDeviceGuid(1)
        if ($renderGuid -and $captureGuid) {
            $content = "# QRD A55 Audio Hub - Perfil: $profileName`r`n" +
                       "Device: $renderGuid`r`n" +
                       "Preamp: $($pre.ToString('0.0', $inv)) dB`r`n" +
                       "$eqLine`r`n`r`n" +
                       "# QRD A55 Audio Hub - Microfone: Voz limpa`r`n" +
                       "Device: $captureGuid`r`n" +
                       "Preamp: -1.5 dB`r`n" +
                       "Filter: ON HP Fc 85 Hz`r`n" +
                       "Filter: ON PK Fc 280 Hz Gain -2.5 dB Q 1.4`r`n" +
                       "Filter: ON PK Fc 3200 Hz Gain 2.5 dB Q 1.0`r`n" +
                       "Filter: ON PK Fc 8500 Hz Gain 1.5 dB Q 0.7`r`n"
        } else {
            $content = "# QRD A55 Audio Hub - Perfil: $profileName`r`nPreamp: $($pre.ToString('0.0', $inv)) dB`r`n$eqLine`r`n"
        }
    } else {
        $content = "# QRD A55 Audio Hub - Perfil: $profileName`r`nPreamp: $($pre.ToString('0.0', $inv)) dB`r`n$eqLine`r`n"
    }

    $script:State.Preamp = $pre
    $script:State.Bands  = @($vals | ForEach-Object { [double]$_ })
    Save-HubState
    Update-TrayTooltip

    if (Test-Path (Split-Path $eqConfigPath)) {
        try {
            $utf8NoBom = New-Object System.Text.UTF8Encoding $false
            if (-not (Test-Path $eqConfigPath) -or ([System.IO.File]::ReadAllText($eqConfigPath) -ne $content)) {
                [System.IO.File]::WriteAllText($eqConfigPath, $content, $utf8NoBom)
            }
        } catch {
            $statusDot.Fill  = "#FF453A"
            $statusText.Text = "Requer Administrador"
        }
    }
}

function Refresh-MicUI([bool]$isMuted) {
    $script:MicIsMuted = $isMuted
    if ($isMuted) {
        $micDot.Fill                = "#FF453A"
        $micMuteTxt.Text            = "Silenciado"
        $micMuteTxt.Foreground      = "#FF6961"
        $btnMicMute.Background      = "#1EFF453A"
        $btnMicMute.BorderBrush     = "#44FF453A"
        $micCardBorder.BorderBrush  = "#34FF453A"
        $micMeterFill.Background    = "#FF453A"
        $script:MicDisplayLevel     = 0.0
        $micMeterScale.ScaleX       = 0.0
        $micLevelTxt.Text           = "Mudo"
        $micLevelTxt.Foreground     = "#FF6961"
    } else {
        $micDot.Fill                = "#30D158"
        $micMuteTxt.Text            = "Ativo"
        $micMuteTxt.Foreground      = "#E5E5EA"
        $btnMicMute.Background      = "#1630D158"
        $btnMicMute.BorderBrush     = "#3830D158"
        $micCardBorder.BorderBrush  = "#16FFFFFF"
        $micMeterFill.Background    = "#30D158"
        $micLevelTxt.Foreground     = "#6E6E73"
        $pct                        = [int][math]::Round($script:MicDisplayLevel * 100)
        $micLevelTxt.Text           = "$pct%"
    }
    Update-TrayTooltip
}

function Refresh-MicCleanUI {
    if ($script:State.MicCleanEnabled) {
        $micCleanDot.Fill        = "#30D158"
        $micCleanTxt.Foreground  = "#E5E5EA"
        $btnMicClean.Background  = "#1630D158"
        $btnMicClean.BorderBrush = "#3830D158"
    } else {
        $micCleanDot.Fill        = "#6E6E73"
        $micCleanTxt.Foreground  = "#8E8E93"
        $btnMicClean.Background  = "#12FFFFFF"
        $btnMicClean.BorderBrush = "#20FFFFFF"
    }
}

function Toggle-MicClean([bool]$showToast = $false) {
    $script:State.MicCleanEnabled = -not $script:State.MicCleanEnabled
    Refresh-MicCleanUI
    Write-EqConfig ([double]$script:State.Preamp) $script:State.Bands $script:State.ProfileName
    if ($showToast) {
        if ($script:State.MicCleanEnabled) {
            Show-ProfileToast "Voz limpa ativa" ("Graves abafados reduzidos " + [char]183 + " clareza refor" + [char]231 + "ada") "Microfone" "#30D158"
        } else {
            Show-ProfileToast "Voz limpa desativada" "Microfone voltou ao som natural" "Microfone" "#8E8E93"
        }
    }
}

function Set-CustomTabVisibility([bool]$show) {
    if ($show) {
        $colCustom.Width            = New-Object System.Windows.GridLength(1, [System.Windows.GridUnitType]::Star)
        $btnPreset4.Visibility      = [System.Windows.Visibility]::Visible
        $ruleProfBtns[4].Visibility = [System.Windows.Visibility]::Visible
    } else {
        $colCustom.Width            = New-Object System.Windows.GridLength(0, [System.Windows.GridUnitType]::Pixel)
        $btnPreset4.Visibility      = [System.Windows.Visibility]::Collapsed
        $ruleProfBtns[4].Visibility = [System.Windows.Visibility]::Collapsed
    }
    $segGrid.UpdateLayout()
}

function Update-SegmentedPill([int]$index, [bool]$instant = $false) {
    $tabCount = if ($script:State.HasCustomTab) { 5 } else { 4 }
    for ($i = 0; $i -lt 5; $i++) {
        if ($i -eq $index) {
            $tabTxts[$i].Foreground = "#F5F5F7"
            $tabTxts[$i].FontWeight = "SemiBold"
        } else {
            $tabTxts[$i].Foreground = "#8E8E93"
            $tabTxts[$i].FontWeight = "Normal"
        }
    }
    $segGrid.UpdateLayout()
    if ($segGrid.ActualWidth -gt 0 -and $index -ge 0 -and $index -lt $tabCount) {
        $targetX = [double]$index * ([double]$segGrid.ActualWidth / [double]$tabCount)
        if ($instant) {
            $pillTranslate.BeginAnimation([System.Windows.Media.TranslateTransform]::XProperty, $null)
            $pillTranslate.X = $targetX
        } else {
            $slide = New-SmoothAnim ([double]$pillTranslate.X) $targetX 280 $true
            $pillTranslate.BeginAnimation([System.Windows.Media.TranslateTransform]::XProperty, $slide)
        }
    }
}

function Set-ProfileDescription([string]$text) {
    $profileDesc.Text = $text
    $fade = New-SmoothAnim 0.25 1.0 260
    $profileDesc.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fade)
}

$script:EqAnimTimer          = New-Object System.Windows.Threading.DispatcherTimer
$script:EqAnimTimer.Interval = [TimeSpan]::FromMilliseconds(16)
$script:EqAnimStart          = [DateTime]::UtcNow
$script:EqAnimDurationMs     = 320.0
$script:AnimStartPre         = 0.0
$script:AnimTargetPre        = 0.0
$script:AnimStartBands       = @(0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0)
$script:AnimTargetBands      = @(0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0)

$script:EqAnimTimer.Add_Tick({
    $elapsed = ([DateTime]::UtcNow - $script:EqAnimStart).TotalMilliseconds
    $t       = [math]::Min(1.0, $elapsed / $script:EqAnimDurationMs)
    $e       = 1.0 - [math]::Pow(1.0 - $t, 3)
    $script:IsUpdatingUI = $true
    $curPre              = [math]::Round($script:AnimStartPre + ($script:AnimTargetPre - $script:AnimStartPre) * $e, 2)
    $sliderPreamp.Value  = $curPre
    $curBands            = @()
    for ($i = 0; $i -lt 10; $i++) {
        $v = $script:AnimStartBands[$i] + ($script:AnimTargetBands[$i] - $script:AnimStartBands[$i]) * $e
        $sliders[$i].Value = $v
        $curBands += $v
    }
    Update-EqLabels $curPre $curBands
    $script:IsUpdatingUI = $false
    if ($t -ge 1.0) {
        $script:EqAnimTimer.Stop()
        $script:IsUpdatingUI = $true
        $sliderPreamp.Value  = $script:AnimTargetPre
        for ($i = 0; $i -lt 10; $i++) { $sliders[$i].Value = $script:AnimTargetBands[$i] }
        Update-EqLabels $script:AnimTargetPre $script:AnimTargetBands
        $script:IsUpdatingUI = $false
    }
})

function Select-Preset([int]$idx, [bool]$isAuto = $false) {
    $p = $presets[$idx]
    $script:State.ProfileIndex = $idx
    $script:State.ProfileName  = $p.Name
    if (-not $isAuto -and -not $script:AutoIsOverriding) { $script:BaseProfileBeforeAuto = $idx }
    Update-SegmentedPill $idx
    Set-ProfileDescription $p.Desc
    Write-EqConfig $p.Preamp $p.Bands $p.Name
    $script:AnimStartPre    = [double]$sliderPreamp.Value
    $script:AnimTargetPre   = [double]$p.Preamp
    $script:AnimStartBands  = @($sliders | ForEach-Object { [double]$_.Value })
    $script:AnimTargetBands = @($p.Bands | ForEach-Object { [double]$_ })
    $script:EqAnimStart     = [DateTime]::UtcNow
    $script:EqAnimTimer.Start()
}

function Select-CustomPreset([bool]$isAuto = $false) {
    if (-not $script:State.HasCustomTab) { return }
    $script:State.ProfileIndex = 4
    $script:State.ProfileName  = "Personalizado"
    if (-not $isAuto -and -not $script:AutoIsOverriding) { $script:BaseProfileBeforeAuto = 4 }
    Update-SegmentedPill 4
    Set-ProfileDescription ("Perfil personalizado " + [char]183 + " salvo automaticamente.")
    Write-EqConfig $script:State.CustomPreamp $script:State.CustomBands "Personalizado"
    $script:AnimStartPre    = [double]$sliderPreamp.Value
    $script:AnimTargetPre   = [double]$script:State.CustomPreamp
    $script:AnimStartBands  = @($sliders | ForEach-Object { [double]$_.Value })
    $script:AnimTargetBands = @($script:State.CustomBands | ForEach-Object { [double]$_ })
    $script:EqAnimStart     = [DateTime]::UtcNow
    $script:EqAnimTimer.Start()
}

function Refresh-AutoProfileBar {
    $cnt = @($script:State.AutoRules).Count
    $btnAutoRulesTxt.Text = "+ Vincular jogo ($cnt)"
    if ($script:State.AutoEnabled) {
        $autoDot.Fill              = "#30D158"
        $autoToggleTxt.Text        = "Auto-Perfil: Ativo"
        $btnAutoToggle.Background  = "#1630D158"
        $btnAutoToggle.BorderBrush = "#3830D158"
        if (-not $script:AutoIsOverriding) {
            $autoStatusText.Foreground = "#8E8E93"
            $autoStatusText.Text = if ($cnt -eq 0) { "Nenhuma regra ativa ainda" } else { "Aguardando jogo vinculado..." }
        }
    } else {
        $autoDot.Fill              = "#8E8E93"
        $autoToggleTxt.Text        = "Auto-Perfil: Pausado"
        $btnAutoToggle.Background  = "#12FFFFFF"
        $btnAutoToggle.BorderBrush = "#20FFFFFF"
        $autoStatusText.Foreground = "#6E6E73"
        $autoStatusText.Text       = "Troca autom" + [char]225 + "tica pausada"
    }
}

function Set-RuleProfileChoice([int]$idx) {
    $script:SelectedRuleProfIdx = $idx
    for ($i = 0; $i -lt 5; $i++) {
        $tb = $ruleProfBtns[$i].Content
        if ($i -eq $idx) {
            $ruleProfBtns[$i].Background  = "#2C2C30"
            $ruleProfBtns[$i].BorderBrush = "#48FFFFFF"
            $tb.Foreground                = "#F5F5F7"
            $tb.FontWeight                = "SemiBold"
        } else {
            $ruleProfBtns[$i].Background  = "#12FFFFFF"
            $ruleProfBtns[$i].BorderBrush = "#20FFFFFF"
            $tb.Foreground                = "#8E8E93"
            $tb.FontWeight                = "Normal"
        }
    }
}

function Populate-RunningApps {
    $runningAppsPanel.Children.Clear()
    $ignore = @("QRD_A55_Audio_Hub","powershell","pwsh","ApplicationFrameHost","TextInputHost","SystemSettings","SearchHost","ShellExperienceHost","StartMenuExperienceHost","NVIDIA Overlay")
    $procs  = @(Get-Process -ErrorAction SilentlyContinue | Where-Object {
        $_.MainWindowHandle -ne 0 -and -not [string]::IsNullOrWhiteSpace($_.MainWindowTitle) -and ($ignore -notcontains $_.ProcessName)
    } | Sort-Object ProcessName -Unique)

    if ($procs.Count -eq 0) {
        $empty            = New-Object System.Windows.Controls.TextBlock
        $empty.Text       = "Nenhuma janela de jogo ou app detectada agora. Digite o nome abaixo."
        $empty.Foreground = "#6E6E73"
        $empty.FontSize   = 11.5
        $empty.Margin     = "6,6,0,0"
        $runningAppsPanel.Children.Add($empty) | Out-Null
        return
    }

    foreach ($pr in $procs) {
        $shortTitle = if ($pr.MainWindowTitle.Length -gt 26) { $pr.MainWindowTitle.Substring(0, 26) + "..." } else { $pr.MainWindowTitle }
        $btn             = New-Object System.Windows.Controls.Button
        $btn.Style       = $window.FindResource("MiniChipBtn")
        $btn.Background  = "#18FFFFFF"
        $btn.BorderBrush = "#26FFFFFF"
        $btn.Margin      = "3"
        $btn.Tag         = @($pr.ProcessName, $shortTitle)
        $tb              = New-Object System.Windows.Controls.TextBlock
        $tb.Text         = "$shortTitle ($($pr.ProcessName))"
        $tb.Foreground   = "#E5E5EA"
        $tb.FontSize     = 11
        $btn.Content     = $tb
        $btn.Add_Click({
            param($s, $e)
            $txtProcInput.Text        = $s.Tag[0]
            $script:SelectedRuleLabel = $s.Tag[1]
        })
        $runningAppsPanel.Children.Add($btn) | Out-Null
    }
}

function Populate-AutoRulesList {
    $autoRulesListPanel.Children.Clear()
    $rules = @($script:State.AutoRules)
    if ($rules.Count -eq 0) {
        $empty            = New-Object System.Windows.Controls.TextBlock
        $empty.Text       = "Nenhuma regra configurada ainda. Selecione um jogo acima e clique em Vincular."
        $empty.Foreground = "#6E6E73"
        $empty.FontSize   = 11.5
        $empty.Margin     = "6,8,0,0"
        $autoRulesListPanel.Children.Add($empty) | Out-Null
        return
    }

    for ($ri = 0; $ri -lt $rules.Count; $ri++) {
        $r                      = $rules[$ri]
        $rowBorder              = New-Object System.Windows.Controls.Border
        $rowBorder.Background   = "#16FFFFFF"
        $rowBorder.CornerRadius = "8"
        $rowBorder.Padding      = "10,6"
        $rowBorder.Margin       = "0,0,0,5"

        $g                      = New-Object System.Windows.Controls.Grid
        $sp                     = New-Object System.Windows.Controls.StackPanel
        $sp.Orientation         = "Horizontal"
        $sp.VerticalAlignment   = "Center"

        $tName                  = New-Object System.Windows.Controls.TextBlock
        $tName.Text             = $r.Label
        $tName.Foreground       = "#F5F5F7"
        $tName.FontSize         = 12
        $tName.FontWeight       = "Medium"

        $tProc                  = New-Object System.Windows.Controls.TextBlock
        $tProc.Text             = "  (" + $r.Process + ")   " + [char]8594 + "   "
        $tProc.Foreground       = "#8E8E93"
        $tProc.FontSize         = 11.5

        $tProf                  = New-Object System.Windows.Controls.TextBlock
        $tProf.Text             = $r.ProfileName
        $tProf.Foreground       = "#30D158"
        $tProf.FontSize         = 12
        $tProf.FontWeight       = "SemiBold"

        $sp.Children.Add($tName) | Out-Null
        $sp.Children.Add($tProc) | Out-Null
        $sp.Children.Add($tProf) | Out-Null

        $delBtn                     = New-Object System.Windows.Controls.Button
        $delBtn.Style               = $window.FindResource("MiniChipBtn")
        $delBtn.Background          = "#18FF453A"
        $delBtn.BorderBrush         = "#34FF453A"
        $delBtn.HorizontalAlignment = "Right"
        $delBtn.Tag                 = $r.Process
        $delTxt                     = New-Object System.Windows.Controls.TextBlock
        $delTxt.Text                = "Remover"
        $delTxt.Foreground          = "#FF6961"
        $delTxt.FontSize            = 10.5
        $delBtn.Content             = $delTxt
        $delBtn.Add_Click({
            param($s, $e)
            $targetP = [string]$s.Tag
            $script:State.AutoRules = @($script:State.AutoRules | Where-Object { $_.Process -ne $targetP })
            Save-HubState
            Populate-AutoRulesList
            Refresh-AutoProfileBar
        })

        $g.Children.Add($sp)     | Out-Null
        $g.Children.Add($delBtn) | Out-Null
        $rowBorder.Child         = $g
        $autoRulesListPanel.Children.Add($rowBorder) | Out-Null
    }
}

function Open-AutoModal {
    $txtProcInput.Text        = ""
    $script:SelectedRuleLabel = ""
    $defIdx = if ($script:State.ProfileIndex -ge 0 -and $script:State.ProfileIndex -le 4) { $script:State.ProfileIndex } else { 0 }
    Set-RuleProfileChoice $defIdx
    Populate-RunningApps
    Populate-AutoRulesList
    Refresh-AutoStartUI | Out-Null
    $autoProfileOverlay.Visibility = [System.Windows.Visibility]::Visible
    $fo  = New-SmoothAnim 0.0 1.0 180
    $scX = New-SmoothAnim 0.95 1.0 210 $true
    $scY = New-SmoothAnim 0.95 1.0 210 $true
    $autoProfileOverlay.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fo)
    $autoModalScale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleXProperty, $scX)
    $autoModalScale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleYProperty, $scY)
}

function Close-AutoModal {
    $fo = New-SmoothAnim ([double]$autoProfileOverlay.Opacity) 0.0 140
    $fo.Add_Completed({ $autoProfileOverlay.Visibility = [System.Windows.Visibility]::Collapsed })
    $autoProfileOverlay.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fo)
}

function Toggle-AutoProfile {
    $script:State.AutoEnabled = -not $script:State.AutoEnabled
    Save-HubState
    if (-not $script:State.AutoEnabled -and $script:AutoIsOverriding) {
        $script:AutoIsOverriding   = $false
        $script:AutoActiveRuleProc = ""
        if ($script:BaseProfileBeforeAuto -eq 4 -and $script:State.HasCustomTab) {
            Select-CustomPreset $true
        } elseif ($script:BaseProfileBeforeAuto -ge 0 -and $script:BaseProfileBeforeAuto -le 3) {
            Select-Preset $script:BaseProfileBeforeAuto $true
        }
        $prevName = Get-ProfileDisplayName $script:BaseProfileBeforeAuto
        Show-ProfileToast $prevName ("Auto-Perfil pausado " + [char]183 + " voltou ao anterior") ("Auto-Perfil " + [char]183 + " Restaurado") "#8E8E93"
    }
    Refresh-AutoProfileBar
}

function Show-FromTray {
    if (-not $window.IsVisible) {
        $window.ShowInTaskbar = $true
        $window.WindowState   = "Normal"
        $windowShell.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $null)
        $cardSlide.BeginAnimation([System.Windows.Media.TranslateTransform]::YProperty, $null)
        $windowShell.Opacity = 0.0
        $cardSlide.Y         = 12.0

    
$window.Show()
        $window.Activate() | Out-Null
        Update-SegmentedPill $script:State.ProfileIndex $true
        $fadeIn  = New-SmoothAnim 0.0 1.0 240
        $slideIn = New-SmoothAnim 12.0 0.0 280 $true
        $windowShell.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fadeIn)
        $cardSlide.BeginAnimation([System.Windows.Media.TranslateTransform]::YProperty, $slideIn)
    } else {
        if ($window.WindowState -eq "Minimized") { $window.WindowState = "Normal" }
        $window.Activate() | Out-Null
    }
    $script:IsClosing = $false
    [AudioControl]::StartMicMonitor()
}

function Hide-ToTray {
    [AudioControl]::StopMicMonitor()
    if ($script:IsClosing -or $script:ForceExit) { return }
    $script:IsClosing = $true
    Save-HubState
    if (-not $window.IsVisible) { $script:IsClosing = $false; return }
    $fo = New-SmoothAnim ([double]$windowShell.Opacity) 0.0 150
    $so = New-SmoothAnim ([double]$cardSlide.Y) 8.0 150
    $fo.Add_Completed({
        $window.Hide()
        $script:IsClosing = $false
        if (-not $script:TrayHintShown) {
            $script:TrayHintShown = $true
            $subMsg = "Ativo perto do rel" + [char]243 + "gio para o Auto-Perfil"
            Show-ProfileToast "QRD A55 Audio Hub" $subMsg "Segundo plano" "#30D158"
        }
    })
    $windowShell.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fo)
    $cardSlide.BeginAnimation([System.Windows.Media.TranslateTransform]::YProperty, $so)
}

$script:SessionEndingHandler = [Microsoft.Win32.SessionEndingEventHandler]{
    param($s, $e)
    $script:ForceExit = $true
    Save-HubState
    if ($null -ne $script:NotifyIcon) {
        $script:NotifyIcon.Visible = $false
        $script:NotifyIcon.Dispose()
    }
}
try { [Microsoft.Win32.SystemEvents]::add_SessionEnding($script:SessionEndingHandler) } catch {}

function Save-HubStateExtra {
    param([string]$StatePath)
    try {
        if (-not (Test-Path $StatePath)) { return }
        $obj = Get-Content $StatePath -Raw -Encoding UTF8 | ConvertFrom-Json
        if (-not $obj.PSObject.Properties['CustomProfiles']) {
            $obj | Add-Member -NotePropertyName 'CustomProfiles' -NotePropertyValue @{} -Force
        }
        if (-not $obj.PSObject.Properties['OsdConfig']) {
            $obj | Add-Member -NotePropertyName 'OsdConfig' -NotePropertyValue (@{ Corner = 'TopCenter'; DurationMs = 1800 }) -Force
        }
        ($obj | ConvertTo-Json -Depth 6) | Set-Content -Path $StatePath -Encoding UTF8
    } catch {}
}
function Save-OsdAndProfile {
    param(
        [string]$Corner,
        [int]$DurationMs,
        [string]$ProfileLabel
    )
    $stateFile = "C:\QRD_A55_Hub\hub_state.json"
    if (-not (Test-Path $stateFile)) { return }
    try {
        $obj = Get-Content $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json
        $obj | Add-Member -NotePropertyName 'OsdConfig' -NotePropertyValue (@{ Corner = $Corner; DurationMs = $DurationMs }) -Force
        if (-not $obj.PSObject.Properties['CustomProfiles'] -or $null -eq $obj.CustomProfiles) {
            $obj | Add-Member -NotePropertyName 'CustomProfiles' -NotePropertyValue @{} -Force
        }
        if (-not [string]::IsNullOrWhiteSpace($ProfileLabel)) {
            $snap = @{
                ProfileIndex = [int]$script:State.ProfileIndex
                ProfileName  = [string]$script:State.ProfileName
                Preamp       = [double]$script:State.Preamp
                Bands        = @($script:State.Bands)
            }
            $obj.CustomProfiles | Add-Member -NotePropertyName $ProfileLabel -NotePropertyValue $snap -Force
            $script:CustomProfiles[$ProfileLabel] = $snap
        }
        ($obj | ConvertTo-Json -Depth 8) | Set-Content -Path $stateFile -Encoding UTF8
    } catch {}
}
$script:LastCustomClickTicks = 0
function Reset-PersonalizadoSegundoClique {
    $now = [DateTime]::UtcNow.Ticks
    $elapsedMs = ($now - $script:LastCustomClickTicks) / 10000.0
    $script:LastCustomClickTicks = $now

    if ($elapsedMs -gt 1200) { return }
    $script:LastCustomClickTicks = 0

    $zeroBands = [double[]]@(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)

    if ($script:State) {
        $script:State.CustomPreamp = 0.0
        $script:State.CustomBands = @($zeroBands)
        $script:State.ProfileIndex = 4
        $script:State.Preamp = 0.0
        $script:State.Bands = @($zeroBands)
    }

    $stateFile = "C:\QRD_A55_Hub\hub_state.json"
    if (Test-Path $stateFile) {
        try {
            $obj = Get-Content $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json
            $obj.CustomPreamp = 0
            $obj.CustomBands = @($zeroBands)
            $obj.ProfileIndex = 4
            $obj.Preamp = 0
            $obj.Bands = @($zeroBands)
            ($obj | ConvertTo-Json -Depth 8) | Set-Content -Path $stateFile -Encoding UTF8
        } catch {}
    }

    try {
        if (Get-Command Write-EqConfig -ErrorAction SilentlyContinue) {
            Write-EqConfig 0.0 $zeroBands
        } elseif (Get-Command Apply-EqState -ErrorAction SilentlyContinue) {
            Apply-EqState
        }
    } catch {}

    try {
        $queue = New-Object System.Collections.Generic.Queue[object]
        if ($null -ne $window) { $queue.Enqueue($window) }
        while ($queue.Count -gt 0) {
            $curr = $queue.Dequeue()
            if ($curr -is [System.Windows.Controls.Slider]) {
                if ([string]$curr.Name -notmatch 'Volume') { $curr.Value = 0.0 }
            }
            $cnt = [System.Windows.Media.VisualTreeHelper]::GetChildrenCount($curr)
            for ($i = 0; $i -lt $cnt; $i++) {
                $child = [System.Windows.Media.VisualTreeHelper]::GetChild($curr, $i)
                if ($null -ne $child) { $queue.Enqueue($child) }
            }
        }
    } catch {}

    try {
        if (Get-Command Show-ProfileToast -ErrorAction SilentlyContinue) {
            Show-ProfileToast "Personalizado zerado" "2o clique em Personalizado" "Reset" "#30D158"
        }
    } catch {}
}

function Exit-Hub {
    [AudioControl]::StopBackgroundMicThread()
    [AudioControl]::StopMicMonitor()
    if ($script:ForceExit) { return }
    $script:ForceExit = $true
    Save-HubState
    $batTimer.Stop()
    $autoWatchTimer.Stop()
    $micMeterTimer.Stop()
    $showEvtTimer.Stop()
    $script:EqAnimTimer.Stop()
    $script:ToastHoldTimer.Stop()
    $script:ToastHideTimer.Stop()
    try { [Microsoft.Win32.SystemEvents]::remove_SessionEnding($script:SessionEndingHandler) } catch {}
    if ($null -ne $script:NotifyIcon) {
        $script:NotifyIcon.Visible = $false
        $script:NotifyIcon.Dispose()
        $script:NotifyIcon = $null
    }
    if ($null -ne $script:TrayMenu) {
        $script:TrayMenu.Dispose()
        $script:TrayMenu = $null
    }
    try { if ($null -ne $toastWindow) { $toastWindow.Close() } } catch {}
    try { $window.Close() } catch {}
    try { if ($null -ne $script:ShowEvent) { $script:ShowEvent.Dispose(); $script:ShowEvent = $null } } catch {}
    try { if ($null -ne $script:AppMutex) { $script:AppMutex.ReleaseMutex(); $script:AppMutex.Dispose(); $script:AppMutex = $null } } catch {}
    [System.Windows.Threading.Dispatcher]::CurrentDispatcher.BeginInvokeShutdown([System.Windows.Threading.DispatcherPriority]::Background)
}

# Bandeja do Sistema (System Tray) com menu escuro
$script:NotifyIcon = New-Object System.Windows.Forms.NotifyIcon
if (Test-Path $iconPath) {
    try { $script:NotifyIcon.Icon = New-Object System.Drawing.Icon($iconPath) } catch { $script:NotifyIcon.Icon = [System.Drawing.SystemIcons]::Application }
} elseif ($exePath -and ($exePath -notmatch 'powershell|pwsh')) {
    try { $script:NotifyIcon.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon($exePath) } catch { $script:NotifyIcon.Icon = [System.Drawing.SystemIcons]::Application }
} else {
    $script:NotifyIcon.Icon = [System.Drawing.SystemIcons]::Application
}

$script:TrayMenu = New-Object System.Windows.Forms.ContextMenuStrip
$script:TrayMenu.Renderer        = New-Object DarkMenuRenderer
$script:TrayMenu.ShowImageMargin = $true
$script:TrayMenu.Font            = New-Object System.Drawing.Font("Segoe UI", 9.5)
$fgLight = [System.Drawing.Color]::FromArgb(245, 245, 247)
$fgMuted = [System.Drawing.Color]::FromArgb(200, 200, 206)
$fgRed   = [System.Drawing.Color]::FromArgb(255, 105, 97)

$miOpen           = New-Object System.Windows.Forms.ToolStripMenuItem("Abrir QRD A55 Hub")
$miOpen.ForeColor = $fgLight
$miOpen.Font      = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold)
$miOpen.Add_Click({ Show-FromTray })
$script:TrayMenu.Items.Add($miOpen) | Out-Null
$script:TrayMenu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator)) | Out-Null

$script:TrayProfItems = @()
for ($ti = 0; $ti -lt 5; $ti++) {
    $pLabel = if ($ti -eq 4) { "Personalizado" } else { $presets[$ti].Name }
    $mi           = New-Object System.Windows.Forms.ToolStripMenuItem($pLabel)
    $mi.ForeColor = $fgMuted
    $mi.Tag       = $ti
    $mi.Add_Click({
        param($s, $e)
        $idx = [int]$s.Tag
        if ($idx -eq 4) {
            Select-CustomPreset $false
            Show-ProfileToast "Personalizado" ("Perfil aplicado via bandeja") "QRD A55 Hub" "#30D158"
        } else {
            Select-Preset $idx $false
            Show-ProfileToast $presets[$idx].Name ("Perfil aplicado via bandeja") "QRD A55 Hub" "#30D158"
        }
    })
    $script:TrayProfItems += $mi
    $script:TrayMenu.Items.Add($mi) | Out-Null
}

$script:TrayMenu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator)) | Out-Null

$miAuto           = New-Object System.Windows.Forms.ToolStripMenuItem("Auto-Perfil ativo")
$miAuto.ForeColor = $fgLight
$miAuto.Add_Click({ Toggle-AutoProfile })
$script:TrayMenu.Items.Add($miAuto) | Out-Null

$miMicMute           = New-Object System.Windows.Forms.ToolStripMenuItem("Silenciar microfone")
$miMicMute.ForeColor = $fgLight
$miMicMute.Add_Click({
    $muted = [AudioControl]::ToggleMicMute()
    Refresh-MicUI $muted
    if ($muted) {
        Show-ProfileToast "Microfone silenciado" "Entrada desativada" "Microfone" "#FF453A"
    } else {
        Show-ProfileToast "Microfone ativo" "Entrada liberada" "Microfone" "#30D158"
    }
})
$script:TrayMenu.Items.Add($miMicMute) | Out-Null

$miMicClean           = New-Object System.Windows.Forms.ToolStripMenuItem("Filtro Voz limpa")
$miMicClean.ForeColor = $fgLight
$miMicClean.Add_Click({ Toggle-MicClean $true })
$script:TrayMenu.Items.Add($miMicClean) | Out-Null

$miAutoStart           = New-Object System.Windows.Forms.ToolStripMenuItem("Iniciar com o Windows")
$miAutoStart.ForeColor = $fgLight
$miAutoStart.Add_Click({ Toggle-AutoStart })
$script:TrayMenu.Items.Add($miAutoStart) | Out-Null

$script:TrayMenu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator)) | Out-Null

$miExit           = New-Object System.Windows.Forms.ToolStripMenuItem("Sair")
$miExit.ForeColor = $fgRed
$miExit.Add_Click({ Exit-Hub })
$script:TrayMenu.Items.Add($miExit) | Out-Null

$script:TrayMenu.Add_Opening({
    for ($i = 0; $i -lt 5; $i++) {
        $script:TrayProfItems[$i].Checked = ($script:State.ProfileIndex -eq $i)
        if ($i -eq 4) { $script:TrayProfItems[$i].Visible = $script:State.HasCustomTab }
    }
    $miAuto.Checked      = $script:State.AutoEnabled
    $miMicMute.Checked   = [AudioControl]::GetMicMute()
    $miMicClean.Checked  = $script:State.MicCleanEnabled
    $miAutoStart.Checked = Get-AutoStartEnabled
})

$script:NotifyIcon.ContextMenuStrip = $script:TrayMenu
$script:NotifyIcon.Add_MouseClick({
    param($s, $e)
    if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left) { Show-FromTray }
})
$script:NotifyIcon.Visible = $true

# Eventos da interface
$btnAutoToggle.Add_Click({ Toggle-AutoProfile })
$btnAutoStart.Add_Click({ Toggle-AutoStart })
$window.FindName("BtnOpenAutoRules").Add_Click({ Open-AutoModal })
$window.FindName("BtnCloseAutoModal").Add_Click({ Close-AutoModal })
$window.FindName("BtnRefreshApps").Add_Click({ Populate-RunningApps })
$window.FindName("BtnTestToast").Add_Click({
    $curName = Get-ProfileDisplayName $script:State.ProfileIndex
    $subMsg  = "Configura" + [char]231 + [char]227 + "o aplicada para Jogo de Teste"
    $tagMsg  = "Perfil alterado " + [char]183 + " Pr" + [char]233 + "via"
    Show-ProfileToast $curName $subMsg $tagMsg "#30D158"
})

for ($ri = 0; $ri -lt 5; $ri++) {
    $ruleProfBtns[$ri].Tag = $ri
    $ruleProfBtns[$ri].Add_Click({
        param($s, $e)
        Set-RuleProfileChoice ([int]$s.Tag)
    })
}

$window.FindName("BtnAddAutoRule").Add_Click({
    $raw = $txtProcInput.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($raw)) { return }
    $cleanProc = $raw -replace '\.exe$', ''
    $label     = if (-not [string]::IsNullOrWhiteSpace($script:SelectedRuleLabel)) { $script:SelectedRuleLabel } else { $cleanProc }
    $pIdx      = $script:SelectedRuleProfIdx
    $pName     = if ($pIdx -eq 4) { "Personalizado" } else { $presets[$pIdx].Name }
    $filtered  = @($script:State.AutoRules | Where-Object { $_.Process -ne $cleanProc })
    $newRule   = [PSCustomObject]@{ Process = $cleanProc; Label = $label; ProfileIndex = $pIdx; ProfileName = $pName }
    $script:State.AutoRules   = @($filtered + $newRule)
    $txtProcInput.Text        = ""
    $script:SelectedRuleLabel = ""
    Save-HubState
    Populate-AutoRulesList
    Refresh-AutoProfileBar
})

function Show-CustomNotice {
    if ($script:State.HasCustomTab) {
        $customNoticeTitle.Text = "Perfil personalizado"
        $customNoticeBody.Text  = "Voc" + [char]234 + " ajustou uma barra de equaliza" + [char]231 + [char]227 + "o. Deseja aplicar esse ajuste na aba " + [char]34 + "Personalizado" + [char]34 + "?"
        $customConfirmTxt.Text  = "Ir para Personalizado"
    } else {
        $customNoticeTitle.Text = "Perfil personalizado"
        $customNoticeBody.Text  = "Voc" + [char]234 + " ajustou o " + [char]225 + "udio manualmente. Uma nova aba " + [char]34 + "Personalizado" + [char]34 + " ser" + [char]225 + " aberta para o seu perfil."
        $customConfirmTxt.Text  = "Abrir aba"
    }
    $customNoticeOverlay.Visibility = [System.Windows.Visibility]::Visible
    $fo  = New-SmoothAnim 0.0 1.0 180
    $scX = New-SmoothAnim 0.94 1.0 210 $true
    $scY = New-SmoothAnim 0.94 1.0 210 $true
    $customNoticeOverlay.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fo)
    $customNoticeScale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleXProperty, $scX)
    $customNoticeScale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleYProperty, $scY)
}

function Dismiss-CustomNotice {
    $fo = New-SmoothAnim ([double]$customNoticeOverlay.Opacity) 0.0 140
    $fo.Add_Completed({ $customNoticeOverlay.Visibility = [System.Windows.Visibility]::Collapsed })
    $customNoticeOverlay.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fo)
}

$window.FindName("BtnCustomCancel").Add_Click({
    Dismiss-CustomNotice
    $idx = $script:State.ProfileIndex
    if ($idx -ge 0 -and $idx -le 3) {
        $p                   = $presets[$idx]
        $script:IsUpdatingUI = $true
        $sliderPreamp.Value  = [double]$p.Preamp
        for ($i = 0; $i -lt 10; $i++) { $sliders[$i].Value = [double]$p.Bands[$i] }
        Update-EqLabels ([double]$p.Preamp) $p.Bands
        $script:IsUpdatingUI = $false
    }
    $script:WaitingCustomConfirm = $false
})

$window.FindName("BtnCustomConfirm").Add_Click({
    Dismiss-CustomNotice
    $script:State.HasCustomTab = $true
    $script:State.CustomPreamp = [double]$script:PendingPreamp
    $script:State.CustomBands  = @($script:PendingBands | ForEach-Object { [double]$_ })
    $script:State.ProfileIndex = 4
    $script:State.ProfileName  = "Personalizado"
    if (-not $script:AutoIsOverriding) { $script:BaseProfileBeforeAuto = 4 }
    Set-CustomTabVisibility $true
    $script:IsUpdatingUI = $true
    $sliderPreamp.Value  = $script:State.CustomPreamp
    for ($i = 0; $i -lt 10; $i++) { $sliders[$i].Value = $script:State.CustomBands[$i] }
    Update-EqLabels $script:State.CustomPreamp $script:State.CustomBands
    $script:IsUpdatingUI = $false
    Update-SegmentedPill 4
    Set-ProfileDescription ("Perfil personalizado " + [char]183 + " salvo automaticamente.")
    Write-EqConfig $script:State.CustomPreamp $script:State.CustomBands "Personalizado"
    $script:WaitingCustomConfirm = $false
})

function Handle-ManualEqChange {
    if ($script:IsUpdatingUI -or $script:WaitingCustomConfirm) { return }
    $script:EqAnimTimer.Stop()
    $pre  = [math]::Round([double]$sliderPreamp.Value, 1)
    $vals = @($sliders | ForEach-Object { [math]::Round([double]$_.Value, 1) })
    if ($script:State.ProfileIndex -eq 4) {
        $script:State.ProfileName  = "Personalizado"
        $script:State.CustomPreamp = $pre
        $script:State.CustomBands  = $vals
        Update-EqLabels $pre $vals
        Write-EqConfig $pre $vals "Personalizado"
        return
    }
    $script:WaitingCustomConfirm = $true
    $script:PendingPreamp        = $pre
    $script:PendingBands         = $vals
    $window.Dispatcher.BeginInvoke([Action]{
        [System.Windows.Input.Mouse]::Capture($null) | Out-Null
        Show-CustomNotice
    }) | Out-Null
}

$window.FindName("BtnPreset0").Add_Click({ Select-Preset 0 })
$window.FindName("BtnPreset1").Add_Click({ Select-Preset 1 })
$window.FindName("BtnPreset2").Add_Click({ Select-Preset 2 })
$window.FindName("BtnPreset3").Add_Click({ Select-Preset 3 })
$btnPreset4.Add_Click({ Select-CustomPreset })
# QRD_ProfileTuning_v7615
function Apply-QrdProfileTuning {
    $presets = @{
        "Competitivo" = @{ Preamp = -3.5; Bands = [double[]]@(-2.0, -3.5, -2.0, -1.0, 1.0, 2.5, 4.0, 4.5, 3.0, 1.5) }
        "Imersao"     = @{ Preamp = -4.0; Bands = [double[]]@(3.5, 2.5, 1.0, -0.5, -0.5, 0.5, 1.5, 2.0, 2.5, 3.0) }
        "Musica"      = @{ Preamp = -2.5; Bands = [double[]]@(1.5, 1.0, 0.0, -0.5, 0.0, 0.5, 1.0, 1.5, 2.0, 1.5) }
        "Referencia"  = @{ Preamp = -3.0; Bands = [double[]]@(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0) }
    }
    if ($script:State -and $script:State.PSObject.Properties["ProfilePresets"]) {
        foreach ($k in $presets.Keys) {
            $script:State.ProfilePresets[$k] = $presets[$k]
        }
    }
    $apoCfg = "C:\Program Files\EqualizerAPO\config\config.txt"
    $hubProfilesCfg = "C:\QRD_A55_Hub\qrd_profiles_tuning.txt"
    try {
        $txt = @(
            "# QRD A55 Audio Hub - Perfis afinados (v7.6.15)",
            "If: name=`"Competitivo`"",
            "Preamp: -3.5 dB",
            "GraphicEQ: 31 -2.0; 62 -3.5; 125 -2.0; 250 -1.0; 500 1.0; 1000 2.5; 2000 4.0; 4000 4.5; 8000 3.0; 16000 1.5",
            "If: name=`"Imersao`"",
            "Preamp: -4.0 dB",
            "GraphicEQ: 31 3.5; 62 2.5; 125 1.0; 250 -0.5; 500 -0.5; 1000 0.5; 2000 1.5; 4000 2.0; 8000 2.5; 16000 3.0",
            "If: name=`"Musica`"",
            "Preamp: -2.5 dB",
            "GraphicEQ: 31 1.5; 62 1.0; 125 0.0; 250 -0.5; 500 0.0; 1000 0.5; 2000 1.0; 4000 1.5; 8000 2.0; 16000 1.5",
            "If: name=`"Referencia`"",
            "Preamp: -3.0 dB",
            "GraphicEQ: 31 0.0; 62 0.0; 125 0.0; 250 0.0; 500 0.0; 1000 0.0; 2000 0.0; 4000 0.0; 8000 0.0; 16000 0.0"
        )
        [System.IO.File]::WriteAllLines($hubProfilesCfg, $txt, (New-Object System.Text.UTF8Encoding $false))
    } catch {}
}
try { Apply-QrdProfileTuning } catch {}
# END_QRD_ProfileTuning_v7615

# QRD_ManualHook_v7615
function Show-QrdManual {
    $m = "C:\QRD_A55_Hub\MANUAL_ATALHOS.txt"
    if (Test-Path $m) { Start-Process notepad.exe $m }
}
# END_QRD_ManualHook_v7615

# BtnPreset4_ResetHook
$script:BtnPreset4LastTick = 0
$script:BtnPreset4LockVol  = $false
$btnP4 = $window.FindName("BtnPreset4")
if ($null -ne $btnP4) {
    $btnP4.Add_Click({
        if ($script:BtnPreset4LockVol) { return }
        $now = [DateTime]::UtcNow.Ticks
        $ms  = ($now - $script:BtnPreset4LastTick) / 10000.0
        $script:BtnPreset4LastTick = $now
        if ($ms -gt 0 -and $ms -lt 1200) {
            $script:BtnPreset4LastTick = 0
            $zeroBands = [double[]]@(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
            $stateFile = "C:\QRD_A55_Hub\hub_state.json"
            $prevFile  = "C:\QRD_A55_Hub\hub_state.prev.json"
            $volSnap = @(); $eqSlid = @()
            $q = New-Object System.Collections.Generic.Queue[object]; $q.Enqueue($window)
            while ($q.Count -gt 0) {
                $el = $q.Dequeue()
                if ($el -is [System.Windows.Controls.Slider]) {
                    $nm = [string]$el.Name
                    $isVol = ($nm -match "Volume|Master|Output|Vol") -or ($el.Maximum -ge 50)
                    if ($isVol) { $volSnap += [PSCustomObject]@{ S = $el; V = [double]$el.Value } } else { $eqSlid += $el }
                }
                $n = [System.Windows.Media.VisualTreeHelper]::GetChildrenCount($el)
                for ($i = 0; $i -lt $n; $i++) { $ch = [System.Windows.Media.VisualTreeHelper]::GetChild($el, $i); if ($null -ne $ch) { $q.Enqueue($ch) } }
            }
            if (Test-Path $stateFile) { try { Copy-Item $stateFile $prevFile -Force -ErrorAction SilentlyContinue } catch {} }
            if ($script:State) { $script:State.CustomPreamp = 0.0; $script:State.CustomBands = @($zeroBands); $script:State.ProfileIndex = 4; $script:State.Preamp = 0.0; $script:State.Bands = @($zeroBands) }
            if (Test-Path $stateFile) {
                try {
                    $obj = Get-Content $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json
                    $obj.CustomPreamp = 0; $obj.CustomBands = @($zeroBands); $obj.ProfileIndex = 4; $obj.Preamp = 0; $obj.Bands = @($zeroBands)
                    ($obj | ConvertTo-Json -Depth 8) | Set-Content -Path $stateFile -Encoding UTF8
                } catch {}
            }
            try { if (Get-Command Write-EqConfig -ErrorAction SilentlyContinue) { Write-EqConfig 0.0 $zeroBands "Personalizado" } elseif (Get-Command Apply-EqState -ErrorAction SilentlyContinue) { Apply-EqState } } catch {}
            foreach ($s in $eqSlid) { $s.Value = 0.0 }
            $script:BtnPreset4LockVol = $true; $script:PendingVolSnap = $volSnap
            foreach ($item in $volSnap) { if ($null -ne $item.S) { $item.S.Value = $item.V } }
            $window.Dispatcher.BeginInvoke([System.Action]{ try { foreach ($item in $script:PendingVolSnap) { if ($null -ne $item.S) { $item.S.Value = $item.V } } } catch {}; $script:BtnPreset4LockVol = $false }, [System.Windows.Threading.DispatcherPriority]::ContextIdle) | Out-Null
            try { Add-Content -Path "C:\QRD_A55_Hub\reset_debug.log" -Value "$(Get-Date -Format 'HH:mm:ss') RESET (BtnPreset4)" -Encoding UTF8 } catch {}
            try { if (Get-Command Show-ProfileToast -ErrorAction SilentlyContinue) { Show-ProfileToast "Personalizado zerado" "2o clique em Personalizado" "Reset" "#30D158" } } catch {}
        }
    })
}


$sliderPreamp.Add_ValueChanged({ Handle-ManualEqChange })
foreach ($sl in $sliders) { $sl.Add_ValueChanged({ Handle-ManualEqChange }) }

$btnMicMute.Add_Click({ Refresh-MicUI ([AudioControl]::ToggleMicMute()) })
$btnMicClean.Add_Click({ Toggle-MicClean $false })
$window.FindName("BtnWinSound").Add_Click({ Start-Process "ms-settings:sound" })
$window.FindName("HeaderDrag").Add_MouseLeftButtonDown({
    param($s, $e)
    if ($e.LeftButton -eq [System.Windows.Input.MouseButtonState]::Pressed) { $window.DragMove() }
})
$window.FindName("BtnMinimize").Add_Click({ $window.WindowState = "Minimized" })
$window.FindName("BtnClose").Add_Click({ Hide-ToTray })
$window.Add_Closing({
    param($s, $e)
    if (-not $script:ForceExit) {
        $e.Cancel = $true
        Hide-ToTray
    }
})
$window.Add_Closed({
    Save-HubState
    $batTimer.Stop()
    $autoWatchTimer.Stop()
    $micMeterTimer.Stop()
    $showEvtTimer.Stop()
    $script:EqAnimTimer.Stop()
    $script:ToastHoldTimer.Stop()
    $script:ToastHideTimer.Stop()
    try { if ($null -ne $toastWindow) { $toastWindow.Close() } } catch {}
    if ($null -ne $script:NotifyIcon) {
        $script:NotifyIcon.Visible = $false
        $script:NotifyIcon.Dispose()
        $script:NotifyIcon = $null
    }
    [System.Windows.Threading.Dispatcher]::CurrentDispatcher.BeginInvokeShutdown([System.Windows.Threading.DispatcherPriority]::Background)
})

$sliderVol.Add_ValueChanged({
    if ($script:IsUpdatingVol) { return }
    $v = [int]$sliderVol.Value
    $valVol.Text = "$v%"
    [AudioControl]::SetMasterVolume($v)
})

# Timers
$showEvtTimer          = New-Object System.Windows.Threading.DispatcherTimer
$showEvtTimer.Interval = [TimeSpan]::FromMilliseconds(350)
$showEvtTimer.Add_Tick({
    if ($null -ne $script:ShowEvent -and $script:ShowEvent.WaitOne(0)) {
        Show-FromTray
    }
})
$showEvtTimer.Start()

$micMeterTimer          = New-Object System.Windows.Threading.DispatcherTimer
$micMeterTimer.Interval = [TimeSpan]::FromMilliseconds(240)
$micMeterTimer.Add_Tick({
    if (-not $window.IsVisible -or $window.WindowState -eq "Minimized") { return }
    if ($script:MicIsMuted) { return }
    $raw = [AudioControl]::GetCachedWaveInPeak(); if ($raw -lt 0.16) { $raw = 0.0 }
    $cur = if ($raw -le 0.001) { 0.0 } else { [math]::Min(1.0, [math]::Pow($raw, 0.6)) }
    if ($cur -gt $script:MicDisplayLevel) {
        $script:MicDisplayLevel = $cur
    } else {
        $script:MicDisplayLevel = $script:MicDisplayLevel * 0.72
    }
    if ($script:MicDisplayLevel -lt 0.01) { $script:MicDisplayLevel = 0.0 }
    $micMeterScale.ScaleX = $script:MicDisplayLevel
    if ($script:MicDisplayLevel -ge 0.88) {
        $micMeterFill.Background = "#FF9F0A"
    } else {
        $micMeterFill.Background = "#30D158"
    }
    $pct = [int][math]::Round($script:MicDisplayLevel * 100)
    $micLevelTxt.Text = "$pct%"
})
$micMeterTimer.Start()

$autoWatchTimer          = New-Object System.Windows.Threading.DispatcherTimer
$autoWatchTimer.Interval = [TimeSpan]::FromMilliseconds(1400)
$autoWatchTimer.Add_Tick({
    # Sincroniza mute externo e volume do sistema
    $curMute = [AudioControl]::GetMicMute()
    if ($curMute -ne $script:MicIsMuted) { Refresh-MicUI $curMute }
    if ($window.IsVisible -and -not $sliderVol.IsMouseCaptureWithin) {
        $sysVol = [AudioControl]::GetMasterVolume()
        if ([int]$sliderVol.Value -ne $sysVol) {
            $script:IsUpdatingVol = $true
            $sliderVol.Value      = $sysVol
            $valVol.Text          = "$sysVol%"
            $script:IsUpdatingVol = $false
        }
    }

    $rules = @($script:State.AutoRules)
    if (-not $script:State.AutoEnabled -or $rules.Count -eq 0 -or $script:WaitingCustomConfirm) { return }
    $fg      = [AudioControl]::GetActiveAppInfo()
    $fgProc  = [string]$fg[0]
    $fgTitle = [string]$fg[1]
    if ([string]::IsNullOrWhiteSpace($fgProc) -or $fgProc -eq "QRD_A55_Audio_Hub") { return }
    $matched = $null
    foreach ($r in $rules) {
        if ([string]::IsNullOrWhiteSpace($r.Process)) { continue }
        $esc = [regex]::Escape($r.Process)
        if (($fgProc -imatch $esc) -or ($fgTitle -imatch $esc)) { $matched = $r; break }
    }
    if ($null -ne $matched) {
        if (-not $script:AutoIsOverriding -or $script:AutoActiveRuleProc -ne $matched.Process) {
            if (-not $script:AutoIsOverriding) { $script:BaseProfileBeforeAuto = $script:State.ProfileIndex }
            $script:AutoIsOverriding   = $true
            $script:AutoActiveRuleProc = $matched.Process
            if ($matched.ProfileIndex -eq 4 -and $script:State.HasCustomTab) {
                Select-CustomPreset $true
            } elseif ($matched.ProfileIndex -ge 0 -and $matched.ProfileIndex -le 3) {
                Select-Preset $matched.ProfileIndex $true
            }
            $autoStatusText.Foreground = "#30D158"
            $autoStatusText.Text       = "Ativo em " + $matched.Label + " " + [char]8594 + " " + $matched.ProfileName
            $subMsg = "Configura" + [char]231 + [char]227 + "o aplicada para " + $matched.Label
            $tagMsg = "Perfil alterado " + [char]183 + " " + $matched.Label
            Show-ProfileToast $matched.ProfileName $subMsg $tagMsg "#30D158"
        }
    } elseif ($script:AutoIsOverriding) {
        $script:AutoIsOverriding   = $false
        $script:AutoActiveRuleProc = ""
        if ($script:BaseProfileBeforeAuto -eq 4 -and $script:State.HasCustomTab) {
            Select-CustomPreset $true
        } elseif ($script:BaseProfileBeforeAuto -ge 0 -and $script:BaseProfileBeforeAuto -le 3) {
            Select-Preset $script:BaseProfileBeforeAuto $true
        }
        $prevName = Get-ProfileDisplayName $script:BaseProfileBeforeAuto
        Refresh-AutoProfileBar
        $subMsg = "Voltou ao perfil anterior ao sair do jogo"
        $tagMsg = "Auto-Perfil " + [char]183 + " Restaurado"
        Show-ProfileToast $prevName $subMsg $tagMsg "#8E8E93"
    }
})
$autoWatchTimer.Start()

$batTimer          = New-Object System.Windows.Threading.DispatcherTimer
$batTimer.Interval = [TimeSpan]::FromSeconds(30)
$batTimer.Add_Tick({
    $info = Get-HeadsetInfo
    if ($info.Connected) {
        $script:State.UsedMinutes = [math]::Round($script:State.UsedMinutes + 0.5, 2)
        Save-HubState
    }
    Refresh-BatteryAndStatus
})
$batTimer.Start()

# Inicializacao de estado
$script:IsUpdatingUI = $true
$sliderPreamp.Value  = [double]$script:State.Preamp
for ($i = 0; $i -lt 10; $i++) { $sliders[$i].Value = [double]$script:State.Bands[$i] }
Update-EqLabels ([double]$script:State.Preamp) $script:State.Bands
$script:IsUpdatingUI = $false

$script:IsUpdatingVol = $true
$initVol              = [AudioControl]::GetMasterVolume()
$sliderVol.Value      = $initVol
$valVol.Text          = "$initVol%"
$script:IsUpdatingVol = $false

Set-CustomTabVisibility $script:State.HasCustomTab
if ($script:State.ProfileIndex -eq 4) {
    $profileDesc.Text = "Perfil personalizado " + [char]183 + " salvo automaticamente."
} else {
    $profileDesc.Text = $presets[$script:State.ProfileIndex].Desc
}
Refresh-AutoProfileBar
Refresh-AutoStartUI | Out-Null
Refresh-MicUI ([AudioControl]::GetMicMute())
Refresh-MicCleanUI
Update-EngineStatus
Write-EqConfig ([double]$script:State.Preamp) $script:State.Bands $script:State.ProfileName
Refresh-BatteryAndStatus

$script:HotkeyHwnd = [IntPtr]::Zero
$window.Add_SourceInitialized({
    $helper = New-Object System.Windows.Interop.WindowInteropHelper $window
    $script:HotkeyHwnd = $helper.Handle
    if ($script:HotkeyHwnd -eq [IntPtr]::Zero) { return }

    # MOD_CONTROL (0x0002) | MOD_ALT (0x0001) | MOD_NOREPEAT (0x4000)
    $mods = [uint32]0x4003
    [AudioControl]::RegisterHotKey($script:HotkeyHwnd, 9001, $mods, [uint32]0x4D) | Out-Null # M = Mute mic
    [AudioControl]::RegisterHotKey($script:HotkeyHwnd, 9002, $mods, [uint32]0x56) | Out-Null # V = Voz limpa
    [AudioControl]::RegisterHotKey($script:HotkeyHwnd, 9003, $mods, [uint32]0x50) | Out-Null # P = Ciclar perfil

    $src = [System.Windows.Interop.HwndSource]::FromHwnd($script:HotkeyHwnd)
    if ($null -ne $src) {
        $src.AddHook([System.Windows.Interop.HwndSourceHook]{
            param($hwnd, $msg, $wParam, $lParam, [ref]$handled)
            if ($msg -eq 0x0312) {
                $id = $wParam.ToInt32()
                if ($id -eq 9001) {
                    $muted = [AudioControl]::ToggleMicMute()
                    Refresh-MicUI $muted
                    if ($muted) {
                        Show-ProfileToast "Microfone silenciado" "Atalho Ctrl+Alt+M" "Atalho global" "#FF453A"
                    } else {
                        Show-ProfileToast "Microfone ativo" "Atalho Ctrl+Alt+M" "Atalho global" "#30D158"
                    }
                    $handled = $true
                } elseif ($id -eq 9002) {
                    Toggle-MicClean $true
                    $handled = $true
                } elseif ($id -eq 9003) {
                    $nextIdx = ([int]$script:State.ProfileIndex + 1) % 4
                    Select-Preset $nextIdx $false
                    Show-ProfileToast $presets[$nextIdx].Name "Atalho Ctrl+Alt+P" "Perfil alterado" "#30D158"
                    $handled = $true
                }
            }
            return [IntPtr]::Zero
        })
    }
})

$script:OsdCorner = "TopCenter"
$script:OsdDurationMs = 1800
$script:CustomProfiles = @{}
$stateFile = "C:\QRD_A55_Hub\hub_state.json"
if (Test-Path $stateFile) {
    try {
        $st = Get-Content $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($st.PSObject.Properties['OsdConfig']) {
            if ($st.OsdConfig.Corner) { $script:OsdCorner = [string]$st.OsdConfig.Corner }
            if ($st.OsdConfig.DurationMs) { $script:OsdDurationMs = [int]$st.OsdConfig.DurationMs }
        }
        if ($st.PSObject.Properties['CustomProfiles'] -and $null -ne $st.CustomProfiles) {
            foreach ($p in $st.CustomProfiles.PSObject.Properties) {
                $script:CustomProfiles[$p.Name] = $p.Value
            }
        }
    } catch {}
}
$window.Add_Loaded({
    Update-SegmentedPill $script:State.ProfileIndex $true
    $fadeIn  = New-SmoothAnim 0.0 1.0 300
    $slideIn = New-SmoothAnim 12.0 0.0 340 $true
    $windowShell.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fadeIn)
    $cardSlide.BeginAnimation([System.Windows.Media.TranslateTransform]::YProperty, $slideIn)
})

# QRD_OSDBIND_START
if (-not $script:OsdHandlersBound) {
    $script:OsdHandlersBound = $true
    $cmbOsdCorner         = $window.FindName("CmbOsdCorner")
    $txtOsdDuration       = $window.FindName("TxtOsdDuration")
    $txtCustomProfileName = $window.FindName("TxtCustomProfileName")
    $btnSaveCustomProfile = $window.FindName("BtnSaveCustomProfile")
    $cmbSavedProfiles     = $window.FindName("CmbSavedProfiles")

    if ($null -ne $cmbOsdCorner) {
        $cmbOsdCorner.ItemsSource = @("TopCenter", "TopRight", "BottomRight")
        $cmbOsdCorner.SelectedItem = $script:OsdCorner
        $cmbOsdCorner.Add_SelectionChanged({
            if ($cmbOsdCorner.SelectedItem) {
                $script:OsdCorner = [string]$cmbOsdCorner.SelectedItem
                Save-OsdAndProfile -Corner $script:OsdCorner -DurationMs $script:OsdDurationMs -ProfileLabel ""
            }
        })
    }
    if ($null -ne $txtOsdDuration) {
        $txtOsdDuration.Text = [string]$script:OsdDurationMs
    }
    if ($null -ne $cmbSavedProfiles) {
        $cmbSavedProfiles.ItemsSource = @($script:CustomProfiles.Keys)
        $cmbSavedProfiles.Add_SelectionChanged({
            $key = [string]$cmbSavedProfiles.SelectedItem
            if ($key -and $script:CustomProfiles.ContainsKey($key)) {
                $prof = $script:CustomProfiles[$key]
                if ($null -ne $prof.Bands) {
                    $script:State.Bands = @($prof.Bands)
                    if ($null -ne $prof.Preamp) { $script:State.Preamp = [double]$prof.Preamp }
                    Apply-EqState
                    Show-ProfileToast $key "Perfil personalizado" "Carregado" "#30D158"
                }
            }
        })
    }
    if ($null -ne $btnSaveCustomProfile) {
        $btnSaveCustomProfile.Add_Click({
            $label = if ($null -ne $txtCustomProfileName) { $txtCustomProfileName.Text.Trim() } else { "PerfilExtra" }
            if ([string]::IsNullOrWhiteSpace($label)) { $label = "PerfilExtra" }
            $dur = $script:OsdDurationMs
            if ($null -ne $txtOsdDuration -and [int]::TryParse($txtOsdDuration.Text, [ref]$dur)) {
                $script:OsdDurationMs = [Math]::Max(600, [Math]::Min(6000, $dur))
            }
            Save-OsdAndProfile -Corner $script:OsdCorner -DurationMs $script:OsdDurationMs -ProfileLabel $label
            if ($null -ne $cmbSavedProfiles) { $cmbSavedProfiles.ItemsSource = @($script:CustomProfiles.Keys) }
            Show-ProfileToast $label "Salvo em hub_state.json" "OSD: $($script:OsdCorner)" "#30D158"
        })
    }
}
# QRD_OSDBIND_END

if (-not $startInTray) {
    [AudioControl]::StartMicMonitor()

    
$window.Show()
}

[System.Windows.Threading.Dispatcher]::Run()


