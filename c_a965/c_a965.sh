#!/bin/bash

set -e
set -u
set -o pipefail

folder="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# La fonte non risponde a buona parte degli IP dei runner GitHub. Si prova la
# connessione diretta e, se fallisce, il proxy di download indicato nei secret
# FONTI_PROXY_URL e FONTI_PROXY_TOKEN (GET ?url=<fonte> + header X-Proxy-Token).
# rsspls non può usare questo tipo di proxy: legge la pagina già scaricata.
# Niente "set -x" né messaggi di errore di curl: esporrebbero l'host del proxy.

BASE="https://servizionline.comune.bondeno.fe.it"
URL="${BASE}/mc/mc_p_ricerca.php"
OUT="${folder}/../docs/c_a965"
UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:126.0) Gecko/20100101 Firefox/126.0"

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
raw="${work}/albo.html"
html="${work}/albo_utf8.html"

# -k: il server non invia il certificato intermedio
code=$(curl -s -L -k -A "$UA" --connect-timeout 20 --max-time 60 \
  -o "$raw" -w "%{http_code}" "$URL" || true)
echo "fetch diretto: ${code}"

if [ "$code" != "200" ] && [ -n "${FONTI_PROXY_URL:-}" ]; then
  code=$(curl -s -G --max-time 75 --retry 2 -D "${work}/headers" \
    -H "X-Proxy-Token: ${FONTI_PROXY_TOKEN}" --data-urlencode "url=${URL}" \
    -o "$raw" -w "%{http_code}" "$FONTI_PROXY_URL" || true)
  echo "fetch via proxy: ${code} $(grep -i '^x-proxy-error:' "${work}/headers" 2>/dev/null | tail -1 | tr -d '\r' || true)"
fi

if [ "$code" != "200" ]; then
  echo "Errore: albo non scaricato (codice ${code}), feed non aggiornato" >&2
  exit 1
fi

# la pagina è in iso-8859-1, rsspls richiede UTF-8
iconv -f iso-8859-1 -t utf-8 "$raw" -o "$html"

# stessa configurazione, ma con la pagina scaricata al posto dell'URL
sed -e '/^output =/a file_urls = true' \
  -e "s|^url = .*|url = \"file://${html}\"|" \
  "${folder}/feeds.toml" >"${work}/feeds.toml"
rsspls -c "${work}/feeds.toml" -o "$work"

# i link relativi escono come file:///...: tornano agli indirizzi della fonte
feed="${work}/feed.xml"
sed -i -e "s|file://${html}|${URL}|g" -e "s|file:///|${BASE}/|g" "$feed"

items=$(xmlstarlet sel -t -v 'count(//item)' "$feed")
if [ "$items" -eq 0 ] || grep -q 'file://' "$feed"; then
  echo "Errore: feed senza atti o con link locali, non lo pubblico" >&2
  exit 1
fi
cp "$feed" "${OUT}/feed.xml"
echo "Atti: ${items}"
