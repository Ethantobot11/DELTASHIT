using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using libWiiSharp;

class Program
{
    static Bitmap ComposePng(string path, int targetW, int targetH)
    {
        var bmp = new Bitmap(targetW, targetH, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(bmp))
        {
            g.Clear(Color.Black);
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            using (var src = new Bitmap(path))
            {
                float scale = Math.Min((float)targetW / src.Width, (float)targetH / src.Height);
                int w = (int)(src.Width * scale), h = (int)(src.Height * scale);
                int x = (targetW - w) / 2, y = (targetH - h) / 2;
                g.DrawImage(src, x, y, w, h);
            }
        }
        return bmp;
    }

    static U8 BuildU8WithTpl(byte[] nodeData, string tplNodeName, byte[] tplBytes)
    {
        U8 u8 = U8.Load(nodeData);
        int idx = -1;
        for (int i = 0; i < u8.NumOfNodes; i++)
            if (u8.StringTable[i] == tplNodeName) { idx = i; break; }
        if (idx < 0) throw new Exception("TPL node not found: " + tplNodeName);
        u8.ReplaceFile(idx, tplBytes);
        return u8;
    }

    static void Main(string[] args)
    {
        string baseWad = args[0];        // simple channel base (banner/icon template)
        string wadTemplate = args[1];    // channel WAD template (cert/ticket/structure)
        string iconPng = args[2];        // resources/icon.png (heart)
        string bannerPng = args[3];      // resources/banner.png
        string dolPath = args[4];
        string outWad = args[5];
        string titleId4 = args.Length > 6 ? args[6] : "DELT";
        string channelName = args.Length > 7 ? args[7] : "DELTASHIT";

        // ---- 1. Build the custom banner/icon TPLs ----
        Console.WriteLine("[*] Base WAD     : " + baseWad);
        WAD baseW = WAD.Load(baseWad);
        U8 baseBannerApp = baseW.BannerApp;
        if (baseBannerApp == null) throw new Exception("base.wad has no BannerApp");

        // find icon.bin / banner.bin nodes and their tpl sizes
        byte[] bannerNodesBytes = null, iconNodesBytes = null;
        for (int i = 0; i < baseBannerApp.NumOfNodes; i++)
        {
            string n = baseBannerApp.StringTable[i];
            if (n == "banner.bin") bannerNodesBytes = baseBannerApp.Data[i];
            if (n == "icon.bin") iconNodesBytes = baseBannerApp.Data[i];
        }
        if (bannerNodesBytes == null || iconNodesBytes == null) throw new Exception("base BannerApp missing banner.bin/icon.bin");

        U8 bannerU8 = U8.Load(bannerNodesBytes);
        U8 iconU8 = U8.Load(iconNodesBytes);
        Size bannerSize = GetTplSize(bannerU8, "banner.tpl");
        Size iconSize = GetTplSize(iconU8, "icon.tpl");
        Console.WriteLine("[*] Banner TPL   : " + bannerSize.Width + "x" + bannerSize.Height);
        Console.WriteLine("[*] Icon TPL     : " + iconSize.Width + "x" + iconSize.Height);

        using (Bitmap iconBmp = ComposePng(iconPng, iconSize.Width, iconSize.Height))
        using (Bitmap bannerBmp = ComposePng(bannerPng, bannerSize.Width, bannerSize.Height))
        {
            TPL iconTpl = TPL.FromImage(iconBmp, TPL_TextureFormat.RGB5A3, TPL_PaletteFormat.None);
            TPL bannerTpl = TPL.FromImage(bannerBmp, TPL_TextureFormat.RGB5A3, TPL_PaletteFormat.None);
            Console.WriteLine("[*] New icon TPL bytes   : " + iconTpl.ToByteArray().Length);
            Console.WriteLine("[*] New banner TPL bytes : " + bannerTpl.ToByteArray().Length);

            U8 newBannerU8 = BuildU8WithTpl(bannerNodesBytes, "banner.tpl", bannerTpl.ToByteArray());
            U8 newIconU8 = BuildU8WithTpl(iconNodesBytes, "icon.tpl", iconTpl.ToByteArray());

            // ---- 2. Replace inside the base BannerApp ----
            for (int i = 0; i < baseBannerApp.NumOfNodes; i++)
            {
                string n = baseBannerApp.StringTable[i];
                if (n == "banner.bin") baseBannerApp.ReplaceFile(i, newBannerU8.ToByteArray());
                if (n == "icon.bin") baseBannerApp.ReplaceFile(i, newIconU8.ToByteArray());
            }
        }

        // ---- 3. Build final WAD from the template ----
        Console.WriteLine("[*] Template WAD : " + wadTemplate);
        WAD wad = WAD.Load(wadTemplate);
        wad.BannerApp = baseBannerApp;

        byte[] dol = File.ReadAllBytes(dolPath);
        wad.RemoveAllContents();
        wad.AddContent(dol, 1, 1, libWiiSharp.ContentType.Normal);
        wad.BootIndex = 1;

        wad.ChangeTitleID(LowerTitleID.Channel, titleId4.ToUpper());
        string[] titles = new string[8];
        for (int i = 0; i < 8; i++) titles[i] = channelName;
        wad.ChangeChannelTitles(titles);
        wad.ChangeStartupIOS(58);

        wad.FakeSign = true;
        wad.Save(outWad);
        Console.WriteLine("[OK] wrote " + outWad + " (" + new FileInfo(outWad).Length + " bytes), title 00010001" + titleId4.ToUpper() + ", contents=" + wad.NumOfContents + " boot=" + wad.BootIndex);
    }

    static Size GetTplSize(U8 u8, string name)
    {
        for (int i = 0; i < u8.NumOfNodes; i++)
            if (u8.StringTable[i] == name)
            {
                TPL tpl = TPL.Load(u8.Data[i]);
                return tpl.GetTextureSize(0);
            }
        throw new Exception("TPL not found: " + name);
    }
}
