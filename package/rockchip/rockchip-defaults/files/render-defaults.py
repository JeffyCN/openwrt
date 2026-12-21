#!/usr/bin/env python3
"""Render rockchip-defaults UCI scripts from OpenWrt .config values."""

import argparse
import hashlib
import os
import re
import secrets
import shutil
import sys

B64_CHARS = "./0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"


def _b64_24bit(b2, b1, b0, n):
    v = (b2 << 16) | (b1 << 8) | b0
    out = []
    for _ in range(n):
        out.append(B64_CHARS[v & 0x3F])
        v >>= 6
    return "".join(out)


def sha512_crypt(password, salt=None, rounds=5000):
    """Standard Ulrich Drepper SHA-512 crypt ($6$) without external tools."""
    if salt is None:
        epoch = os.environ.get("SOURCE_DATE_EPOCH", "").strip()
        if epoch:
            seed = hashlib.sha256(f"{epoch}:{password}".encode("utf-8")).digest()
            salt = "".join(B64_CHARS[b & 0x3F] for b in seed[:16])
        else:
            salt = "".join(secrets.choice(B64_CHARS) for _ in range(16))
    salt_b = salt[:16].encode("ascii")
    pw_b = password.encode("utf-8")
    pw_len = len(pw_b)

    alt = hashlib.sha512(pw_b + salt_b + pw_b).digest()
    ctx = hashlib.sha512(pw_b + salt_b)
    ctx.update(alt * (pw_len // 64) + alt[: pw_len % 64])

    cnt = pw_len
    while cnt > 0:
        ctx.update(alt if (cnt & 1) else pw_b)
        cnt >>= 1
    digest = ctx.digest()

    dp = hashlib.sha512()
    for _ in range(pw_len):
        dp.update(pw_b)
    dp_d = dp.digest()
    p_seq = dp_d * (pw_len // 64) + dp_d[: pw_len % 64]

    ds = hashlib.sha512()
    for _ in range(16 + digest[0]):
        ds.update(salt_b)
    ds_d = ds.digest()
    s_seq = ds_d[: len(salt_b)]

    c = digest
    for i in range(rounds):
        r = hashlib.sha512()
        r.update(p_seq if (i & 1) else c)
        if i % 3:
            r.update(s_seq)
        if i % 7:
            r.update(p_seq)
        r.update(c if (i & 1) else p_seq)
        c = r.digest()

    order = (
        (0, 21, 42), (22, 43, 1), (44, 2, 23), (3, 24, 45),
        (25, 46, 4), (47, 5, 26), (6, 27, 48), (28, 49, 7),
        (50, 8, 29), (9, 30, 51), (31, 52, 10), (53, 11, 32),
        (12, 33, 54), (34, 55, 13), (56, 14, 35), (15, 36, 57),
        (37, 58, 16), (59, 17, 38), (18, 39, 60), (40, 61, 19),
        (62, 20, 41),
    )
    encoded = (
        "".join(_b64_24bit(c[b2], c[b1], c[b0], 4) for b2, b1, b0 in order)
        + _b64_24bit(0, 0, c[63], 2)
    )
    return f"$6${salt_b.decode('ascii')}${encoded}"


def parse_dotconfig(path):
    """Parse Kconfig .config verbatim without Make '$' expansion."""
    cfg = {}
    with open(path, "r", encoding="utf-8") as fh:
        for raw in fh:
            line = raw.rstrip("\r\n")
            if not line or line.startswith("#"):
                continue
            key, sep, val = line.partition("=")
            if not sep:
                continue
            if len(val) >= 2 and val[0] == '"' and val[-1] == '"':
                val = val[1:-1].replace('\\"', '"').replace("\\\\", "\\")
            cfg[key] = val
    return cfg


def sh_sq_escape(val):
    """Escape a value for placement inside POSIX single quotes."""
    return val.replace("'", "'\"'\"'")


def hash_password(pw):
    """Hash plaintext password to SHA-512 crypt, or keep pre-hashed $... verbatim."""
    if not pw:
        return ""
    if pw.startswith("$"):
        if "'" in pw or "\n" in pw or "\r" in pw or "\\" in pw:
            sys.exit("ERROR: pre-hashed CONFIG_ROCKCHIP_ROOT_PASSWORD contains invalid characters")
        return pw
    return sha512_crypt(pw)


def render_file(src, dst, mapping, mode=0o755):
    with open(src, "r", encoding="utf-8") as fh:
        text = fh.read()
    for key, val in mapping.items():
        text = text.replace(f"@@{key}@@", sh_sq_escape(val))
    leftover = re.findall(r"@@[A-Z0-9_]+@@", text)
    if leftover:
        sys.exit(f"ERROR: unsubstituted template placeholders in {src}: {leftover}")
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(dst, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)
    os.chmod(dst, mode)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--config", required=True)
    ap.add_argument("--templates", required=True)
    ap.add_argument("--dest", required=True)
    args = ap.parse_args()

    cfg = parse_dotconfig(args.config)
    uci_dir = os.path.join(args.dest, "etc", "uci-defaults")

    hostname = cfg.get("CONFIG_ROCKCHIP_HOSTNAME", "rockchip")
    timezone = cfg.get("CONFIG_ROCKCHIP_TIMEZONE", "UTC")
    root_pw = cfg.get("CONFIG_ROCKCHIP_ROOT_PASSWORD", "")
    pw_hash = hash_password(root_pw)

    if hostname or timezone or pw_hash:
        render_file(
            os.path.join(args.templates, "99-rockchip-system.in"),
            os.path.join(uci_dir, "99-rockchip-system"),
            {
                "HOSTNAME": hostname,
                "TIMEZONE": timezone,
                "ROOT_PW_HASH": pw_hash,
            },
            mode=0o700,
        )

    if cfg.get("CONFIG_ROCKCHIP_DROPBEAR_CONFIG") == "y":
        port = cfg.get("CONFIG_ROCKCHIP_DROPBEAR_PORT", "22")
        if not re.fullmatch(r"[0-9]+", port) or not (1 <= int(port) <= 65535):
            sys.exit(f"ERROR: invalid CONFIG_ROCKCHIP_DROPBEAR_PORT={port!r}")
        render_file(
            os.path.join(args.templates, "99-rockchip-dropbear.in"),
            os.path.join(uci_dir, "99-rockchip-dropbear"),
            {
                "PORT": port,
                "PW_AUTH": "on" if cfg.get("CONFIG_ROCKCHIP_DROPBEAR_PASSWORD_AUTH") == "y" else "off",
                "ROOT_PW_AUTH": "on" if cfg.get("CONFIG_ROCKCHIP_DROPBEAR_ROOT_PASSWORD_AUTH") == "y" else "off",
                "IFACE": cfg.get("CONFIG_ROCKCHIP_DROPBEAR_INTERFACE", ""),
            },
        )

    if cfg.get("CONFIG_ROCKCHIP_NETWORK_ADAPTIVE") == "y":
        cfg_dir = os.path.join(args.dest, "etc", "config")
        os.makedirs(cfg_dir, exist_ok=True)
        net_dst = os.path.join(cfg_dir, "network")
        shutil.copyfile(os.path.join(args.templates, "network.conf"), net_dst)
        os.chmod(net_dst, 0o644)

        render_file(
            os.path.join(args.templates, "99-rockchip-network.in"),
            os.path.join(uci_dir, "99-rockchip-network"),
            {
                "PROTO": cfg.get("CONFIG_ROCKCHIP_NETWORK_PROTO", "dhcp"),
                "PERSIST_RANDOM_MAC": "1" if cfg.get("CONFIG_ROCKCHIP_NETWORK_PERSIST_RANDOM_MAC") == "y" else "0",
                "FORCE_LINK": "1" if cfg.get("CONFIG_ROCKCHIP_NETWORK_FORCE_LINK") == "y" else "0",
            },
        )


if __name__ == "__main__":
    main()
