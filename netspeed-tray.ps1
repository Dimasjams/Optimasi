# NetSpeed - kecepatan download/upload yang menempel di taskbar, dua baris seperti jam Windows.
#   Posisi otomatis: tepat di kiri area tray (tombol ^), ikut bergeser bila ikon tray bertambah.
#   Seret bar          : pindahkan manual (tersimpan). Menu "Posisi otomatis" mengembalikannya.
#   Klik kiri bar      : buka/tutup grafik 60 detik
#   Klik kanan bar/ikon: menu
# Otomatis bersembunyi saat ada aplikasi layar penuh.
# Opsi: -Pengaturan  langsung membuka jendela Pengaturan tampilan saat mulai.
param([switch]$Pengaturan)

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices; using System.Text;
public static class NetSpeedNative {
    [DllImport("user32.dll")] public static extern bool DestroyIcon(IntPtr h);
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string c, string n);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr p, IntPtr after, string c, string n);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
}
"@
[void][NetSpeedNative]::SetProcessDPIAware()

# Hanya satu salinan. Jika versi lama masih jalan, minta keluar dengan rapi supaya ikonnya
# dilepas (dihentikan paksa meninggalkan "ikon hantu" di tray sampai mouse melewatinya).
$mutex = New-Object System.Threading.Mutex($false, 'Local\NetSpeedTray')
$exitSignal = New-Object System.Threading.EventWaitHandle($false, 'AutoReset', 'Local\NetSpeedTrayExit')
$owned = $false
try { $owned = $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $owned = $true }
if (-not $owned) {
    [void]$exitSignal.Set()
    try { $owned = $mutex.WaitOne(5000) } catch [System.Threading.AbandonedMutexException] { $owned = $true }
    if (-not $owned) { exit }
}

