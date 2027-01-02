#!/bin/bash

### requisiti ###
# mlr https://github.com/johnkerl/miller
# xmlstarlet http://xmlstar.sourceforge.net/
# jq https://github.com/stedolan/jq
### requisiti ###

set -x
set -e
set -u
set -o pipefail

folder="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

git pull

### anagrafica albo
titolo="AlboPOP del comune di Patti"
descrizione="L'albo pretorio POP è una versione dell'albo pretorio del tuo comune, che puoi seguire in modo più comodo."
nomecomune="Patti"
webMaster="antonino.galante@gmail.com (Nino Galante)"
type="Comune"
municipality="Patti"
province="Messina"
region="Sicilia"
latitude="38.13802664349501"
longitude="14.965620170379706"
country="Italia"
name="Comune di Patti"
uid="istat:083066"
docs="https://albopop.it/comune/patti/"
selflink="https://aborruso.github.io/albiPOPGitHub/c_g377/feed.xml"
### anagrafica albo

iPA="c_g377"

#http://web11.immediaspa.com/barcellona/mc/mc_p_dettaglio.php?id_pubbl=567&x=&sto=&pag=&mittente=&oggetto=&numero=&tipo_atto=&data_dal=&data_al=&datap_dal=&datap_al=&ordin=&servizio=

# crea cartelle di servizio
mkdir -p "$folder"/rawdata
mkdir -p "$folder"/processing
mkdir -p "$folder"/../docs/"$iPA"


# imposta la cartella di output esposta sul web
output="$folder"/../docs/"$iPA"

# URL delle pagine dell'albo, da completare con il numero di pagina
URLPag="https://portale5.halleysud.it/patti/mc/mc_p_ricerca.php?multiente=patti&pag="

# Scarica una pagina e stampa il codice HTTP. La fonte a volte non risponde ai
# runner GitHub: se la connessione diretta fallisce si passa dal proxy di
# download indicato nei secret FONTI_PROXY_URL e FONTI_PROXY_TOKEN.
# Va chiamata dentro $(...): così "set +x", che tiene indirizzo e token del
# proxy fuori dal log, vale solo qui.
via="diretto"
scarica() {
  { set +x; } 2>/dev/null
  local url="$1" out="$2" code="000"
  if [ "$via" = "diretto" ]; then
    code=$(curl -s -k -L --connect-timeout 20 --max-time 60 --compressed \
      -H 'User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:85.0) Gecko/20100101 Firefox/85.0' \
      -o "$out" -w "%{http_code}" "$url" || true)
    echo "fetch diretto: ${code}" >&2
  fi
  if [ "$code" != "200" ] && [ -n "${FONTI_PROXY_URL:-}" ]; then
    code=$(curl -s -G --max-time 75 --retry 2 -D "$folder"/rawdata/headers \
      -H "X-Proxy-Token: ${FONTI_PROXY_TOKEN}" --data-urlencode "url=${url}" \
      -o "$out" -w "%{http_code}" "$FONTI_PROXY_URL" || true)
    echo "fetch via proxy: ${code} $(grep -i '^x-proxy-error:' "$folder"/rawdata/headers 2>/dev/null | tail -1 | tr -d '\r' || true)" >&2
  fi
  echo "$code"
}

# estrai codici di risposta HTTP dell'albo; se la connessione diretta non va,
# tutte le pagine passano dal proxy senza ritentarla ogni volta
code=$(curl -s -L -k --connect-timeout 20 --max-time 60 \
  -o /dev/null -w "%{http_code}" "${URLPag}0" || true)
if [ "$code" != "200" ]; then
  via="proxy"
  code=$(scarica "${URLPag}0" "$folder"/rawdata/prova.html)
fi

