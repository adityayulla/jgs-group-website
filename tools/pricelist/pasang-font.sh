#!/usr/bin/env bash
# Pasang Arial & Georgia di runner GitHub Actions (Ubuntu).
#
# Dulu lewat paket ttf-mscorefonts-installer. Paket itu mengunduh dari satu
# alamat SourceForge tanpa cadangan; 2 Jan 2027 alamat itu mengarah ke mirror
# yang mati dan seluruh build pricelist ikut gagal. Di sini tiap file dicoba ke
# beberapa mirror dan dicocokkan sidik jarinya (SHA-256).
#
# Pakai: pasang-font.sh <folder-simpan>   (folder ini yang di-cache workflow)
set -euo pipefail

SIMPAN="${1:?folder simpan belum diisi}"
MIRROR=(
  "https://master.dl.sourceforge.net/project/corefonts/the%20fonts/final"
  "https://altushost-swe.dl.sourceforge.net/project/corefonts/the%20fonts/final"
  "https://downloads.sourceforge.net/corefonts"
)

cocok() { [ -f "$1" ] && echo "$2  $1" | shasum -a 256 -c - >/dev/null 2>&1; }

ambil() {
  local nama="$1" sidik="$2" tujuan="$SIMPAN/$1" putaran m
  if cocok "$tujuan" "$sidik"; then echo "$nama: sudah ada"; return 0; fi
  for putaran in 1 2; do
    for m in "${MIRROR[@]}"; do
      if curl -fsSL --connect-timeout 8 --max-time 40 -o "$tujuan.tmp" "$m/$nama" \
        && cocok "$tujuan.tmp" "$sidik"; then
        mv "$tujuan.tmp" "$tujuan"
        echo "$nama: terunduh dari $m"
        return 0
      fi
      echo "$nama: gagal dari $m (putaran $putaran)" >&2
    done
  done
  rm -f "$tujuan.tmp"
  echo "$nama: semua mirror gagal" >&2
  return 1
}

mkdir -p "$SIMPAN"
ambil arial32.exe  85297a4d146e9c87ac6f74822734bdee5f4b2a722d7eaa584b7f2cbf76f478f6
ambil georgi32.exe 2c2c7dcda6606ea5cf08918fb7cd3f3359e9e84338dc690013f20cd42e930301

[ "${HANYA_UNDUH:-}" = 1 ] && exit 0

FONT="$HOME/.local/share/fonts/msttcorefonts"
mkdir -p "$FONT"
cabextract -q -L -F '*.ttf' -d "$FONT" "$SIMPAN/arial32.exe" "$SIMPAN/georgi32.exe"
fc-cache -f

# Jangan sampai PDF diam-diam terbit dengan huruf pengganti.
for huruf in Arial Georgia; do
  dapat="$(fc-match -f '%{family}' "$huruf")"
  case "$dapat" in
    "$huruf"*) echo "$huruf: terpasang" ;;
    *) echo "$huruf tidak terpasang (terganti $dapat)" >&2; exit 1 ;;
  esac
done
