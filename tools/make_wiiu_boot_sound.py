#!/usr/bin/env python3
"""Build a Wii U boot sound (bootSound.btsnd) from a WAV.

BTSND is always 48 kHz, stereo, 16-bit big-endian PCM:
  0x00 u32be type        (0 = no loop, 2 = loop)
  0x04 u32be loop_start  (sample index)
  0x08 PCM16BE stereo samples

The input can be any PCM16 WAV; it is resampled to 48 kHz, duplicated to
stereo and written non-looping (with short fades).

Usage: make_wiiu_boot_sound.py [input.wav] [bootSound.btsnd]
"""
import os
import struct
import sys


def read_wav(path):
    d = open(path, "rb").read()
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


def convert(wav_path, out_path):
    rate, samples = read_wav(wav_path)
    samples = resample_linear(samples, rate, 48000)
    fade = min(96, len(samples) // 8)
    for i in range(fade):
        samples[i] = int(samples[i] * i / fade)
        samples[-1 - i] = int(samples[-1 - i] * i / fade)
    pcm = bytearray()
    for s in samples:
        b = struct.pack(">hh", s, s)  # left = right
        pcm += b
    # type 0 (no loop), loop_start 0
    with open(out_path, "wb") as f:
        f.write(struct.pack(">II", 0, 0))
        f.write(pcm)
    print("wrote %s: %d samples (%.2f s), %d bytes"
          % (out_path, len(samples), len(samples) / 48000.0, len(pcm) + 8))


def main():
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    wav = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "resources", "audio.wav")
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(here, "resources", "wup", "bootSound.btsnd")
    convert(wav, out)


if __name__ == "__main__":
    main()
