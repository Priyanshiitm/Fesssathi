#!/usr/bin/env python3
"""Make a FeeSaathi Pro activation code for a customer.

Usage:
  python3 tools/keygen.py FSAB12CD 1        -> valid for 1 month
  python3 tools/keygen.py FSAB12CD 12       -> valid for 12 months
  python3 tools/keygen.py FSAB12CD life     -> lifetime

The code stays valid until the END of the month it names. "1" means: until the end of the
month one month from today (so a customer who pays on 4 Dec gets Pro until 31 Jan).
SECRET must match kProSecret in lib/core/config.dart.
"""
import datetime
import hashlib
import hmac
import sys

SECRET = "28edab2a0186603c571e6dfba036055b"


def sig(shop: str, yymm: str) -> str:
    return hmac.new(SECRET.encode(), f"{shop}|{yymm}".encode(), hashlib.sha256).hexdigest()[:8].upper()


def main() -> None:
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(1)
    shop = sys.argv[1].strip().upper()
    term = sys.argv[2].strip().lower()
    if term in ("life", "lifetime"):
        yymm = "9912"
    else:
        months = int(term)
        t = datetime.date.today()
        total = t.month - 1 + months
        y, m = t.year + total // 12, total % 12 + 1
        yymm = f"{y % 100:02d}{m:02d}"
    code = f"{yymm}-{sig(shop, yymm)}"
    print(f"Shop ID : {shop}")
    print(f"Valid to: end of {yymm[2:]}/20{yymm[:2]}" if yymm != "9912" else "Valid to: lifetime")
    print(f"Code    : {code}")
    print()
    print("Message to send:")
    print(f"Namaste! Aapka FeeSaathi Pro code: {code}\nApp > Settings > FeeSaathi Pro > Activation code mein daalein. Dhanyavaad!")


if __name__ == "__main__":
    main()
