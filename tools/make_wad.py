#!/usr/bin/env python3
"""
make_wad.py - build a Nintendo Wii homebrew WAD from a .dol.

Uses an existing homebrew WAD as a template (its certificate chain and
ticket stay untouched), swaps in the new .dol as content 0, and trucha
re-signs the TMD. Pure Python - no OpenSSL required.

Usage:
  make_wad.py template.wad input.dol output.wad [title_id_hex8]

The default title id is the template's; an 8-hex-digit override (e.g.
0001000144454C54) updates the ticket + TMD title ids and re-signs both.

The retail common key is used to derive the content key from the ticket,
exactly like the Wii's ES does, so Dolphin / a real Wii decrypt the
content correctly.
"""
import hashlib
import struct
import sys

COMMON_KEY = bytes.fromhex("ebe42a225e8593e448d9c5457381aaf7")  # retail Wii common key
SIG_BODY_OFF = 0x140  # sig_type 0x00010001 -> body starts at 0x140

# ---------------- AES-128 ----------------
SBOX = [0x63,0x7c,0x77,0x7b,0xf2,0x6b,0x6f,0xc5,0x30,0x01,0x67,0x2b,0xfe,0xd7,0xab,0x76,
0xca,0x82,0xc9,0x7d,0xfa,0x59,0x47,0xf0,0xad,0xd4,0xa2,0xaf,0x9c,0xa4,0x72,0xc0,
0xb7,0xfd,0x93,0x26,0x36,0x3f,0xf7,0xcc,0x34,0xa5,0xe5,0xf1,0x71,0xd8,0x31,0x15,
0x04,0xc7,0x23,0xc3,0x18,0x96,0x05,0x9a,0x07,0x12,0x80,0xe2,0xeb,0x27,0xb2,0x75,
0x09,0x83,0x2c,0x1a,0x1b,0x6e,0x5a,0xa0,0x52,0x3b,0xd6,0xb3,0x29,0xe3,0x2f,0x84,
0x53,0xd1,0x00,0xed,0x20,0xfc,0xb1,0x5b,0x6a,0xcb,0xbe,0x39,0x4a,0x4c,0x58,0xcf,
0xd0,0xef,0xaa,0xfb,0x43,0x4d,0x33,0x85,0x45,0xf9,0x02,0x7f,0x50,0x3c,0x9f,0xa8,
0x51,0xa3,0x40,0x8f,0x92,0x9d,0x38,0xf5,0xbc,0xb6,0xda,0x21,0x10,0xff,0xf3,0xd2,
0xcd,0x0c,0x13,0xec,0x5f,0x97,0x44,0x17,0xc4,0xa7,0x7e,0x3d,0x64,0x5d,0x19,0x73,
0x60,0x81,0x4f,0xdc,0x22,0x2a,0x90,0x88,0x46,0xee,0xb8,0x14,0xde,0x5e,0x0b,0xdb,
0xe0,0x32,0x3a,0x0a,0x49,0x06,0x24,0x5c,0xc2,0xd3,0xac,0x62,0x91,0x95,0xe4,0x79,
0xe7,0xc8,0x37,0x6d,0x8d,0xd5,0x4e,0xa9,0x6c,0x56,0xf4,0xea,0x65,0x7a,0xae,0x08,
0xba,0x78,0x25,0x2e,0x1c,0xa6,0xb4,0xc6,0xe8,0xdd,0x74,0x1f,0x4b,0xbd,0x8b,0x8a,
0x70,0x3e,0xb5,0x66,0x48,0x03,0xf6,0x0e,0x61,0x35,0x57,0xb9,0x86,0xc1,0x1d,0x9e,
0xe1,0xf8,0x98,0x11,0x69,0xd9,0x8e,0x94,0x9b,0x1e,0x87,0xe9,0xce,0x55,0x28,0xdf,
0x8c,0xa1,0x89,0x0d,0xbf,0xe6,0x42,0x68,0x41,0x99,0x2d,0x0f,0xb0,0x54,0xbb,0x16]

INV_SBOX = [0] * 256
for _i, _v in enumerate(SBOX):
    INV_SBOX[_v] = _i

def _xtime(a):
    a <<= 1
    if a & 0x100:
        a ^= 0x11b
    return a & 0xff

