# PrtSc tusunu dinler; basilinca tum ekrani Masaustu\EkranGoruntuleri klasorune PNG kaydeder.
$log = Join-Path $PSScriptRoot 'log.txt'
try {
$yeni = $false
$mutex = New-Object System.Threading.Mutex($true, 'ErdagiPrintScreen', [ref]$yeni)
if (-not $yeni) { exit }
$klasor = Join-Path ([Environment]::GetFolderPath('Desktop')) 'EkranGoruntuleri'
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;

public static class PrtSc
{
    delegate IntPtr HookProc(int nCode, IntPtr wParam, IntPtr lParam);
    [DllImport("user32.dll", SetLastError = true)]
    static extern IntPtr SetWindowsHookEx(int id, HookProc cb, IntPtr hMod, uint thread);
    [DllImport("user32.dll")]
    static extern IntPtr CallNextHookEx(IntPtr h, int nCode, IntPtr w, IntPtr l);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    static extern IntPtr GetModuleHandle(string name);
    [DllImport("user32.dll")]
    static extern bool SetProcessDPIAware();

    static HookProc proc = new HookProc(Callback);
    static IntPtr hook = IntPtr.Zero;
    static long last = 0;
    static string Dir;
    static string LogFile;
    static System.Media.SoundPlayer snd;

    class Toast : Form
    {
        protected override bool ShowWithoutActivation { get { return true; } }
        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams cp = base.CreateParams;
                cp.ExStyle |= 0x08000000 | 0x00000008 | 0x00000080;
                return cp;
            }
        }
    }

    static void ShowToast(int no)
    {
        Toast f = new Toast();
        float k = 1f;
        using (Graphics g = f.CreateGraphics()) { k = g.DpiX / 96f; }
        f.FormBorderStyle = FormBorderStyle.None;
        f.ShowInTaskbar = false;
        f.StartPosition = FormStartPosition.Manual;
        f.BackColor = Color.FromArgb(30, 30, 30);
        f.Opacity = 0.92;
        f.Size = new Size((int)(430 * k), (int)(84 * k));
        Rectangle wa = Screen.PrimaryScreen.WorkingArea;
        f.Location = new Point(wa.Right - f.Width - (int)(20 * k), wa.Bottom - f.Height - (int)(20 * k));
        Label l = new Label();
        l.Dock = DockStyle.Fill;
        l.TextAlign = ContentAlignment.MiddleLeft;
        l.ForeColor = Color.White;
        l.Font = new Font("Segoe UI", 12f, FontStyle.Bold);
        l.Text = "Ekran g\u00F6r\u00FCnt\u00FCs\u00FC al\u0131nd\u0131";
        f.Controls.Add(l);
        Label num = new Label();
        num.Dock = DockStyle.Left;
        num.Width = (int)(150 * k);
        num.TextAlign = ContentAlignment.MiddleCenter;
        num.ForeColor = Color.FromArgb(90, 220, 120);
        num.Font = new Font("Segoe UI", 30f, FontStyle.Bold);
        num.Text = no.ToString();
        f.Controls.Add(num);
        System.Windows.Forms.Timer t = new System.Windows.Forms.Timer();
        t.Interval = 1300;
        t.Tick += delegate { t.Stop(); f.Close(); };
        f.Shown += delegate { t.Start(); };
        Application.Run(f);
    }

    static void Log(string s)
    {
        try { File.AppendAllText(LogFile, DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + " " + s + "\r\n"); }
        catch { }
    }

    public static void Run(string saveDir, string logFile)
    {
        Dir = saveDir;
        LogFile = logFile;
        SetProcessDPIAware();
        Directory.CreateDirectory(Dir);
        try
        {
            string wav = Path.Combine(Path.GetDirectoryName(logFile), "shutter.wav");
            if (File.Exists(wav)) { snd = new System.Media.SoundPlayer(wav); snd.Load(); }
        }
        catch { snd = null; }
        hook = SetWindowsHookEx(13, proc, GetModuleHandle(null), 0);
        if (hook == IntPtr.Zero)
        {
            Log("HATA kanca kurulamadi: " + Marshal.GetLastWin32Error());
            return;
        }
        Log("Basladi");
        Application.Run();
    }

    static IntPtr Callback(int nCode, IntPtr wParam, IntPtr lParam)
    {
        if (nCode >= 0 && Marshal.ReadInt32(lParam) == 0x2C)
        {
            long now = DateTime.Now.Ticks / 10000;
            bool fire = (now - last) > 800;
            last = now;
            if (fire)
            {
                Thread t = new Thread(new ThreadStart(Capture));
                t.SetApartmentState(ApartmentState.STA);
                t.IsBackground = true;
                t.Start();
            }
            return (IntPtr)1;
        }
        return CallNextHookEx(hook, nCode, wParam, lParam);
    }

    static int NextNo()
    {
        int max = 0;
        foreach (string p in Directory.GetFiles(Dir, "*.png"))
        {
            int v;
            if (int.TryParse(Path.GetFileNameWithoutExtension(p), out v) && v > max) max = v;
        }
        return max + 1;
    }

    static void Capture()
    {
        try
        {
            int no = 0;
            Directory.CreateDirectory(Dir);
            Rectangle b = SystemInformation.VirtualScreen;
            using (Bitmap bmp = new Bitmap(b.Width, b.Height))
            {
                using (Graphics g = Graphics.FromImage(bmp))
                {
                    g.CopyFromScreen(b.Left, b.Top, 0, 0, bmp.Size);
                }
                no = NextNo();
                string f = Path.Combine(Dir, no + ".png");
                bmp.Save(f, ImageFormat.Png);
                try { Clipboard.SetImage(bmp); } catch { }
                Log("Kaydedildi: " + f);
            }
            try { if (snd != null) snd.Play(); else System.Media.SystemSounds.Asterisk.Play(); } catch { }
            ShowToast(no);
        }
        catch (Exception e)
        {
            Log("HATA " + e.Message);
        }
    }
}
"@
[PrtSc]::Run($klasor, $log)
} catch {
    Add-Content -Path $log -Value ("HATA " + $_)
}
