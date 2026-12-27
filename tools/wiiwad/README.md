# wiiwad - build resources/wii/bannerapp.bin

Small .NET 8 tool using WadPakk's libWiiSharp to regenerate the Wii
channel BannerApp blob (IMET/U8 with icon.tpl, banner.tpl, sound.bin)
from PNG art, so the channel shows the DELTASHIT icon/banner on the Wii
Menu instead of the template's placeholder.

Prereqs:
  git clone https://github.com/davi-x86/WadPakk  (for libWiiSharp.dll + Resources/base.wad)
  .NET 8 SDK

Usage (from tools/wiiwad):
  dotnet run -- <base.wad> <template_hbc.wad> <icon.png> <banner.png> <dol> <out.wad> DELT DELTASHIT

The resulting WAD's content 0 (decrypted) is the BannerApp blob to commit
as resources/wii/bannerapp.bin; the workflow's tools/make_wad.py embeds it
as content 0 of DELTASHIT.wad (content 1 = the DOL).