def _mul(a, b):
    p = 0
    for _ in range(8):
        if b & 1:
            p ^= a
        hi = a & 0x80
        a = (a << 1) & 0xff
        if hi:
            a ^= 0x1b
        b >>= 1
    return p

def _expand(key):
    nk = len(key) // 4
    words = [list(key[4*i:4*i+4]) for i in range(nk)]
    for i in range(nk, 4 * 11):
        temp = words[i-1][:]
        if i % nk == 0:
            temp = temp[1:] + temp[:1]
            temp = [SBOX[b] for b in temp]
            temp[0] ^= [0x01, 0x02, 0x04, 0x08, 0x10, 0x20, 0x40, 0x80, 0x1b, 0x36][i // nk - 1]
        elif nk > 6 and i % nk == 4:
            temp = [SBOX[b] for b in temp]
        words.append([words[i-nk][j] ^ temp[j] for j in range(4)])
    return words

def _state_to_bytes(s):
    out = bytearray(16)
    for c in range(4):
        for r in range(4):
            out[4*c + r] = s[r][c]
    return bytes(out)

def _bytes_to_state(b):
    # AES state is indexed [row][col], input block is column-major.
    return [[b[4*c + r] for c in range(4)] for r in range(4)]

def _add_round_key(s, w, r):
    for c in range(4):
        for rr in range(4):
            s[rr][c] ^= w[4*r + c][rr]

def _encrypt_block(w, b):
    s = _bytes_to_state(b)
    _add_round_key(s, w, 0)
    for rnd in range(1, 10):
        for rr in range(4):
            for c in range(4):
                s[rr][c] = SBOX[s[rr][c]]
        for rr in range(1, 4):
            s[rr] = s[rr][rr:] + s[rr][:rr]
        for c in range(4):
            a = [s[rr][c] for rr in range(4)]
            s[0][c] = _xtime(a[0]) ^ (_xtime(a[1]) ^ a[1]) ^ a[2] ^ a[3]
            s[1][c] = a[0] ^ _xtime(a[1]) ^ (_xtime(a[2]) ^ a[2]) ^ a[3]
            s[2][c] = a[0] ^ a[1] ^ _xtime(a[2]) ^ (_xtime(a[3]) ^ a[3])
            s[3][c] = (_xtime(a[0]) ^ a[0]) ^ a[1] ^ a[2] ^ _xtime(a[3])
        _add_round_key(s, w, rnd)
    for rr in range(4):
        for c in range(4):
            s[rr][c] = SBOX[s[rr][c]]
    for rr in range(1, 4):
        s[rr] = s[rr][rr:] + s[rr][:rr]
    _add_round_key(s, w, 10)
    return _state_to_bytes(s)

def _decrypt_block(w, b):
    s = _bytes_to_state(b)
    _add_round_key(s, w, 10)
    for rnd in range(9, 0, -1):
        for rr in range(1, 4):
            s[rr] = s[rr][-rr:] + s[rr][:-rr]
        for rr in range(4):
            for c in range(4):
                s[rr][c] = INV_SBOX[s[rr][c]]
        _add_round_key(s, w, rnd)
        for c in range(4):
            a = [s[rr][c] for rr in range(4)]
            s[0][c] = _mul(a[0], 14) ^ _mul(a[1], 11) ^ _mul(a[2], 13) ^ _mul(a[3], 9)
            s[1][c] = _mul(a[0], 9) ^ _mul(a[1], 14) ^ _mul(a[2], 11) ^ _mul(a[3], 13)
            s[2][c] = _mul(a[0], 13) ^ _mul(a[1], 9) ^ _mul(a[2], 14) ^ _mul(a[3], 11)
            s[3][c] = _mul(a[0], 11) ^ _mul(a[1], 13) ^ _mul(a[2], 9) ^ _mul(a[3], 14)
    for rr in range(1, 4):
        s[rr] = s[rr][-rr:] + s[rr][:-rr]
    for rr in range(4):
        for c in range(4):
            s[rr][c] = INV_SBOX[s[rr][c]]
    _add_round_key(s, w, 0)
    return _state_to_bytes(s)

def aes_cbc(key, iv, data, decrypt):
    # Prefer the fast `cryptography` package; fall back to pure Python AES.
    try:
        from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
        algo = algorithms.AES(key)
        cipher = Cipher(algo, modes.CBC(iv))
        ctx = cipher.decryptor() if decrypt else cipher.encryptor()
        return ctx.update(data) + ctx.finalize()
    except Exception:
        pass
    w = _expand(key)
    out = bytearray()
    prev = iv
    for i in range(0, len(data), 16):
        block = data[i:i+16]
        if decrypt:
            plain = _decrypt_block(w, block)
            out += bytes(a ^ b for a, b in zip(plain, prev))
            prev = block
        else:
            xored = bytes(a ^ b for a, b in zip(block, prev))
            enc = _encrypt_block(w, xored)
            out += enc
            prev = enc
    return bytes(out)

# ---------------- WAD helpers ----------------
def round_up(n, a):
    return (n + a - 1) // a * a

def read_wad_sections(path):
    d = open(path, "rb").read()
    h = d[:0x40]
    cert_len = struct.unpack_from(">I", h, 8)[0]
    tik_len = struct.unpack_from(">I", h, 0x10)[0]
    tmd_len = struct.unpack_from(">I", h, 0x14)[0]
    app_len = struct.unpack_from(">I", h, 0x18)[0]
    trailer_len = struct.unpack_from(">I", h, 0x1C)[0]
    o = 0x40
    cert = d[o:o + round_up(cert_len, 0x40)]; o += len(cert)
    tik = d[o:o + round_up(tik_len, 0x40)]; o += len(tik)
    tmd = d[o:o + round_up(tmd_len, 0x40)]; o += len(tmd)
    app = d[o:o + round_up(app_len, 0x40)]; o += len(app)
    trailer = d[o:o + round_up(trailer_len, 0x40)]
    return {"header": h, "cert": cert, "tik": tik, "tmd": tmd,
            "app": app[:app_len], "trailer": trailer, "sizes": (cert_len, tik_len, tmd_len, app_len, trailer_len)}

def trucha_sign(data, nonce_off, nonce_width):
    """Zero the RSA sig and brute-force a nonce so SHA1(body) starts 0x00."""
    out = bytearray(data)
    out[0x004:0x104] = b"\x00" * 0x100
    n = 0
    while True:
        out[nonce_off:nonce_off + nonce_width] = n.to_bytes(nonce_width, "big")
        if hashlib.sha1(bytes(out[SIG_BODY_OFF:])).digest()[0] == 0:
            break
        n += 1
        if n > 0xFFFFFF:
            raise SystemExit("trucha sign failed (no nonce found)")
    return bytes(out), n

def main():
    if len(sys.argv) not in (4, 5, 6):
        raise SystemExit("usage: make_wad.py template.wad input.dol output.wad [title_id_hex8] [bannerapp.bin]")
    tpl_path, dol_path, out_path = sys.argv[1], sys.argv[2], sys.argv[3]
    new_title = bytes.fromhex(sys.argv[4]) if len(sys.argv) >= 5 and sys.argv[4] else None
    bannerapp_path = sys.argv[5] if len(sys.argv) == 6 else None

    dol = open(dol_path, "rb").read()
    w = read_wad_sections(tpl_path)
    cert_len, tik_len, tmd_len, app_len, trailer_len = w["sizes"]
    cert = w["cert"]
    # Trim the rounded section buffers back to their real (header) lengths so
    # trucha signing hashes the exact body the Wii ES sees.
    tik = bytearray(w["tik"][:tik_len])
    tmd = bytearray(w["tmd"][:tmd_len])

    title_id = bytes(tik[0x1DC:0x1E4])
    if new_title:
        title_id = new_title
        tik[0x1DC:0x1E4] = title_id

    # Derive the content key the same way the Wii ES does:
    # AES-128-CBC decrypt of the ticket title-key field with the retail
    # common key, iv = title id + zeros.
    iv = title_id + b"\x00" * 8
    content_key = aes_cbc(COMMON_KEY, iv, bytes(tik[0x1BF:0x1CF]), decrypt=True)

    # Contents: with a BannerApp blob -> index 0 = banner (IMET), index 1 =
    # DOL (boot index 1), like a normal Wii channel. Without it -> single
    # content index 0 = DOL.
    if bannerapp_path:
        contents = [(0, open(bannerapp_path, "rb").read()), (1, dol)]
        boot_index = 1
    else:
        contents = [(0, dol)]
        boot_index = 0

    # ---- Build a fresh TMD with one record per content ----
    # Copy the template header (0x000..0x1E4) then override the fields
    # that differ. TMD layout (WiiBrew): header ends at 0x1E4, then each
    # content metadata record is 0x24 bytes:
    #   0x00 u32 content ID, 0x04 u16 index, 0x06 u16 type,
    #   0x08 u64 size, 0x10 20-byte SHA1 hash.
    # The content ID must match the record (ES_AddContentStart looks the
    # content up by it) - two records with the same ID make ES check the
    # wrong hash and return -4100.
    base = bytearray(tmd[0x000:0x1E4])
    base[0x004:0x104] = b"\x00" * 0x100          # signature (trucha signs below)
    base[0x18C:0x194] = title_id                  # title id
    base[0x1DE:0x1E0] = struct.pack(">H", len(contents))  # num contents
    base[0x1E0:0x1E2] = struct.pack(">H", boot_index)      # boot index
    base += b"\x00" * (36 * len(contents))
    for i, (idx, data) in enumerate(contents):
        rec = 0x1E4 + i * 36
        base[rec + 0x00:rec + 0x04] = struct.pack(">I", idx)      # content ID
        base[rec + 0x04:rec + 0x06] = struct.pack(">H", idx)      # index
        base[rec + 0x06:rec + 0x08] = struct.pack(">H", 0x0001)   # type
        base[rec + 0x08:rec + 0x10] = struct.pack(">Q", len(data))
        base[rec + 0x10:rec + 0x24] = hashlib.sha1(data).digest()  # 20-byte SHA1

    tmd_nb = len(base)          # 0x1E4 + 36 * len(contents)
    tmd_out, n1 = trucha_sign(base, 0x01D4, 4)
    print("TMD trucha-signed (%d iterations), %d content(s)" % (n1, len(contents)))

    # ---- Re-sign ticket only if the title id changed ----
    tik_out = bytes(tik)
    if new_title:
        tik_out, n2 = trucha_sign(tik_out, 0x01F1, 2)
        print("Ticket trucha-signed (%d iterations)" % n2)
    else:
        print("Ticket kept from template (title id unchanged)")

    # ---- Encrypt each content with its index as the AES-CBC IV ----
    app = bytearray()
    for idx, data in contents:
        padded = data + b"\x00" * (round_up(len(data), 0x10) - len(data))
        c_iv = struct.pack(">H", idx) + b"\x00" * 14
        enc = aes_cbc(content_key, c_iv, padded, decrypt=False)
        app += enc + b"\x00" * (round_up(len(enc), 0x40) - len(enc))
    app_nb = len(app)

    # ---- Pack ----
    def sec(data, nb):
        return data + b"\x00" * (round_up(len(data), 0x40) - len(data))

    cert_f = sec(cert, 0)
    tik_f = sec(tik_out, 0)
    tmd_f = sec(tmd_out, 0)
    trailer_f = sec(w["trailer"], 0)
    app_b = bytes(app)

    header = bytearray(0x40)
    struct.pack_into(">I", header, 0x00, 0x20)
    struct.pack_into(">I", header, 0x04, 0x49730000)
    struct.pack_into(">I", header, 0x08, len(cert))
    struct.pack_into(">I", header, 0x10, len(tik_out))
    struct.pack_into(">I", header, 0x14, tmd_nb)
    struct.pack_into(">I", header, 0x18, app_nb)
    struct.pack_into(">I", header, 0x1C, len(w["trailer"]))

    with open(out_path, "wb") as f:
        f.write(header)
        f.write(cert_f)
        f.write(tik_f)
        f.write(tmd_f)
        f.write(app_b)
        f.write(trailer_f)
    print("wrote %s (%d bytes), title id %s, content key %s"
          % (out_path, len(header) + len(cert_f) + len(tik_f) + len(tmd_f) + len(app_b) + len(trailer_f),
             title_id.hex(), content_key.hex()))

if __name__ == "__main__":
    main()
