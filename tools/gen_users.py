#!/usr/bin/env python3
"""polat0001 … polat9999 kullanıcı/şifre listesini (Excel) üretir.

Şifreler SEED_SECRET'tan deterministik türetilir (api/_lib/core.js ile aynı algoritma):
    HMAC-SHA256(SEED_SECRET, kullanıcı adı) -> ilk 10 bayt -> 32 harflik alfabe.
Kullanım:  SEED_SECRET=... python3 tools/gen_users.py çıktı.xlsx
SEED_SECRET ve çıktı dosyası ASLA depoya konmaz.
"""
import hashlib
import hmac
import os
import sys

from openpyxl import Workbook
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter

ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"


def password(secret: str, username: str) -> str:
    mac = hmac.new(secret.encode(), username.encode(), hashlib.sha256).digest()
    return "".join(ALPHABET[b % 32] for b in mac[:10])


def main() -> None:
    secret = os.environ.get("SEED_SECRET")
    if not secret or len(secret) < 20:
        sys.exit("SEED_SECRET ortam değişkeni (en az 20 karakter) gerekli.")
    out = sys.argv[1] if len(sys.argv) > 1 else "polat_kullanicilar.xlsx"

    wb = Workbook()
    ws = wb.active
    ws.title = "Kullanıcılar"
    ws.append(["Sıra", "Kullanıcı adı", "Şifre", "İsim Soyisim", "Not"])
    seen = set()
    for i in range(1, 10000):
        u = f"polat{i:04d}"
        p = password(secret, u)
        assert p not in seen, "şifre çakışması"
        seen.add(p)
        ws.append([i, u, f"{p[:5]}-{p[5:]}", "", ""])

    head = PatternFill("solid", fgColor="1A1C2B")
    for c in ws[1]:
        c.font = Font(bold=True, color="F9A800")
        c.fill = head
        c.alignment = Alignment(horizontal="center")
    for col, w in zip("ABCDE", (8, 16, 18, 32, 32)):
        ws.column_dimensions[col].width = w
    for row in ws.iter_rows(min_row=2, min_col=2, max_col=3):
        for c in row:
            c.font = Font(name="Consolas")
    ws.freeze_panes = "A2"
    ws.auto_filter.ref = f"A1:E{ws.max_row}"

    info = wb.create_sheet("Açıklama")
    for line in (
        "POLAT R&D kullanıcı listesi",
        "İsim Soyisim sütununu kendiniz doldurun; uygulama bu sütunu okumaz.",
        "Yönetici ekranında şifre sıfırladığınızda/değiştirdiğinizde yeni şifre burada güncellenmez; yeni şifreyi buraya elle yazın.",
        "Şifreler büyük/küçük harf ve tireden bağımsızdır (3P7HR-UL9BB = 3p7hrul9bb).",
        "Bu dosyayı kimseyle paylaşmayın.",
    ):
        info.append([line])
    info.column_dimensions["A"].width = 110
    wb.save(out)
    print(f"{out}: {len(seen)} kullanıcı, {len(seen)} benzersiz şifre")


if __name__ == "__main__":
    main()
