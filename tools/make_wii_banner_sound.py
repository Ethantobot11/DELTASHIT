#!/usr/bin/env python3
"""Build the Wii channel banner sound (BNS) from a WAV and patch it into
resources/wii/bannerapp.bin (IMET + U8 archive with meta/{banner,icon,sound}.bin).

BNS is the Wii banner sound format (DSP-ADPCM, mono, 32 kHz by default).
The WAV can be any PCM16 mono/stereo file; it is resampled to 32 kHz mono.

Usage:
  make_wii_banner_sound.py [input] [bannerapp.bin] [--seconds 1.5] [--start 0]

`input` can be a PCM16 WAV or any audio file ffmpeg understands (e.g. an
.ogg song). The clip is trimmed to 1.5 s by default because the Wii Menu
banner sound buffer is small; pass --seconds 0 to keep the whole clip.
"""
import hashlib
import os
import struct
import sys

# ------------------------------------------------------------------ WAV ----
def read_wav(path):
    d = open(path, "rb").read()
    if d[:4] != b"RIFF":
        # Not a WAV (e.g. .ogg song): let ffmpeg decode it to 16-bit PCM WAV.
        import shutil
        import subprocess
        import tempfile
        ffmpeg = shutil.which("ffmpeg")
        if not ffmpeg:
            raise SystemExit("%s: not a WAV and ffmpeg was not found on PATH" % path)
        tmp = os.path.join(tempfile.gettempdir(), "bootsound_%d.wav" % os.getpid())
        subprocess.check_call([ffmpeg, "-y", "-loglevel", "error", "-i", path,
                               "-ac", "1", "-ar", "32000", "-c:a", "pcm_s16le", tmp])
        try:
            return read_wav(tmp)
        finally:
            os.remove(tmp)
    if d[:4] != b"RIFF" or d[8:12] != b"WAVE":
        raise SystemExit("%s: not a RIFF WAVE file" % path)
    pos = 12
    fmt = None
    data = None
    while pos + 8 <= len(d):
        cid = d[pos:pos + 4]
        size = struct.unpack_from("<I", d, pos + 4)[0]
        body = d[pos + 8:pos + 8 + size]
        if cid == b"fmt ":
            fmt = struct.unpack_from("<HHIIHH", body, 0)
        elif cid == b"data":
            data = body
        pos += 8 + size + (size & 1)
    if fmt is None or data is None:
        raise SystemExit("%s: missing fmt/data chunk" % path)
    tag, channels, rate, _, _, bits = fmt
    if tag != 1 or bits != 16:
        raise SystemExit("%s: expected 16-bit PCM WAV (tag=%d bits=%d)" % (path, tag, bits))
    n = len(data) // (2 * channels)
    vals = struct.unpack_from("<%dh" % (n * channels), data, 0)
    if channels == 1:
        mono = list(vals)
    else:
        mono = [int((vals[i * channels] + vals[i * channels + 1]) / 2) for i in range(n)]
    return rate, mono


def resample_linear(samples, src_rate, dst_rate):
    if src_rate == dst_rate:
        return list(samples)
    n = len(samples)
    out_n = int(round(n * dst_rate / src_rate))
    out = []
    for i in range(out_n):
        x = i * src_rate / dst_rate
        i0 = int(x)
        frac = x - i0
        s0 = samples[i0] if i0 < n else 0
        s1 = samples[i0 + 1] if i0 + 1 < n else s0
        out.append(int(round(s0 + (s1 - s0) * frac)))
    return out


# ------------------------------------------------------------------ BNS ----
ADPCM_COEFS = [(0, 0), (2048, 0), (0, 2048), (1024, 1024), (4096, -2048),
               (3584, -1536), (3072, -1024), (4608, -2560)]


def adpcm(samples):
    """DSP-ADPCM, 14 samples per 8-byte frame, best of 8 predictors."""
    out = bytearray()
    h1 = h2 = 0
    for f in range(0, len(samples), 14):
        block = samples[f:f + 14] + [0] * (14 - len(samples[f:f + 14]))
        best = None
        for p, (c1, c2) in enumerate(ADPCM_COEFS):
            for scale in range(12):
                a, b = h1, h2
                nibbles, err = [], 0
                for s in block:
                    pred = (c1 * a + c2 * b + 1024) >> 11
                    n = int(round((s - pred) / (1 << scale)))
                    n = max(-8, min(7, n))
                    v = max(-32768, min(32767, pred + (n << scale)))
                    err += (v - s) ** 2
                    nibbles.append(n & 15)
                    a, b = v, a
                if best is None or err < best[0]:
                    best = (err, p, scale, nibbles, a, b)
                if err == 0:
                    break
        _, p, scale, nibbles, h1, h2 = best
        out.append((p << 4) | scale)
        for k in range(0, 14, 2):
            out.append((nibbles[k] << 4) | nibbles[k + 1])
    return bytes(out)


def bns(rate, samples):
    data = adpcm(samples)
    coefs = b"".join(struct.pack(">hh", *c) for c in ADPCM_COEFS)
    info = struct.pack(">BBBBHHIIII", 0, 0, 1, 0, rate, 0, 0, len(samples), 0x18, 0)
    info += struct.pack(">I", 0x1C)                   # channel table
    info += struct.pack(">III", 0, 0x28, 0)           # channel 0: data, ADPCM state
    info += coefs + struct.pack(">HHhhHhhH", 0, data[0], 0, 0, 0, 0, 0, 0)
    info = b"INFO" + struct.pack(">I", 8 + len(info)) + info
    info += bytes(-len(info) % 0x20)
    info = info[:4] + struct.pack(">I", len(info)) + info[8:]
    body = b"DATA" + struct.pack(">I", 8 + len(data)) + data
    body += bytes(-len(body) % 0x20)
    size = 0x20 + len(info) + len(body)
    head = b"BNS " + struct.pack(">IIHHIIII", 0xFEFF0100, size, 0x20, 2, 0x20, len(info),
                                 0x20 + len(info), len(body))
    return head + info + body


