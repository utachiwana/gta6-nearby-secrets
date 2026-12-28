# Draws the letters of the menu's Russian (and Latin) words: scripts/lib/nearby_secrets/letters.png and letters.luau, in the
# form of the UI kit's own atlas (see VISE's scripts/make-ui-kit-atlas.py). 2048x1024 is the most the game takes.
#   powershell -ExecutionPolicy Bypass -File tools/font.ps1 <Roboto-Medium.ttf> <output folder>
param([string]$Ttf, [string]$Out)
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging; using System.IO; using System.Runtime.InteropServices; using System.Text;
public static class Letters {
  [StructLayout(LayoutKind.Sequential)] struct ABC { public int A; public uint B; public int C; }
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] struct TM { public int Height, Ascent, Descent, Internal, External, Ave, Max, Weight, Overhang, AX, AY; public char F, L, D, B; public byte I, U, S, P, CS; }
  [StructLayout(LayoutKind.Sequential)] struct BMI { public uint Size; public int W, H; public ushort Planes, Bits; public uint Comp, Img; public int X, Y; public uint Used, Imp; }
  [DllImport("gdi32", CharSet=CharSet.Unicode)] static extern int AddFontResourceExW(string f, uint fl, IntPtr r);
  [DllImport("gdi32", CharSet=CharSet.Unicode)] static extern IntPtr CreateFontW(int h, int w, int e, int o, int wt, uint i, uint u, uint s, uint cs, uint op, uint cp, uint q, uint pf, string face);
  [DllImport("gdi32")] static extern IntPtr CreateCompatibleDC(IntPtr h);
  [DllImport("gdi32")] static extern IntPtr SelectObject(IntPtr h, IntPtr o);
  [DllImport("gdi32")] static extern IntPtr CreateDIBSection(IntPtr h, ref BMI b, uint u, out IntPtr bits, IntPtr s, uint off);
  [DllImport("gdi32", CharSet=CharSet.Unicode)] static extern bool TextOutW(IntPtr h, int x, int y, string s, int n);
  [DllImport("gdi32", CharSet=CharSet.Unicode)] static extern bool GetTextMetricsW(IntPtr h, out TM t);
  [DllImport("gdi32", CharSet=CharSet.Unicode)] static extern bool GetCharABCWidthsW(IntPtr h, uint a, uint b, out ABC x);
  [DllImport("gdi32", CharSet=CharSet.Unicode)] static extern int GetTextFaceW(IntPtr h, int n, StringBuilder s);
  [DllImport("gdi32")] static extern uint SetTextColor(IntPtr h, uint c);
  [DllImport("gdi32")] static extern int SetBkMode(IntPtr h, int m);
  [DllImport("gdi32")] static extern bool GdiFlush();
  public static string Make(string ttf, string dir) {
    const int W = 2048, H = 1024, P = 2;
    if (AddFontResourceExW(ttf, 0x10, IntPtr.Zero) == 0) throw new Exception("could not load the font");
    var chars = new List<int>(); for (int c = 32; c < 127; c++) chars.Add(c);
    for (int c = 0x410; c < 0x450; c++) chars.Add(c);
    foreach (int c in new[]{0x401, 0x451, 0xAB, 0xBB, 0x2116, 0x2026, 0xD7}) chars.Add(c);
    var px = new byte[W * H * 4]; int x = 0, y = 0, row = 0;
    var lua = new StringBuilder("--!strict\n-- Made by tools/font.ps1, do not edit by hand. Letters of Roboto Medium (Apache License 2.0), Latin and Russian.\n-- glyphs: code, x, y, w, h, xoff, advance (pixels at the font's size).\nreturn {\n    file = \"lib/nearby_secrets/letters.png\",\n    name = \"nearby_secrets_letters\",\n    width = 2048,\n    height = 1024,\n    fonts = {\n");
    var faces = new[]{ Tuple.Create("plain",30,400,1.0), Tuple.Create("bold",30,700,1.0), Tuple.Create("condensed",30,700,0.78), Tuple.Create("heavy",30,900,0.78), Tuple.Create("plain",60,400,1.0), Tuple.Create("condensed",60,700,0.78) };
    foreach (var f in faces) {
      IntPtr dc = CreateCompatibleDC(IntPtr.Zero); TM t; int width = 0;
      if (f.Item4 != 1.0) { SelectObject(dc, CreateFontW(-f.Item2,0,0,0,f.Item3,0,0,0,1,0,0,4,0,"Roboto Medium")); GetTextMetricsW(dc, out t); width = (int)Math.Round(t.Ave * f.Item4); }
      SelectObject(dc, CreateFontW(-f.Item2,width,0,0,f.Item3,0,0,0,1,0,0,4,0,"Roboto Medium"));
      var got = new StringBuilder(64); GetTextFaceW(dc, 64, got); if (got.ToString() != "Roboto Medium") throw new Exception("GDI picked " + got);
      GetTextMetricsW(dc, out t); int ch = t.Height + 2 * P;
      var b = new BMI { Size = 40, W = 256, H = -ch, Planes = 1, Bits = 32 }; IntPtr bits; SelectObject(dc, CreateDIBSection(dc, ref b, 0, out bits, IntPtr.Zero, 0));
      SetTextColor(dc, 0xFFFFFF); SetBkMode(dc, 1); var g = new StringBuilder(); int n = 0, top = 0, bottom = 0;
      if (x > 0) { x = 0; y += row + 1; row = 0; }
      foreach (int c in chars) {
        ABC a; if (!GetCharABCWidthsW(dc, (uint)c, (uint)c, out a)) continue;
        int gw = (c == 32 ? 1 : (int)a.B) + 2 * P; Marshal.Copy(new byte[256 * ch * 4], 0, bits, 256 * ch * 4);
        TextOutW(dc, P - a.A, P, ((char)c).ToString(), 1); GdiFlush(); var cell = new byte[256 * ch * 4]; Marshal.Copy(bits, cell, 0, cell.Length);
        if (x + gw > W) { x = 0; y += row + 1; row = 0; }
        if (y + ch > H) throw new Exception("the letters do not fit: " + f.Item1 + f.Item2);
        for (int j = 0; j < ch; j++) for (int i = 0; i < gw; i++) { int s = (j * 256 + i) * 4, d = ((y + j) * W + x + i) * 4; px[d] = px[d+1] = px[d+2] = 255; px[d+3] = Math.Max(cell[s], Math.Max(cell[s+1], cell[s+2])); }
        if (c == 'H') { top = -1; for (int j = 0; j < ch; j++) for (int i = 0; i < gw; i++) if (px[((y+j)*W+x+i)*4+3] >= 128) { if (top < 0) top = j; bottom = j; } }
        g.Append(n % 4 == 0 ? "            " : " ").Append(string.Join(", ", new[]{ c, x, y, gw, ch, a.A - P, a.A + (int)a.B + a.C })).Append(","); if (++n % 4 == 0) g.Append("\n");
        x += gw + 1; row = Math.Max(row, ch);
      }
      if (n % 4 != 0) g.Append("\n");
      lua.AppendFormat("        {{ face = \"{0}\", size = {1}, line = {2}, ascent = {3}, descent = {4}, pad = 2, cap_top = {5}, cap = {6}, glyphs = {{\n{7}        }} }},\n", f.Item1, f.Item2, t.Height + t.External, t.Ascent, t.Descent, top, bottom - top + 1, g);
    }
    lua.Append("    },\n}\n");
    for (int i = 0; i < px.Length; i += 4) { px[i] = px[i+1] = px[i+2] = 255; }
    var bmp = new Bitmap(W, H, PixelFormat.Format32bppArgb); var l = bmp.LockBits(new Rectangle(0,0,W,H), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb); Marshal.Copy(px, 0, l.Scan0, px.Length); bmp.UnlockBits(l);
    bmp.Save(Path.Combine(dir, "letters.png"), ImageFormat.Png); File.WriteAllText(Path.Combine(dir, "letters.luau"), lua.ToString(), new UTF8Encoding(false));
    return "rows used " + (y + row) + " of " + H;
  }
}
'@
[Letters]::Make((Resolve-Path $Ttf).Path, (Resolve-Path $Out).Path)
