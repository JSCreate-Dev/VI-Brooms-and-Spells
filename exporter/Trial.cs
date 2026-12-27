// Added for the Hogwarts Legacy spell trial. Only in this copy.
//   trial <list> <outdir>   lines: tex|anim|mesh|json|raw <game path without extension (raw: with)> <subfolder>
// tex: PNG with alpha + .json with the texture settings; float/16-bit formats also as .npy (unclipped)
using System.Runtime.InteropServices;
using System.Text;
using CUE4Parse.FileProvider;
using CUE4Parse.UE4.Assets.Exports;
using CUE4Parse.UE4.Assets.Exports.Animation;
using CUE4Parse.UE4.Assets.Exports.SkeletalMesh;
using CUE4Parse.UE4.Assets.Exports.StaticMesh;
using CUE4Parse.UE4.Assets.Exports.Texture;
using CUE4Parse_Conversion;
using CUE4Parse_Conversion.Options;
using CUE4Parse_Conversion.Textures;
using Newtonsoft.Json;

namespace FortniteExport;

static class Trial
{
    public static int Run(DefaultFileProvider p, string list, string outdir)
    {
        int ok = 0, bad = 0;
        foreach (var l in File.ReadAllLines(list).Select(x => x.Split('\t')).Where(x => x.Length == 3))
        {
            var dir = Path.Combine(outdir, l[2]); Directory.CreateDirectory(dir);
            var name = l[1].Split('/').Last();
            try
            {
                switch (l[0])
                {
                    case "raw": File.WriteAllBytes(Path.Combine(dir, name), p.SaveAsset(l[1])); break;
                    case "json": File.WriteAllText(Path.Combine(dir, name + ".json"), Program.ExportsJson(p, l[1])); break;
                    case "tex": Texture(p.LoadPackage(l[1]).GetExports().OfType<UTexture>().First(), dir, name); break;
                    case "anim": Session(p.LoadPackage(l[1]).GetExports().OfType<UAnimSequence>().First(), dir, "psa"); break;
                    case "mesh": Session(p.LoadPackage(l[1]).GetExports().First(e => e is UStaticMesh or USkeletalMesh), dir, "psk"); break;
                    default: throw new Exception("unknown kind " + l[0]);
                }
                ok++; Console.WriteLine($"ok\t{l[0]}\t{l[1]}");
            }
            catch (Exception e) { bad++; Console.WriteLine($"FAILED\t{l[0]}\t{l[1]}\t{e.GetType().Name}: {e.Message}"); }
        }
        Console.WriteLine($"{ok} ok, {bad} failed"); return bad == 0 ? 0 : 3;
    }

    static void Session(UObject o, string dir, string ext)
    {
        var tmp = Path.Combine(Path.GetTempPath(), "hlspell_trial_" + Environment.ProcessId + "_" + Guid.NewGuid().ToString("N"));
        try
        {
            var s = new ExportSession(); s.Add(o);
            s.RunAsync(tmp, new ExportOptions(EMeshFormat.ActorX, exportMaterials: false, textureFormat: ETextureFormat.Png, socketFormat: ESocketFormat.None)).GetAwaiter().GetResult();
            var files = Directory.Exists(tmp) ? Directory.GetFiles(tmp, "*", SearchOption.AllDirectories).Where(f => Path.GetExtension(f).StartsWith("." + ext)).ToList() : [];
            if (files.Count == 0) throw new Exception("exporter wrote no ." + ext + " file");
            foreach (var f in files) File.Copy(f, Path.Combine(dir, Path.GetFileName(f)), true);
        }
        finally { if (Directory.Exists(tmp)) Directory.Delete(tmp, true); }
    }

    static void Texture(UTexture t, string dir, string name)
    {
        var o = new ExportOptions(EMeshFormat.ActorX, textureFormat: ETextureFormat.Png, exportHdrTexturesAsHdr: false);
        var c = t.Decode(o) ?? throw new Exception("no mip data");
        File.WriteAllBytes(Path.Combine(dir, name + ".png"), c.Encode(o, out _));
        var info = PixelFormatUtils.PixelFormats[c.PixelFormat];
        string? type = c.PixelFormat switch
        {
            EPixelFormat.PF_FloatRGBA or EPixelFormat.PF_FloatRGB or EPixelFormat.PF_R16F or EPixelFormat.PF_G16R16F => "<f2",
            EPixelFormat.PF_R32_FLOAT or EPixelFormat.PF_R32G32B32F or EPixelFormat.PF_A32B32G32R32F or EPixelFormat.PF_G32R32F => "<f4",
            EPixelFormat.PF_G16 or EPixelFormat.PF_G16R16 or EPixelFormat.PF_A16B16G16R16 => "<u2",
            _ => null
        };
        if (type != null)
        {
            using var w = new BinaryWriter(File.Create(Path.Combine(dir, name + ".npy")));
            var n = info.BlockBytes / (type[2] - '0');
            var h = $"{{'descr': '{type}', 'fortran_order': False, 'shape': ({c.Height}, {c.Width}, {n}), }}"; h = h.PadRight(117) + "\n";
            w.Write(new byte[] { 0x93, (byte)'N', (byte)'U', (byte)'M', (byte)'P', (byte)'Y', 1, 0 }); w.Write((ushort)h.Length); w.Write(Encoding.ASCII.GetBytes(h));
            w.Write(c.Data, 0, c.Width * c.Height * info.BlockBytes);
        }
        string? dds = null;
        if (t.Format == EPixelFormat.PF_BC6H) // the decoder clips this format to 8 bits: keep the original blocks as DDS (DX10, BC6H_UF16)
        {
            var mip = t.GetFirstMip()!; var bytes = mip.BulkData!.Data!; dds = name + ".dds";
            using var d = new BinaryWriter(File.Create(Path.Combine(dir, dds)));
            d.Write(Encoding.ASCII.GetBytes("DDS ")); d.Write(124); d.Write(0x81007); d.Write(mip.SizeY); d.Write(mip.SizeX); d.Write(bytes.Length); d.Write(0); d.Write(1); d.Write(new byte[44]);
            d.Write(32); d.Write(4); d.Write(Encoding.ASCII.GetBytes("DX10")); d.Write(new byte[20]); d.Write(0x1000); d.Write(new byte[16]);
            d.Write(95); d.Write(3); d.Write(0); d.Write(1); d.Write(0); d.Write(bytes);
        }
        File.WriteAllText(Path.Combine(dir, name + ".texture.json"), JsonConvert.SerializeObject(new { source = t.GetPathName(), width = c.Width, height = c.Height, stored = t.Format.ToString(), decoded = c.PixelFormat.ToString(), unclipped = type != null ? name + ".npy" : dds, properties = t.Properties.Select(x => new { name = x.Name.Text, value = x.Tag?.GenericValue?.ToString() }) }, Formatting.Indented));
    }
}