# se il server risponde fai partire lo script
if [ "$code" = "200" ]; then

  rm -f "$folder"/rawdata/albi.json
  for i in {0..4}; do
    code=$(scarica "${URLPag}${i}" "$folder"/rawdata/albo_"$i".html)
    if [ "$code" != "200" ]; then
      echo "Errore: download della pagina $i fallito (codice $code)" >&2
      exit 1
    fi
    scrape -be '//table[@id="table-albo"]//tr[td[@data-id]]' <"$folder"/rawdata/albo_"$i".html | xq -cr '.html.body.tr[].td[6]|[."@data-id",.div[]]|@csv' | mlr --csv -N cut -x -f 2 | mlr --c2j --implicit-csv-header rename 1,id,2,mittente,4,des,3,tipo,9,inizio,10,fine >>"$folder"/rawdata/albi.json
  done

  # converti lista in TSV
  jq <"$folder"/rawdata/albi.json | mlr --j2t unsparsify then put -S '$rssDate = strftime(strptime($inizio, "%d/%m/%Y"),"%a, %d %b %Y %H:%M:%S %z")' then put '$des=gsub($des,"<","&lt")' \
    then put '$des=gsub($des,">","&gt;")' \
    then put '$des=gsub($des,"&","&amp;")' \
    then put '$des=gsub($des,"'\''","&apos;")' \
    then put '$des=gsub($des,"\"","&quot;")' then cut -x -f fine,5,6,7,8 then sort -nr id then reorder -f id,mittente,des,tipo,inizio,rssDate | tail -n +2 >"$folder"/rawdata/albi.tsv

  # crea copia del template del feed
  cp "$folder"/../risorse/feedTemplate.xml "$folder"/processing/feed.xml

  # inserisci gli attributi anagrafici nel feed
  xmlstarlet ed -L --subnode "//channel" --type elem -n title -v "$titolo" "$folder"/processing/feed.xml
  xmlstarlet ed -L --subnode "//channel" --type elem -n description -v "$descrizione" "$folder"/processing/feed.xml
  xmlstarlet ed -L --subnode "//channel" --type elem -n link -v "$selflink" "$folder"/processing/feed.xml
  xmlstarlet ed -L --subnode "//channel" --type elem -n "atom:link" -v "" -i "//*[name()='atom:link']" -t "attr" -n "rel" -v "self" -i "//*[name()='atom:link']" -t "attr" -n "href" -v "$selflink" -i "//*[name()='atom:link']" -t "attr" -n "type" -v "application/rss+xml" "$folder"/processing/feed.xml
  xmlstarlet ed -L --subnode "//channel" --type elem -n docs -v "$docs" "$folder"/processing/feed.xml
  xmlstarlet ed -L --subnode "//channel" --type elem -n category -v "$type" -i "//channel/category[1]" -t "attr" -n "domain" -v "http://albopop.it/specs#channel-category-type" "$folder"/processing/feed.xml
  xmlstarlet ed -L --subnode "//channel" --type elem -n category -v "$municipality" -i "//channel/category[2]" -t "attr" -n "domain" -v "http://albopop.it/specs#channel-category-municipality" "$folder"/processing/feed.xml
  xmlstarlet ed -L --subnode "//channel" --type elem -n category -v "$province" -i "//channel/category[3]" -t "attr" -n "domain" -v "http://albopop.it/specs#channel-category-province" "$folder"/processing/feed.xml
  xmlstarlet ed -L --subnode "//channel" --type elem -n category -v "$region" -i "//channel/category[4]" -t "attr" -n "domain" -v "http://albopop.it/specs#channel-category-region" "$folder"/processing/feed.xml
  xmlstarlet ed -L --subnode "//channel" --type elem -n category -v "$latitude" -i "//channel/category[5]" -t "attr" -n "domain" -v "http://albopop.it/specs#channel-category-latitude" "$folder"/processing/feed.xml
  xmlstarlet ed -L --subnode "//channel" --type elem -n category -v "$longitude" -i "//channel/category[6]" -t "attr" -n "domain" -v "http://albopop.it/specs#channel-category-longitude" "$folder"/processing/feed.xml
  xmlstarlet ed -L --subnode "//channel" --type elem -n category -v "$country" -i "//channel/category[7]" -t "attr" -n "domain" -v "http://albopop.it/specs#channel-category-country" "$folder"/processing/feed.xml
  xmlstarlet ed -L --subnode "//channel" --type elem -n category -v "$name" -i "//channel/category[8]" -t "attr" -n "domain" -v "http://albopop.it/specs#channel-category-name" "$folder"/processing/feed.xml
  xmlstarlet ed -L --subnode "//channel" --type elem -n category -v "$uid" -i "//channel/category[9]" -t "attr" -n "domain" -v "http://albopop.it/specs#channel-category-uid" "$folder"/processing/feed.xml

  # leggi in loop i dati del file TSV e usali per creare nuovi item nel file XML
  newcounter=0
  while IFS=$'\t' read -r numero mittente oggetto tipo dataInizio rssData; do
    URL="https://portale5.halleysud.it/patti/mc/mc_p_dettaglio.php?id_pubbl=$numero"
    newcounter=$(expr $newcounter + 1)
    titolo="$dataInizio | $tipo"
    xmlstarlet ed -L --subnode "//channel" --type elem -n item -v "" \
      --subnode "//item[$newcounter]" --type elem -n title -v "$titolo" \
      --subnode "//item[$newcounter]" --type elem -n description -v "$oggetto" \
      --subnode "//item[$newcounter]" --type elem -n link -v "$URL" \
      --subnode "//item[$newcounter]" --type elem -n pubDate -v "$rssData" \
      --subnode "//item[$newcounter]" --type elem -n guid -v "$URL" \
      "$folder"/processing/feed.xml
  done <"$folder"/rawdata/albi.tsv

  cp "$folder"/processing/feed.xml "$output"

else
  echo "Errore: sito dell'albo non raggiungibile (codice $code), feed non aggiornato" >&2
  exit 1
fi
