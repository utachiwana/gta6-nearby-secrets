# Turns the frames of tests/menu.sh into pictures: frames.ps1 <menu.txt> <output folder>
param([string]$List, [string]$Out)
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging; using System.Drawing.Drawing2D; using System.IO; using System.Globalization;
public static class Frames {
  public static void Make(string list, string outDir, string root) {
    var pics = new Dictionary<string, Bitmap>(); Bitmap b = null; Graphics g = null; string name = null; const int W = 1920, H = 1080;
    Action save = () => { if (b != null) { g.Dispose(); b.Save(Path.Combine(outDir, name + ".png"), ImageFormat.Png); b.Dispose(); } };
    foreach (var line in File.ReadAllLines(list)) {
      if (line.StartsWith("@")) { save(); name = line.Substring(1); b = new Bitmap(W, H); g = Graphics.FromImage(b); g.Clear(Color.FromArgb(40, 60, 70)); g.InterpolationMode = InterpolationMode.HighQualityBilinear; g.PixelOffsetMode = PixelOffsetMode.HighQuality; }
      else if (line.StartsWith("S ")) {
        var p = line.Split(' '); Bitmap s; if (!pics.TryGetValue(p[1], out s)) { s = new Bitmap(Path.Combine(root, "scripts", p[1])); pics[p[1]] = s; }
        var v = new float[13]; for (int i = 0; i < 13; i++) v[i] = float.Parse(p[i + 2], CultureInfo.InvariantCulture);
        var m = new ColorMatrix(); m.Matrix00 = v[5] / 255; m.Matrix11 = v[6] / 255; m.Matrix22 = v[7] / 255; m.Matrix33 = v[8] / 255; var a = new ImageAttributes(); a.SetColorMatrix(m); a.SetWrapMode(WrapMode.TileFlipXY);
        float w = v[2] * W, h = v[3] * H, x = v[0] * W - w / 2, y = v[1] * H - h / 2; if (w <= 0 || h <= 0) continue;
        var st = g.Save(); if (v[4] != 0) { g.TranslateTransform(v[0] * W, v[1] * H); g.RotateTransform(v[4]); g.TranslateTransform(-v[0] * W, -v[1] * H); }
        g.DrawImage(s, new[]{ new PointF(x, y), new PointF(x + w, y), new PointF(x, y + h) }, new RectangleF(v[9] * s.Width, v[10] * s.Height, (v[11] - v[9]) * s.Width, (v[12] - v[10]) * s.Height), GraphicsUnit.Pixel, a); g.Restore(st);
      }
    }
    save();
  }
}
'@
[Frames]::Make((Resolve-Path $List).Path, (Resolve-Path $Out).Path, (Resolve-Path (Join-Path $PSScriptRoot '..')).Path)