# ---------- Ukuran, font, warna ----------
$scr = [Windows.Forms.Screen]::PrimaryScreen
$gScreen = [Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
$S = $gScreen.DpiX / 96.0

$families = (New-Object Drawing.Text.InstalledFontCollection).Families.Name
$iconFamily = if ($families -contains 'Segoe Fluent Icons') { 'Segoe Fluent Icons' } else { 'Segoe MDL2 Assets' }
$GLYPH_DN = [string][char]0xE74B      # ikon panah Down Windows
$GLYPH_UP = [string][char]0xE74A      # ikon panah Up Windows
$ARROW_DN = [char]0x2193
$ARROW_UP = [char]0x2191

$fontText = New-Object Drawing.Font('Segoe UI', [float](12 * $S), [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
# ---------- Setelan (tersimpan di netspeed-setelan.txt) ----------
$setFile = Join-Path $PSScriptRoot 'netspeed-setelan.txt'
$script:set = @{ ikon = 'sedang'; gaya = 'menyatu'; mode = 'tray'; tlayout = 'tumpuk'; thuruf = 'pixel'; twarna = 'mono' }
# mode   : tray = ikon tray asli, bar = bar lebar
# tlayout: tampilan ikon tray (tumpuk / panah / unduh / grafik)
# thuruf : huruf ikon tray (bahnc / segoe / consolas / tahoma)
# twarna : warna ikon tray (mono / warna)
try {
    if (Test-Path $setFile) {
        foreach ($ln in Get-Content $setFile -ErrorAction Stop) {
            if ($ln -match '^\s*(\w+)\s*=\s*(\w+)\s*$') { $script:set[$Matches[1]] = $Matches[2] }
        }
    }
} catch {}
$ICON_PX = @{ kecil = 11; sedang = 13; besar = 15 }

function Save-Settings {
    try { Set-Content -Path $setFile -Value @("ikon=$($script:set.ikon)", "gaya=$($script:set.gaya)", "mode=$($script:set.mode)", "tlayout=$($script:set.tlayout)", "thuruf=$($script:set.thuruf)", "twarna=$($script:set.twarna)") -ErrorAction Stop } catch {}
}
function Set-IconFont {
    $px = $ICON_PX[$script:set.ikon]; if (-not $px) { $px = 13 }
    if ($script:fontIcon) { $script:fontIcon.Dispose() }
    $script:fontIcon = New-Object Drawing.Font($iconFamily, [float]($px * $S), [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
}
Set-IconFont
$fontSmall = New-Object Drawing.Font('Segoe UI', 7.5)
$cDn = [Drawing.Color]::FromArgb(74, 222, 128)
$cUp = [Drawing.Color]::FromArgb(251, 146, 60)
$brDn = New-Object Drawing.SolidBrush($cDn)
$brUp = New-Object Drawing.SolidBrush($cUp)
$brGray = New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(140, 140, 150))
$script:bg = [Drawing.Color]::FromArgb(28, 28, 28)

# Lebar kolom teks = lebar teks terpanjang, supaya angka rata kanan dan tidak "lompat"
$colW = [int][math]::Ceiling($gScreen.MeasureString('999.9 Mbps', $fontText).Width)
$gScreen.Dispose()
$padL = [int](6 * $S); $iconW = [int](18 * $S); $gap = [int](2 * $S); $padR = [int](4 * $S)
$barW = $padL + $iconW + $gap + $colW + $padR

$N = 60
$dn = [double[]]::new($N)
$up = [double[]]::new($N)

function Get-Bytes {
    $rx = 0L; $tx = 0L
    foreach ($n in [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()) {
        if ($n.OperationalStatus -eq 'Up' -and $n.NetworkInterfaceType -ne 'Loopback' -and $n.NetworkInterfaceType -ne 'Tunnel') {
            $s = $n.GetIPStatistics(); $rx += $s.BytesReceived; $tx += $s.BytesSent
        }
    }
    , @($rx, $tx)
}

function Format-Speed([double]$bytesPerSec) {
    $bits = $bytesPerSec * 8
    if ($bits -ge 1e9) { '{0:N1} Gbps' -f ($bits / 1e9) }
    elseif ($bits -ge 1e6) { '{0:N1} Mbps' -f ($bits / 1e6) }
    elseif ($bits -ge 1e3) { '{0:N0} Kbps' -f ($bits / 1e3) }
    else { '{0:N0} bps' -f $bits }
}

# ---------- Posisi ----------
$tbH = $scr.Bounds.Bottom - $scr.WorkingArea.Bottom
if ($tbH -lt 20) { $tbH = [int](48 * $S) }
$tbTop = $scr.Bounds.Bottom - $tbH

# Tebal garis tepi atas taskbar: baris teratas yang warnanya beda dari isi taskbar (maks 4 px)
function Get-TopInset {
    $best = 1
    foreach ($fx in 0.02, 0.68, 0.72, 0.76) {
        $sx = $scr.Bounds.Left + [int]($scr.Bounds.Width * $fx)
        $b = New-Object Drawing.Bitmap(1, 8)
        $g = [Drawing.Graphics]::FromImage($b)
        try {
            $g.CopyFromScreen($sx, $tbTop, 0, 0, (New-Object Drawing.Size(1, 8)))
            $base = $b.GetPixel(0, 7)
            $inset = 0
            for ($i = 0; $i -lt 4; $i++) {
                $c = $b.GetPixel(0, $i)
                if (([math]::Abs($c.R - $base.R) + [math]::Abs($c.G - $base.G) + [math]::Abs($c.B - $base.B)) -gt 12) { $inset = $i + 1 } else { break }
            }
            $best = [math]::Max($best, $inset)
        } catch {}
        $g.Dispose(); $b.Dispose()
    }
    return $best
}
$topInset = Get-TopInset
$posFile = Join-Path $PSScriptRoot 'netspeed-posisi.txt'

# Tepi kiri area tray (tombol ^, ikon tray, bahasa, jam)
function Get-AutoX {
    $tb = [NetSpeedNative]::FindWindow('Shell_TrayWnd', $null)
    $tn = [NetSpeedNative]::FindWindowEx($tb, [IntPtr]::Zero, 'TrayNotifyWnd', $null)
    if ($tn -ne [IntPtr]::Zero) {
        $r = New-Object NetSpeedNative+RECT
        if ([NetSpeedNative]::GetWindowRect($tn, [ref]$r) -and $r.Right -gt $r.Left) {
            return [int]($r.Left - $barW - 6 * $S)
        }
    }
    return [int]($scr.Bounds.Right - 330 * $S)
}

function Limit-X([int]$x) { [math]::Min([math]::Max($scr.Bounds.Left, $x), $scr.Bounds.Right - $barW) }

$script:manualX = $null
try { if (Test-Path $posFile) { $script:manualX = [int](Get-Content $posFile -ErrorAction Stop | Select-Object -First 1) } } catch {}

$bar = New-Object Windows.Forms.Form
$bar.FormBorderStyle = 'None'
$bar.ShowInTaskbar = $false
$bar.TopMost = $true
$bar.StartPosition = 'Manual'
$bar.Size = New-Object Drawing.Size($barW, ($tbH - $topInset))
$startX = if ($null -ne $script:manualX) { $script:manualX } else { Get-AutoX }
$bar.Location = New-Object Drawing.Point((Limit-X $startX), ($tbTop + $topInset))

$canvas = New-Object Windows.Forms.PictureBox
$canvas.Dock = 'Fill'
$bar.Controls.Add($canvas)

# Warna taskbar = warna terbanyak di baris paling bawah layar (bar sendiri tidak ikut dihitung)
function Update-Background {
    $W = $scr.Bounds.Width
    $b = New-Object Drawing.Bitmap($W, 1)
    $g = [Drawing.Graphics]::FromImage($b)
    try { $g.CopyFromScreen($scr.Bounds.Left, ($scr.Bounds.Bottom - 2), 0, 0, (New-Object Drawing.Size($W, 1))) }
    catch { $g.Dispose(); $b.Dispose(); return }
    $counts = @{}
    for ($i = 0; $i -lt $W; $i += 3) {
        $sx = $scr.Bounds.Left + $i
        if ($sx -ge $bar.Left -and $sx -lt $bar.Right) { continue }
        $k = $b.GetPixel($i, 0).ToArgb()
        $counts[$k] = 1 + [int]$counts[$k]
    }
    if ($counts.Count -gt 0) {
        $best = ($counts.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
        $script:bg = [Drawing.Color]::FromArgb($best)
    }
    $g.Dispose(); $b.Dispose()
}

# Menggambar isi bar; dipakai bar asli dan pratinjau di jendela Pengaturan
function New-BarBitmap([int]$w, [int]$h, [double]$d, [double]$u, [string]$gaya, [string]$ikon, [Drawing.Color]$bgc) {
    $bmp = New-Object Drawing.Bitmap($w, $h)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.TextRenderingHint = 'AntiAliasGridFit'
    $g.SmoothingMode = 'AntiAlias'
    $g.Clear($bgc)
    $lum = 0.299 * $bgc.R + 0.587 * $bgc.G + 0.114 * $bgc.B
    $light = $lum -gt 140
    $txtBrush = if ($light) { [Drawing.Brushes]::Black } else { [Drawing.Brushes]::White }
    $ownFont = $ikon -ne $script:set.ikon
    $fIcon = if ($ownFont) {
        $px = $ICON_PX[$ikon]; if (-not $px) { $px = 13 }
        New-Object Drawing.Font($iconFamily, [float]($px * $S), [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
    } else { $script:fontIcon }

    # Gaya "kotak": latar membulat sedikit lebih terang/gelap, seperti efek hover tombol taskbar
    if ($gaya -eq 'kotak') {
        $dl = if ($light) { -14 } else { 16 }
        $kc = [Drawing.Color]::FromArgb([math]::Min(255, [math]::Max(0, $bgc.R + $dl)), [math]::Min(255, [math]::Max(0, $bgc.G + $dl)), [math]::Min(255, [math]::Max(0, $bgc.B + $dl)))
        $m = [float](3 * $S); $r = [float](6 * $S)
        $rx = $m; $ry = $m; $rw = [float]($w - 2 * $m - 1); $rh = [float]($h - 2 * $m - 1)
        $path = New-Object Drawing.Drawing2D.GraphicsPath
        $path.AddArc($rx, $ry, 2 * $r, 2 * $r, 180, 90)
        $path.AddArc($rx + $rw - 2 * $r, $ry, 2 * $r, 2 * $r, 270, 90)
        $path.AddArc($rx + $rw - 2 * $r, $ry + $rh - 2 * $r, 2 * $r, 2 * $r, 0, 90)
        $path.AddArc($rx, $ry + $rh - 2 * $r, 2 * $r, 2 * $r, 90, 90)
        $path.CloseFigure()
        $kb = New-Object Drawing.SolidBrush($kc)
        $g.FillPath($kb, $path)
        $kb.Dispose(); $path.Dispose()
    }

    # Dua baris rapat di tengah, seperti jam Windows
    $rowH = [float](16 * $S)
    $y1 = [float]($h / 2 - $rowH)
    $y2 = [float]($h / 2)
    $iconX = [float]$padL
    $textX = [float]($padL + $iconW + $gap)

    $sfIcon = New-Object Drawing.StringFormat; $sfIcon.Alignment = 'Center'; $sfIcon.LineAlignment = 'Center'
    $sfText = New-Object Drawing.StringFormat; $sfText.Alignment = 'Far'; $sfText.LineAlignment = 'Center'

    # Ikon monokrom seperti ikon taskbar Windows: warnanya sama dengan teks
    $g.DrawString($GLYPH_DN, $fIcon, $txtBrush, (New-Object Drawing.RectangleF($iconX, $y1, [float]$iconW, $rowH)), $sfIcon)
    $g.DrawString((Format-Speed $d), $fontText, $txtBrush, (New-Object Drawing.RectangleF($textX, $y1, [float]$colW, $rowH)), $sfText)
    $g.DrawString($GLYPH_UP, $fIcon, $txtBrush, (New-Object Drawing.RectangleF($iconX, $y2, [float]$iconW, $rowH)), $sfIcon)
    $g.DrawString((Format-Speed $u), $fontText, $txtBrush, (New-Object Drawing.RectangleF($textX, $y2, [float]$colW, $rowH)), $sfText)

    if ($ownFont) { $fIcon.Dispose() }
    $sfIcon.Dispose(); $sfText.Dispose(); $g.Dispose()
    return $bmp
}

function Update-Bar([double]$d, [double]$u) {
    $w = $canvas.Width; $h = $canvas.Height
    if ($w -le 0 -or $h -le 0) { return }
    $bmp = New-BarBitmap $w $h $d $u $script:set.gaya $script:set.ikon $script:bg
    $old = $canvas.Image
    $canvas.Image = $bmp
    if ($old) { $old.Dispose() }
}

function Test-Fullscreen {
    $fg = [NetSpeedNative]::GetForegroundWindow()
    if ($fg -eq [IntPtr]::Zero -or $fg -eq $bar.Handle) { return $false }
    $sb = New-Object System.Text.StringBuilder 64
    [void][NetSpeedNative]::GetClassName($fg, $sb, 64)
    if ($sb.ToString() -in 'Progman', 'WorkerW', 'Shell_TrayWnd', 'Shell_SecondaryTrayWnd') { return $false }
    $r = New-Object NetSpeedNative+RECT
    [void][NetSpeedNative]::GetWindowRect($fg, [ref]$r)
    return ($r.Left -le $scr.Bounds.Left -and $r.Top -le $scr.Bounds.Top -and $r.Right -ge $scr.Bounds.Right -and $r.Bottom -ge $scr.Bounds.Bottom)
}

# ---------- Grafik 60 detik ----------
$form = New-Object Windows.Forms.Form
$form.FormBorderStyle = 'None'
$form.ShowInTaskbar = $false
$form.TopMost = $true
$form.StartPosition = 'Manual'
$form.BackColor = [Drawing.Color]::FromArgb(24, 24, 27)
$form.Size = New-Object Drawing.Size([int](250 * $S), [int](130 * $S))
$lblDn = New-Object Windows.Forms.Label
$lblDn.AutoSize = $true; $lblDn.ForeColor = $cDn
$lblDn.Font = New-Object Drawing.Font('Segoe UI', 10, [Drawing.FontStyle]::Bold)
$lblDn.Location = New-Object Drawing.Point([int](10 * $S), [int](8 * $S))
$lblUp = New-Object Windows.Forms.Label
$lblUp.AutoSize = $true; $lblUp.ForeColor = $cUp; $lblUp.Font = $lblDn.Font
$lblUp.Location = New-Object Drawing.Point([int](130 * $S), [int](8 * $S))
$pic = New-Object Windows.Forms.PictureBox
$pic.Location = New-Object Drawing.Point([int](10 * $S), [int](36 * $S))
$pic.Size = New-Object Drawing.Size([int](230 * $S), [int](84 * $S))
$form.Controls.AddRange(@($lblDn, $lblUp, $pic))
$form.Add_Click({ $form.Hide() })
$pic.Add_Click({ $form.Hide() })

function Update-Graph {
    $w = $pic.Width; $h = $pic.Height
    $bmp = New-Object Drawing.Bitmap($w, $h)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.Clear([Drawing.Color]::FromArgb(34, 34, 38))
    $max = [math]::Max(125000, (($dn + $up) | Measure-Object -Maximum).Maximum)
    foreach ($set in @(@($dn, $cDn), @($up, $cUp))) {
        $pts = [Drawing.PointF[]]::new($N)
        for ($i = 0; $i -lt $N; $i++) {
            $pts[$i] = New-Object Drawing.PointF(($i * ($w - 1) / ($N - 1)), ($h - 2 - ($set[0][$i] / $max) * ($h - 16)))
        }
        $pen = New-Object Drawing.Pen($set[1], [float](1.6 * $S))
        $g.DrawLines($pen, $pts)
        $pen.Dispose()
    }
    $g.DrawString(('puncak skala: ' + (Format-Speed $max)), $fontSmall, $brGray, 2, 1)
    $old = $pic.Image
    $pic.Image = $bmp
    if ($old) { $old.Dispose() }
    $g.Dispose()
}

function Switch-Graph {
    if ($form.Visible) { $form.Hide(); return }
    $fx = [math]::Min($bar.Right - $form.Width, $scr.WorkingArea.Right - $form.Width - 8)
    $fx = [math]::Max($scr.WorkingArea.Left + 8, $fx)
    $form.Location = New-Object Drawing.Point($fx, ($scr.WorkingArea.Bottom - $form.Height - 8))
    $lblDn.Text = "$ARROW_DN $(Format-Speed $dn[$N - 1])"
    $lblUp.Text = "$ARROW_UP $(Format-Speed $up[$N - 1])"
    Update-Graph
    $form.Show()
}

# ---------- Ikon tray asli ----------
# Ikon tray bisa diseret dan diurutkan seperti ikon tray lain (Steam, OneDrive, dst).
$tray = New-Object Windows.Forms.NotifyIcon
$isz = [Windows.Forms.SystemInformation]::SmallIconSize
$script:hIcon = [IntPtr]::Zero
$fTray = New-Object Drawing.Font('Segoe UI', [float][math]::Max(7, [math]::Floor($isz.Height * 0.52)), [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
$brTrayDn = [Drawing.Brushes]::White
$brTrayUp = New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(190, 190, 190))

# Ganti ikon dan bebaskan handle lama supaya memori tidak bocor
function Set-TrayBitmap([Drawing.Bitmap]$bmp) {
    $h = $bmp.GetHicon()
    $tray.Icon = [Drawing.Icon]::FromHandle($h)
    if ($script:hIcon -ne [IntPtr]::Zero) { [void][NetSpeedNative]::DestroyIcon($script:hIcon) }
    $script:hIcon = $h
}

# Angka Mbps maksimal 3 karakter agar muat di ikon 16-24 px
function Format-Short([double]$bytesPerSec) {
    $m = $bytesPerSec * 8 / 1e6
    if ($m -ge 999) { '999' }
    elseif ($m -ge 10) { '{0:N0}' -f $m }
    else { '{0:N1}' -f $m }
}

# ---------- Pilihan ikon tray ----------
$TRAY_FONTS = [ordered]@{
    pixel    = @('', 'Regular', 'Piksel tajam')
    bahnc    = @('Bahnschrift SemiBold Condensed', 'Regular', 'Bahnschrift Condensed')
    segoe    = @('Segoe UI', 'Bold', 'Segoe UI Tebal')
    consolas = @('Consolas', 'Bold', 'Consolas (mono)')
    tahoma   = @('Tahoma', 'Bold', 'Tahoma')
}
$TRAY_LAYOUTS = [ordered]@{
    tumpuk = 'Dua angka'
    panah  = 'Angka + panah'
    unduh  = 'Download saja'
    grafik = 'Grafik mini'
}
$TRAY_COLORS = [ordered]@{ mono = 'Putih (gaya Windows)'; warna = 'Hijau / oranye' }
$script:fontCache = @{}

# ---------- Font piksel 4x7: setiap titik pas di grid ikon 16 px, jadi tajam tanpa buram ----------
$PIXEL_GLYPHS = @{
    '0' = '.##.', '#..#', '#..#', '#..#', '#..#', '#..#', '.##.'
    '1' = '..#.', '.##.', '..#.', '..#.', '..#.', '..#.', '.###'
    '2' = '.##.', '#..#', '...#', '..#.', '.#..', '#...', '####'
    '3' = '###.', '...#', '...#', '.##.', '...#', '...#', '###.'
    '4' = '#..#', '#..#', '#..#', '####', '...#', '...#', '...#'
    '5' = '####', '#...', '#...', '###.', '...#', '...#', '###.'
    '6' = '.##.', '#...', '#...', '###.', '#..#', '#..#', '.##.'
    '7' = '####', '...#', '..#.', '..#.', '.#..', '.#..', '.#..'
    '8' = '.##.', '#..#', '#..#', '.##.', '#..#', '#..#', '.##.'
    '9' = '.##.', '#..#', '#..#', '.###', '...#', '...#', '.##.'
    '.' = '.', '.', '.', '.', '.', '.', '#'
}
# Font piksel tebal 5x9 (garis 2 piksel), setebal ikon tray lain
$PIXEL_BIG = @{
    '0' = '.###.', '##.##', '##.##', '##.##', '##.##', '##.##', '##.##', '##.##', '.###.'
    '1' = '..##.', '.###.', '..##.', '..##.', '..##.', '..##.', '..##.', '..##.', '.####'
    '2' = '.###.', '##.##', '...##', '...##', '..##.', '.##..', '##...', '##...', '#####'
    '3' = '####.', '...##', '...##', '.###.', '...##', '...##', '...##', '...##', '####.'
    '4' = '##.##', '##.##', '##.##', '##.##', '#####', '...##', '...##', '...##', '...##'
    '5' = '#####', '##...', '##...', '####.', '...##', '...##', '...##', '##.##', '.###.'
    '6' = '.###.', '##...', '##...', '####.', '##.##', '##.##', '##.##', '##.##', '.###.'
    '7' = '#####', '...##', '...##', '..##.', '..##.', '.##..', '.##..', '.##..', '.##..'
    '8' = '.###.', '##.##', '##.##', '.###.', '##.##', '##.##', '##.##', '##.##', '.###.'
    '9' = '.###.', '##.##', '##.##', '##.##', '.####', '...##', '...##', '...##', '.###.'
    '.' = '..', '..', '..', '..', '..', '..', '..', '##', '##'
}
$PIXEL_ARROW_DN = '#####', '.###.', '..#..'
$PIXEL_ARROW_UP = '..#..', '.###.', '#####'

function Get-PixelWidth([string]$text, $font = $PIXEL_GLYPHS) {
    $w = 0
    foreach ($ch in $text.ToCharArray()) { $gl = $font["$ch"]; if ($gl) { $w += $gl[0].Length + 1 } }
    return [math]::Max(0, $w - 1)
}

function Draw-PixelRows($g, $brush, [string[]]$rows, [int]$x, [int]$y) {
    for ($r = 0; $r -lt $rows.Length; $r++) {
        $line = $rows[$r]
        for ($c = 0; $c -lt $line.Length; $c++) {
            if ($line[$c] -eq '#') { $g.FillRectangle($brush, ($x + $c), ($y + $r), 1, 1) }
        }
    }
}

function Draw-PixelText($g, $brush, [string]$text, [int]$x, [int]$y, $font = $PIXEL_GLYPHS) {
    foreach ($ch in $text.ToCharArray()) {
        $gl = $font["$ch"]
        if (-not $gl) { continue }
        Draw-PixelRows $g $brush $gl $x $y
        $x += $gl[0].Length + 1
    }
}

# Teks pendek untuk tampilan "Angka + panah" (maks 2 digit agar muat di samping panah)
function Format-Tiny([double]$bytesPerSec) {
    $m = $bytesPerSec * 8 / 1e6
    if ($m -ge 99) { return '99' }
    if ($m -ge 1) { return '{0:N0}' -f [math]::Floor($m) }
    if ($m -ge 0.05) { return ('{0:N1}' -f $m).Substring(1) }
    return '0'
}

# Font terbesar yang masih memuat teks contoh selebar $maxW
function Get-FitFont([string]$key, [string]$sample, [float]$maxW, [float]$maxH) {
    $ck = "$key|$sample|$maxW|$maxH"
    if ($script:fontCache.ContainsKey($ck)) { return $script:fontCache[$ck] }
    $spec = $TRAY_FONTS[$key]; if (-not $spec) { $spec = $TRAY_FONTS['segoe'] }
    $fam = if ($families -contains $spec[0]) { $spec[0] } else { 'Segoe UI' }
    $style = [Drawing.FontStyle]$spec[1]
    $tmp = New-Object Drawing.Bitmap(1, 1); $mg = [Drawing.Graphics]::FromImage($tmp)
    $sfm = [Drawing.StringFormat]::GenericTypographic
    $px = [float]$maxH
    while ($px -gt 5) {
        $t = New-Object Drawing.Font($fam, $px, $style, [Drawing.GraphicsUnit]::Pixel)
        $w = $mg.MeasureString($sample, $t, 1000, $sfm).Width
        $t.Dispose()
        if ($w -le $maxW) { break }
        $px -= 0.5
    }
    $mg.Dispose(); $tmp.Dispose()
    $f = New-Object Drawing.Font($fam, [float]$px, $style, [Drawing.GraphicsUnit]::Pixel)
    $script:fontCache[$ck] = $f
    return $f
}

function Get-TrayColors([string]$warna) {
    if ($warna -eq 'warna') { return @($cDn, $cUp) }
    return @([Drawing.Color]::White, [Drawing.Color]::FromArgb(185, 185, 185))
}

# Menggambar ikon tray; dipakai ikon asli dan pratinjau di jendela Pengaturan
function New-TrayBitmap([double]$d, [double]$u, [string]$layout, [string]$huruf, [string]$warna, [double[]]$histD) {
    $W = $isz.Width; $H = $isz.Height
    $bmp = New-Object Drawing.Bitmap($W, $H)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.TextRenderingHint = 'AntiAliasGridFit'
    $g.SmoothingMode = 'AntiAlias'
    $g.Clear([Drawing.Color]::Transparent)
    $cols = Get-TrayColors $warna
    $bD = New-Object Drawing.SolidBrush($cols[0]); $bU = New-Object Drawing.SolidBrush($cols[1])
    $sf = New-Object Drawing.StringFormat
    $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
    $sf.FormatFlags = 'NoWrap, NoClip'
    $half = [float]($H / 2)

    # Font piksel: digambar titik demi titik tanpa penghalusan
    if ($huruf -eq 'pixel' -and $layout -ne 'grafik') {
        $g.SmoothingMode = 'None'
        $mid = [int][math]::Floor($H / 2)
        $rowY = @(($mid - 7), ($mid + 1))   # 16 px: baris 1-7 dan 9-15
        switch ($layout) {
            'panah' {
                $vals = @((Format-Tiny $d), (Format-Tiny $u))
                $arrows = @($PIXEL_ARROW_DN, $PIXEL_ARROW_UP)
                $brs = @($bD, $bU)
                for ($i = 0; $i -lt 2; $i++) {
                    Draw-PixelRows $g $brs[$i] $arrows[$i] 0 ($rowY[$i] + 2)
                    $tw = Get-PixelWidth $vals[$i]
                    Draw-PixelText $g $brs[$i] $vals[$i] ($W - $tw) $rowY[$i]
                }
            }
            'unduh' {
                # Angka download tebal 5x9; jika 3 digit tidak muat, pakai angka kecil 4x7
                $t = Format-Short $d
                $bw = Get-PixelWidth $t $PIXEL_BIG
                if ($bw -le $W) {
                    Draw-PixelText $g $bD $t ([int][math]::Floor(($W - $bw) / 2)) 2 $PIXEL_BIG
                }
                else {
                    Draw-PixelText $g $bD $t ([int][math]::Floor(($W - (Get-PixelWidth $t)) / 2)) 3
                }
                # Garis upload di dasar ikon: panjangnya sebanding dengan upload terhadap total
                $max = [math]::Max(125000, $d + $u)
                $g.FillRectangle($bU, 0, ($H - 3), [int][math]::Max(2, [math]::Round(($u / $max) * $W)), 2)
            }
            default {
                $vals = @((Format-Short $d), (Format-Short $u))
                $brs = @($bD, $bU)
                for ($i = 0; $i -lt 2; $i++) {
                    $tw = Get-PixelWidth $vals[$i]
                    Draw-PixelText $g $brs[$i] $vals[$i] ([int][math]::Floor(($W - $tw) / 2)) $rowY[$i]
                }
            }
        }
        $bD.Dispose(); $bU.Dispose(); $sf.Dispose(); $g.Dispose()
        return $bmp
    }

    switch ($layout) {
        'panah' {
            # Panah kecil di kiri, angka di kanan
            $f = Get-FitFont $huruf '88' ([float]($W * 0.66)) ([float]($half + 1))
            $sfR = New-Object Drawing.StringFormat; $sfR.Alignment = 'Far'; $sfR.LineAlignment = 'Center'; $sfR.FormatFlags = 'NoWrap, NoClip'
            $aw = [float]($W * 0.30)
            foreach ($row in @(@(0, $d, $bD, $true), @(1, $u, $bU, $false))) {
                $y0 = [float]($row[0] * $half)
                $cx = $aw / 2; $cy = $y0 + $half / 2; $s = [float]($half * 0.36)
                $pts = if ($row[3]) {
                    [Drawing.PointF[]]@((New-Object Drawing.PointF(($cx - $s), ($cy - $s * 0.6))), (New-Object Drawing.PointF(($cx + $s), ($cy - $s * 0.6))), (New-Object Drawing.PointF($cx, ($cy + $s * 0.8))))
                } else {
                    [Drawing.PointF[]]@((New-Object Drawing.PointF(($cx - $s), ($cy + $s * 0.6))), (New-Object Drawing.PointF(($cx + $s), ($cy + $s * 0.6))), (New-Object Drawing.PointF($cx, ($cy - $s * 0.8))))
                }
                $g.FillPolygon($row[2], $pts)
                $m = $row[1] * 8 / 1e6
                $txt = if ($m -ge 99) { '99' } elseif ($m -ge 10) { '{0:N0}' -f $m } else { '{0:N0}' -f [math]::Ceiling($m) }
                if ($m -lt 1 -and $m -gt 0) { $txt = '{0:N1}' -f $m; $txt = $txt.TrimStart('0') }
                $g.DrawString($txt, $f, $row[2], (New-Object Drawing.RectangleF($aw, ($y0 - 1), [float]($W - $aw + 1), ($half + 2))), $sfR)
            }
            $sfR.Dispose()
        }
        'unduh' {
            # Satu angka download besar + garis tipis upload di bawah
            $f = Get-FitFont $huruf '888' ([float]($W + 1)) ([float]($H * 0.80))
            $g.DrawString((Format-Short $d), $f, $bD, (New-Object Drawing.RectangleF(-2, -1, [float]($W + 4), [float]($H - 2))), $sf)
            $max = [math]::Max(125000, $d + $u)
            $uw = [float]([math]::Max(1, ($u / $max) * $W))
            $g.FillRectangle($bU, 0, [float]($H - 2), $uw, 2)
        }
        'grafik' {
            # Grafik area download 1 menit terakhir, dipadatkan ke lebar ikon
            $n = $histD.Length
            $max = [math]::Max(125000, ($histD | Measure-Object -Maximum).Maximum)
            $pts = New-Object 'System.Collections.Generic.List[System.Drawing.PointF]'
            $pts.Add((New-Object Drawing.PointF(0, [float]$H)))
            for ($x = 0; $x -lt $W; $x++) {
                $i = [int][math]::Floor(($x / ($W - 1)) * ($n - 1))
                $v = $histD[$i] / $max
                $pts.Add((New-Object Drawing.PointF([float]$x, [float]($H - 1 - $v * ($H - 2)))))
            }
            $pts.Add((New-Object Drawing.PointF([float]($W - 1), [float]$H)))
            $fill = New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(170, $cols[0]))
            $g.FillPolygon($fill, $pts.ToArray())
            $fill.Dispose()
        }
        default {
            # Dua angka bertumpuk: atas download, bawah upload
            $f = Get-FitFont $huruf '888' ([float]($W + 1)) ([float]($half + 2))
            $g.DrawString((Format-Short $d), $f, $bD, (New-Object Drawing.RectangleF(-2, -1, [float]($W + 4), ($half + 1))), $sf)
            $g.DrawString((Format-Short $u), $f, $bU, (New-Object Drawing.RectangleF(-2, ($half - 1), [float]($W + 4), ($half + 1))), $sf)
        }
    }
    $bD.Dispose(); $bU.Dispose(); $sf.Dispose(); $g.Dispose()
    return $bmp
}

function Set-TrayNumbers([double]$d, [double]$u) {
    $bmp = New-TrayBitmap $d $u $script:set.tlayout $script:set.thuruf $script:set.twarna $dn
    Set-TrayBitmap $bmp
    $bmp.Dispose()
}

# Mode bar: ikon tray cukup ikon panah statis untuk akses menu
function Set-TrayStatic {
    $bmp = New-Object Drawing.Bitmap($isz.Width, $isz.Height)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.TextRenderingHint = 'AntiAlias'
    $g.Clear([Drawing.Color]::Transparent)
    $f = New-Object Drawing.Font($iconFamily, [float]($isz.Height * 0.62), [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
    $g.DrawString($GLYPH_DN, $f, [Drawing.Brushes]::White, [float](-$isz.Width * 0.12), [float]($isz.Height * 0.12))
    $g.DrawString($GLYPH_UP, $f, [Drawing.Brushes]::White, [float]($isz.Width * 0.38), [float]($isz.Height * 0.12))
    Set-TrayBitmap $bmp
    $f.Dispose(); $g.Dispose(); $bmp.Dispose()
}
Set-TrayStatic

# ---------- Menu ----------
$menu = New-Object Windows.Forms.ContextMenuStrip
[void]$menu.Items.Add('Tampilkan / sembunyikan grafik', $null, { Switch-Graph })
[void]$menu.Items.Add('Posisi otomatis (di kiri tray)', $null, {
        $script:manualX = $null
        Remove-Item -LiteralPath $posFile -ErrorAction SilentlyContinue
        $bar.Left = Limit-X (Get-AutoX)
    })

# ---------- Jendela Pengaturan tampilan: pratinjau yang bisa diklik ----------
$SAMPLE_DN = 309.7e6 / 8      # contoh 309.7 Mbps (dalam byte/detik)
$SAMPLE_UP = 2.6e6 / 8        # contoh 2.6 Mbps
$tileBarH = $tbH - $topInset
$tileW = $barW + [int](28 * $S)
$tileH = $tileBarH + [int](34 * $S)
$tileGap = [int](12 * $S)
$colorAccent = [Drawing.Color]::FromArgb(0, 120, 215)
$colorTile = [Drawing.Color]::FromArgb(45, 45, 48)

$setWin = New-Object Windows.Forms.Form
$setWin.Text = 'NetSpeed - Pengaturan tampilan'
$setWin.FormBorderStyle = 'FixedToolWindow'
$setWin.StartPosition = 'CenterScreen'
$setWin.TopMost = $true
$setWin.ShowInTaskbar = $false
$setWin.AutoScaleMode = 'None'
$setWin.BackColor = [Drawing.Color]::FromArgb(32, 32, 32)
$setWin.ForeColor = [Drawing.Color]::White
$setWin.Font = New-Object Drawing.Font('Segoe UI', [float](12 * $S), [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
$setWin.Add_FormClosing({ param($s, $e) $e.Cancel = $true; $setWin.Hide() })
$script:tiles = @()

function Add-Heading([string]$text, [int]$y) {
    $l = New-Object Windows.Forms.Label
    $l.Text = $text; $l.AutoSize = $true
    $l.Font = New-Object Drawing.Font('Segoe UI', [float](14 * $S), [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
    $l.Location = New-Object Drawing.Point([int](16 * $S), $y)
    $setWin.Controls.Add($l)
}

function Add-Tile([string]$kind, [string]$val, [string]$caption, [int]$x, [int]$y) {
    $p = New-Object Windows.Forms.Panel
    $p.Location = New-Object Drawing.Point($x, $y)
    $p.Size = New-Object Drawing.Size($tileW, $tileH)
    $pb = New-Object Windows.Forms.PictureBox
    $pb.Size = New-Object Drawing.Size($barW, $tileBarH)
    $pb.Location = New-Object Drawing.Point([int](($tileW - $barW) / 2), [int](5 * $S))
    $lb = New-Object Windows.Forms.Label
    $lb.Text = $caption; $lb.AutoSize = $false; $lb.TextAlign = 'MiddleCenter'
    $lb.Size = New-Object Drawing.Size($tileW, [int](24 * $S))
    $lb.Location = New-Object Drawing.Point(0, ($tileBarH + [int](8 * $S)))
    $p.Controls.AddRange(@($pb, $lb))
    foreach ($c in @($p, $pb, $lb)) {
        $c.Tag = "$kind|$val"
        $c.Cursor = [Windows.Forms.Cursors]::Hand
        $c.Add_Click({ param($s, $e) Select-Option $s.Tag })
    }
    $setWin.Controls.Add($p)
    $script:tiles += [pscustomobject]@{ Kind = $kind; Val = $val; Panel = $p; Pic = $pb }
}

function Update-Tiles {
    foreach ($t in $script:tiles) {
        $gaya = if ($t.Kind -eq 'gaya') { $t.Val } else { $script:set.gaya }
        $ikon = if ($t.Kind -eq 'ikon') { $t.Val } else { $script:set.ikon }
        $old = $t.Pic.Image
        $t.Pic.Image = New-BarBitmap $barW $tileBarH $SAMPLE_DN $SAMPLE_UP $gaya $ikon $script:bg
        if ($old) { $old.Dispose() }
        $sel = if ($t.Kind -eq 'gaya') { $script:set.gaya -eq $t.Val } else { $script:set.ikon -eq $t.Val }
        $t.Panel.BackColor = if ($sel) { $colorAccent } else { $colorTile }
    }
}

function Select-Option([string]$tag) {
    $kind, $val = $tag -split '\|'
    if ($kind -eq 'gaya') { $script:set.gaya = $val } else { $script:set.ikon = $val; Set-IconFont }
    Save-Settings
    Update-Tiles
    Update-Bar $dn[$N - 1] $up[$N - 1]
}

# Tata letak: baris 1 = gaya (2 pilihan), baris 2 = ukuran panah (3 pilihan)
$x0 = [int](16 * $S)
$y = [int](12 * $S)
Add-Heading 'Gaya tampilan' $y
$y += [int](28 * $S)
Add-Tile 'gaya' 'menyatu' 'Menyatu dengan taskbar' $x0 $y
Add-Tile 'gaya' 'kotak' 'Kotak membulat' ($x0 + $tileW + $tileGap) $y
$y += $tileH + [int](18 * $S)
Add-Heading 'Ukuran ikon panah' $y
$y += [int](28 * $S)
$i = 0
foreach ($pair in @(@('kecil', 'Kecil'), @('sedang', 'Sedang'), @('besar', 'Besar'))) {
    Add-Tile 'ikon' $pair[0] $pair[1] ($x0 + $i * ($tileW + $tileGap)) $y
    $i++
}
$y += $tileH + [int](12 * $S)
$hint = New-Object Windows.Forms.Label
$hint.Text = 'Klik pilihan untuk menerapkan. Perubahan langsung tersimpan.'
$hint.AutoSize = $true
$hint.ForeColor = [Drawing.Color]::FromArgb(160, 160, 165)
$hint.Location = New-Object Drawing.Point($x0, $y)
$setWin.Controls.Add($hint)
$setWin.ClientSize = New-Object Drawing.Size(($x0 * 2 + 3 * $tileW + 2 * $tileGap), ($y + [int](30 * $S)))

# ---------- Jendela Pengaturan ikon tray: pratinjau yang bisa diklik ----------
$ZOOM = 4                                   # pratinjau diperbesar 4x supaya detail terlihat
$tPrevW = $isz.Width * $ZOOM; $tPrevH = $isz.Height * $ZOOM
$tTileW = [int][math]::Max($tPrevW + 24, 118 * $S); $tTileH = $tPrevH + [int](40 * $S)
$tGap = [int](10 * $S)
$demoHist = [double[]]::new($N)
for ($i = 0; $i -lt $N; $i++) { $demoHist[$i] = (20 + 18 * [math]::Sin($i / 6.0) + ($i % 7) * 2) * 1e6 / 8 }
$DEMO_DN = 45.2e6 / 8; $DEMO_UP = 3.1e6 / 8

$trayWin = New-Object Windows.Forms.Form
$trayWin.Text = 'NetSpeed - Pengaturan ikon tray'
$trayWin.FormBorderStyle = 'FixedToolWindow'
$trayWin.StartPosition = 'CenterScreen'
$trayWin.TopMost = $true
$trayWin.ShowInTaskbar = $false
$trayWin.AutoScaleMode = 'None'
$trayWin.BackColor = [Drawing.Color]::FromArgb(32, 32, 32)
$trayWin.ForeColor = [Drawing.Color]::White
$trayWin.Font = New-Object Drawing.Font('Segoe UI', [float](12 * $S), [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
$trayWin.Add_FormClosing({ param($s, $e) $e.Cancel = $true; $trayWin.Hide() })
$script:tTiles = @()

function Add-TrayHeading([string]$text, [int]$y) {
    $l = New-Object Windows.Forms.Label
    $l.Text = $text; $l.AutoSize = $true
    $l.Font = New-Object Drawing.Font('Segoe UI', [float](14 * $S), [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
    $l.Location = New-Object Drawing.Point([int](16 * $S), $y)
    $trayWin.Controls.Add($l)
}

function Add-TrayTile([string]$kind, [string]$val, [string]$caption, [int]$x, [int]$y) {
    $p = New-Object Windows.Forms.Panel
    $p.Location = New-Object Drawing.Point($x, $y)
    $p.Size = New-Object Drawing.Size($tTileW, $tTileH)
    $pb = New-Object Windows.Forms.PictureBox
    $pb.Size = New-Object Drawing.Size($tPrevW, $tPrevH)
    $pb.Location = New-Object Drawing.Point([int](($tTileW - $tPrevW) / 2), [int](6 * $S))
    $pb.BackColor = [Drawing.Color]::FromArgb(28, 28, 28)
    $lb = New-Object Windows.Forms.Label
    $lb.Text = $caption; $lb.AutoSize = $false; $lb.TextAlign = 'MiddleCenter'
    $lb.Size = New-Object Drawing.Size($tTileW, [int](26 * $S))
    $lb.Location = New-Object Drawing.Point(0, ($tPrevH + [int](10 * $S)))
    $p.Controls.AddRange(@($pb, $lb))
    foreach ($c in @($p, $pb, $lb)) {
        $c.Tag = "$kind|$val"
        $c.Cursor = [Windows.Forms.Cursors]::Hand
        $c.Add_Click({ param($s, $e) Select-TrayOption $s.Tag })
    }
    $trayWin.Controls.Add($p)
    $script:tTiles += [pscustomobject]@{ Kind = $kind; Val = $val; Panel = $p; Pic = $pb }
}

function Update-TrayTiles {
    foreach ($t in $script:tTiles) {
        $lay = if ($t.Kind -eq 'tlayout') { $t.Val } else { $script:set.tlayout }
        $hur = if ($t.Kind -eq 'thuruf') { $t.Val } else { $script:set.thuruf }
        $war = if ($t.Kind -eq 'twarna') { $t.Val } else { $script:set.twarna }
        $small = New-TrayBitmap $DEMO_DN $DEMO_UP $lay $hur $war $demoHist
        # Perbesar tanpa haluskan, supaya piksel asli ikon 16 px terlihat jujur
        $big = New-Object Drawing.Bitmap($tPrevW, $tPrevH)
        $g = [Drawing.Graphics]::FromImage($big)
        $g.Clear([Drawing.Color]::FromArgb(28, 28, 28))
        $g.InterpolationMode = 'NearestNeighbor'
        $g.PixelOffsetMode = 'Half'
        $g.DrawImage($small, 0, 0, $tPrevW, $tPrevH)
        $g.Dispose(); $small.Dispose()
        $old = $t.Pic.Image; $t.Pic.Image = $big; if ($old) { $old.Dispose() }
        $t.Panel.BackColor = if ($script:set[$t.Kind] -eq $t.Val) { $colorAccent } else { $colorTile }
    }
}

function Select-TrayOption([string]$tag) {
    $kind, $val = $tag -split '\|'
    $script:set[$kind] = $val
    Save-Settings
    Update-TrayTiles
    if ($script:set.mode -ne 'bar') { Set-TrayNumbers $dn[$N - 1] $up[$N - 1] }
}

$x0 = [int](16 * $S)
$y = [int](12 * $S)
$rows = @(
    @('tlayout', 'Tampilan ikon', $TRAY_LAYOUTS),
    @('thuruf', 'Huruf (tipografi)', [ordered]@{ pixel = $TRAY_FONTS.pixel[2]; bahnc = $TRAY_FONTS.bahnc[2]; segoe = $TRAY_FONTS.segoe[2]; consolas = $TRAY_FONTS.consolas[2]; tahoma = $TRAY_FONTS.tahoma[2] }),
    @('twarna', 'Warna', $TRAY_COLORS)
)
foreach ($row in $rows) {
    Add-TrayHeading $row[1] $y
    $y += [int](28 * $S)
    $i = 0
    foreach ($k in $row[2].Keys) {
        Add-TrayTile $row[0] $k $row[2][$k] ($x0 + $i * ($tTileW + $tGap)) $y
        $i++
    }
    $y += $tTileH + [int](16 * $S)
}
$tHint = New-Object Windows.Forms.Label
$tHint.Text = 'Pratinjau diperbesar 4x. Klik untuk menerapkan; ikon tray langsung berubah.'
$tHint.AutoSize = $true
$tHint.ForeColor = [Drawing.Color]::FromArgb(160, 160, 165)
$tHint.Location = New-Object Drawing.Point($x0, $y)
$trayWin.Controls.Add($tHint)
$maxCols = ($rows | ForEach-Object { $_[2].Count } | Measure-Object -Maximum).Maximum
$trayWin.ClientSize = New-Object Drawing.Size(($x0 * 2 + $maxCols * $tTileW + ($maxCols - 1) * $tGap), ($y + [int](30 * $S)))

[void]$menu.Items.Add('Pengaturan ikon tray (ikon && huruf)...', $null, { Update-TrayTiles; $trayWin.Show(); $trayWin.Activate() })

$miMode = New-Object Windows.Forms.ToolStripMenuItem('Tampilkan juga sebagai bar lebar di taskbar')
$miMode.Checked = ($script:set.mode -eq 'bar')
$miMode.Add_Click({
        if ($script:set.mode -eq 'bar') {
            $script:set.mode = 'tray'
            if ($script:barShown) { [void][NetSpeedNative]::ShowWindow($bar.Handle, 0); $script:barShown = $false }
            Set-TrayNumbers $dn[$N - 1] $up[$N - 1]
        }
        else {
            $script:set.mode = 'bar'
            Set-TrayStatic
        }
        $miMode.Checked = ($script:set.mode -eq 'bar')
        Save-Settings
    })
[void]$menu.Items.Add($miMode)
[void]$menu.Items.Add('Pengaturan tampilan bar...', $null, { Update-Tiles; $setWin.Show(); $setWin.Activate() })
[void]$menu.Items.Add((New-Object Windows.Forms.ToolStripSeparator))

function Stop-NetSpeed {
    $timer.Stop()
    $tray.Visible = $false
    $tray.Dispose()
    if ($script:hIcon -ne [IntPtr]::Zero) { [void][NetSpeedNative]::DestroyIcon($script:hIcon) }
    [Windows.Forms.Application]::Exit()
}
[void]$menu.Items.Add('Keluar', $null, { Stop-NetSpeed })
$tray.ContextMenuStrip = $menu
$canvas.ContextMenuStrip = $menu
$tray.Add_MouseClick({ param($s, $e) if ($e.Button -eq 'Left') { Switch-Graph } })

# ---------- Klik dan seret bar ----------
$script:drag = $false; $script:moved = $false; $script:downX = 0; $script:startLeft = 0
$canvas.Add_MouseDown({ param($s, $e)
        if ($e.Button -eq 'Left') {
            $script:drag = $true; $script:moved = $false
            $script:downX = [Windows.Forms.Cursor]::Position.X; $script:startLeft = $bar.Left
        } })
$canvas.Add_MouseMove({ param($s, $e)
        if ($script:drag) {
            $dx = [Windows.Forms.Cursor]::Position.X - $script:downX
            if ([math]::Abs($dx) -gt 3) { $script:moved = $true }
            if ($script:moved) { $bar.Left = Limit-X ($script:startLeft + $dx) }
        } })
$canvas.Add_MouseUp({ param($s, $e)
        if ($e.Button -eq 'Left') {
            $script:drag = $false
            if ($script:moved) {
                $script:manualX = $bar.Left
                try { Set-Content -Path $posFile -Value $bar.Left -ErrorAction Stop } catch {}
            }
            else { Switch-Graph }
        } })

# ---------- Pengukuran tiap 1 detik ----------
$sw = [Diagnostics.Stopwatch]::StartNew()
$script:prev = Get-Bytes
$script:prevT = 0.0
$script:tick = 0
$timer = New-Object Windows.Forms.Timer
$timer.Interval = 1000
$timer.Add_Tick({
        # Versi baru dijalankan: keluar dengan rapi supaya ikon tidak tertinggal
        if ($exitSignal.WaitOne(0)) { Stop-NetSpeed; return }
        $script:tick++
        $now = Get-Bytes
        $t = $sw.Elapsed.TotalSeconds
        $dt = $t - $script:prevT
        if ($dt -le 0) { return }
        $d = [math]::Max(0, ($now[0] - $script:prev[0]) / $dt)
        $u = [math]::Max(0, ($now[1] - $script:prev[1]) / $dt)
        $script:prev = $now; $script:prevT = $t
        [Array]::Copy($dn, 1, $dn, 0, $N - 1); $dn[$N - 1] = $d
        [Array]::Copy($up, 1, $up, 0, $N - 1); $up[$N - 1] = $u

        $tray.Text = "$ARROW_DN $(Format-Speed $d)   $ARROW_UP $(Format-Speed $u)"

        if ($script:set.mode -ne 'bar') {
            # Mode ikon tray asli: bar disembunyikan, angka digambar ke ikon tray
            if ($script:barShown) { [void][NetSpeedNative]::ShowWindow($bar.Handle, 0); $script:barShown = $false }
            Set-TrayNumbers $d $u
        }
        elseif (Test-Fullscreen) {
            if ($script:barShown) { [void][NetSpeedNative]::ShowWindow($bar.Handle, 0); $script:barShown = $false }
        }
        else {
            if (-not $script:barShown) { [void][NetSpeedNative]::ShowWindow($bar.Handle, 4); $script:barShown = $true }
            if ($null -eq $script:manualX -and -not $script:drag) {
                $ax = Limit-X (Get-AutoX)
                if ($ax -ne $bar.Left) { $bar.Left = $ax }
            }
            # Taskbar bisa menutupi bar saat diklik; naikkan lagi tanpa mencuri fokus
            [void][NetSpeedNative]::SetWindowPos($bar.Handle, [IntPtr](-1), 0, 0, 0, 0, 0x0013)
            if ($script:tick % 5 -eq 1) { Update-Background }
            Update-Bar $d $u
        }

        if ($form.Visible) {
            $lblDn.Text = "$ARROW_DN $(Format-Speed $d)"
            $lblUp.Text = "$ARROW_UP $(Format-Speed $u)"
            Update-Graph
        }
    })

$tray.Text = 'NetSpeed: mengukur...'
$tray.Visible = $true       # ikon tray selalu ada: tampilan utama di mode tray, akses menu di mode bar
Update-Background
Update-Bar 0 0
if ($script:set.mode -eq 'bar') {
    $bar.Show()
    $script:barShown = $true
}
else {
    Set-TrayNumbers 0 0
    $script:barShown = $false
}
if ($Pengaturan) { Update-TrayTiles; $trayWin.Show() }
$timer.Start()
[Windows.Forms.Application]::Run()
$mutex.ReleaseMutex()