def imd5(payload):
    return b"IMD5" + struct.pack(">I", len(payload)) + bytes(8) + hashlib.md5(payload).digest() + payload


# ------------------------------------------------------------------- U8 ----
def u8(tree):
    """tree: {name: bytes or {name: ...}}, packed depth first, names sorted."""
    nodes, names, blobs = [], bytearray(b"\0"), []

    def walk(d, parent):
        for name in sorted(d, key=str.lower):
            v = d[name]
            name_off = len(names)
            names.extend(name.encode("ascii") + b"\0")
            if isinstance(v, dict):
                index = len(nodes)
                nodes.append([1, name_off, parent, 0])
                walk(v, index)
                nodes[index][3] = len(nodes)
            else:
                nodes.append([0, name_off, len(blobs), len(v)])
                blobs.append(v)

    nodes.append([1, 0, 0, 0])
    walk(tree, 0)
    nodes[0][3] = len(nodes)
    header_size = 12 * len(nodes) + len(names)
    data_at = (0x20 + header_size + 0x1F) & ~0x1F
    out, data = bytearray(), bytearray()
    for kind, name_off, a, size in nodes:
        if kind == 0:
            blob_at = data_at + len(data)
            data += blobs[a] + bytes(-len(blobs[a]) % 0x40)
            a = blob_at
        out += struct.pack(">II", (kind << 24) | name_off, a) + struct.pack(">I", size)
    head = struct.pack(">IIII", 0x55AA382D, 0x20, header_size, data_at) + bytes(16)
    body = head + out + names
    return bytes(body + bytes(data_at - len(body)) + data)


def extract_u8_files(data, root_off, base):
    # root node's size field is the total node count (including the root)
    t, doff, count = struct.unpack_from(">III", data, base + root_off)
    files = {}
    str_base = base + root_off + count * 12
    for i in range(1, count):
        t, doff, sz = struct.unpack_from(">III", data, base + root_off + i * 12)
        if t & 0x01000000:
            continue
        name_off = t & 0xffffff
        end = data.index(b"\0", str_base + name_off)
        name = data[str_base + name_off:end].decode("ascii")
        files[name] = data[base + doff:base + doff + sz]
    return files


# The Wii Menu's banner sound buffer only accepts a small sound (a 3 s clip
# at 32 kHz ADPCM is 55 KB and makes the channel fail to boot in Dolphin).
# Keep the BNS under 32 KB by default: 1.5 s = 48000 samples -> ~27.5 KB.
MAX_SECONDS = 1.5


def patch_bannerapp(bannerapp_path, wav_path, start=0.0, seconds=MAX_SECONDS):
    rate, samples = read_wav(wav_path)
    samples = resample_linear(samples, rate, 32000)
    start_n = max(0, int(round(start * 32000)))
    samples = samples[start_n:]
    if seconds and seconds > 0:
        samples = samples[:int(round(seconds * 32000))]
    # fade in (10 ms) and out (150 ms) so the cut/end does not click
    fade_in = min(320, len(samples) // 8)
    fade_out = min(4800, len(samples) // 3)
    for i in range(fade_in):
        samples[i] = int(samples[i] * i / fade_in)
    for i in range(fade_out):
        samples[-1 - i] = int(samples[-1 - i] * i / fade_out)
    sound = bns(32000, samples)

    d = bytearray(open(bannerapp_path, "rb").read())
    if d[0x80:0x84] != b"IMET":
        raise SystemExit("%s: missing IMET header at 0x80" % bannerapp_path)
    u8_off = d.find(b"\x55\xaa\x38\x2d", 0x100)
    if u8_off < 0:
        raise SystemExit("%s: missing U8 archive" % bannerapp_path)
    root_off = struct.unpack_from(">I", d, u8_off + 4)[0]
    files = extract_u8_files(d, root_off, u8_off)
    if "banner.bin" not in files or "icon.bin" not in files:
        raise SystemExit("%s: U8 missing banner.bin/icon.bin" % bannerapp_path)
    files["sound.bin"] = imd5(sound)
    new_u8 = u8({"meta": files})

    out = bytearray(d[:u8_off])
    # IMET uncompressed sizes: icon at 0x8C, banner at 0x90, sound at 0x94
    struct.pack_into(">I", out, 0x94, len(sound))
    out[0x630:0x640] = bytes(16)
    out[0x630:0x640] = hashlib.md5(bytes(out[0x40:0x640])).digest()
    out += new_u8
    open(bannerapp_path, "wb").write(out)
    print("patched %s: sound %d samples (%d Hz, %d bytes), bannerapp %d bytes"
          % (bannerapp_path, len(samples), 32000, len(sound), len(out)))


def main():
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    args = sys.argv[1:]
    start = 0.0
    seconds = MAX_SECONDS
    pos = []
    i = 0
    while i < len(args):
        if args[i] == "--seconds":
            seconds = float(args[i + 1]); i += 2
        elif args[i] == "--start":
            start = float(args[i + 1]); i += 2
        else:
            pos.append(args[i]); i += 1
    wav = pos[0] if len(pos) > 0 else os.path.join(here, "resources", "audio.wav")
    bannerapp = pos[1] if len(pos) > 1 else os.path.join(here, "resources", "wii", "bannerapp.bin")
    patch_bannerapp(bannerapp, wav, start, seconds)


if __name__ == "__main__":
    main()
