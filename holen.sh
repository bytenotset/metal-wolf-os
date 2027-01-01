#!/bin/bash
# Holt fertige Bestandteile, die zu groß fürs Repository sind, und prüft sie.
#   holen.sh olo         neueste Olo-Fassung aus den Releases dieses Repositorys
#   holen.sh pocketnt    PocketNT in der Version aus pocketnt/SHA256SUMS
set -euo pipefail
cd "$(dirname "$0")"
REPO=${GITHUB_REPOSITORY:-bytenotset/metal-wolf-os}
hole() { curl -fsSL --retry 3 ${GH_TOKEN:+-H "Authorization: Bearer $GH_TOKEN"} "$@"; }
case ${1:-} in
olo)
  i=$(mktemp); trap 'rm -f "$i"' EXIT
  hole "https://api.github.com/repos/$REPO/releases?per_page=100" -o "$i"
  read -r v url sum < <(python3 -I -c 'import json,re,sys
k=lambda r:[int(x) for x in re.findall("[0-9]+",r["tag_name"])]
c=[(k(r),r["tag_name"],a) for r in json.load(open(sys.argv[1])) if re.fullmatch(r"olo-[0-9.]+-[0-9]+",r["tag_name"]) and not r["draft"]
   for a in r["assets"] if a["name"]=="olo.tar.zst" and a.get("digest")]
b=max(c,key=lambda x:x[0]) if c else None
print(*((b[1],b[2]["browser_download_url"],b[2]["digest"].removeprefix("sha256:")) if b else "---"))' "$i")
  [ "$v" != - ] || { echo "Unter Releases liegt noch keine Olo-Fassung. Selbst bauen: olo/build-olo.sh"; exit 1; }
  echo "Hole $v"; curl -fsSL --retry 3 "$url" -o olo/olo.tar.zst.neu
  echo "$sum  olo/olo.tar.zst.neu" | sha256sum -c --quiet; mv olo/olo.tar.zst.neu olo/olo.tar.zst;;
pocketnt)
  cd pocketnt; read -r _ f < SHA256SUMS; v=${f#PocketNT-}; v=${v%-linux-x64.tar.gz}
  [ -f "$f" ] || curl -fsSL --retry 3 "https://github.com/everettjf/PocketNT/releases/download/v$v/$f" -o "$f"
  sha256sum -c --quiet SHA256SUMS;;
*) sed -n '2,4s/^# \?//p' "$0"; exit 2;;
esac
