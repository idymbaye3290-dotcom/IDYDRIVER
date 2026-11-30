"""Ajoute la permission INTERNET au manifeste Android (absente en release par défaut)."""
import sys

path = "android/app/src/main/AndroidManifest.xml"
try:
    with open(path, encoding="utf-8") as f:
        s = f.read()
except FileNotFoundError:
    print("AndroidManifest.xml introuvable : étape ignorée")
    sys.exit(0)

if "android.permission.INTERNET" in s:
    print("Permission INTERNET déjà présente")
    sys.exit(0)

start = s.index("<manifest")
end = s.index(">", start) + 1
s = s[:end] + '\n    <uses-permission android:name="android.permission.INTERNET"/>' + s[end:]
with open(path, "w", encoding="utf-8") as f:
    f.write(s)
print("Permission INTERNET ajoutée")
