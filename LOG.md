# LOG.md

## 2027-01-02

- Feed senza storico (#11), fase 2: tutti i workflow non disattivati pubblicano anche su `gh-pages`, prima del commit su `master`. c_l109 e c_f284 recuperano da lì il feed precedente, da cui riusano i link già verificati. Esclusi c_e047 e c_i725, disattivati: il loro ultimo feed è già nel branch. c_d003 è agganciato ma parte solo a mano.
- Feed senza storico (#11), fase 1: nuovo `risorse/pubblica_feed.sh`, che pubblica `docs/<iPA>/` sul branch `gh-pages` tenuto sempre a un solo commit. Non pubblica feed non validi o senza atti; se due workflow pubblicano insieme, `--force-with-lease` rifiuta il secondo push e lo script rilegge e riprova. Collaudo su repository locale: 6 pubblicazioni simultanee, nessuna persa. Agganciato solo cdtdr; il sito legge ancora da `master`, `/docs`.
- cdtdr (Terre del Reno): feed pubblicato vuoto dal 02/12, con workflow verde. I runner GitHub non raggiungono la fonte (codice 000 su tutte le pagine; da locale e dal VPS risponde 200) e lo script, senza pagine, proseguiva con una lista vuota e sovrascriveva il feed buono: da 21 atti a 0. Aggiunta la riserva via proxy (`FONTI_PROXY_URL`, `FONTI_PROXY_TOKEN`) come in c_g377 e c_h933; una pagina non scaricata o nessun atto estratto ora fermano lo script con errore, senza toccare il feed. Tolti i tentativi ripetuti sullo stesso IP, che allungavano il run a circa 12 minuti. Provati: sito raggiungibile (21 atti), irraggiungibile, pagina senza atti.
- c_g377 (Patti): 5 run falliti su 54 dal 30/11, isolati, con timeout di oltre due minuti alla prima connessione dal runner GitHub. Aggiunti limiti di tempo a curl e riserva via proxy (`FONTI_PROXY_URL`, `FONTI_PROXY_TOKEN`) come in c_h933; il sito è stato aggiunto a quelli ammessi dal proxy, prova da runner con proxy forzato: 35 atti, feed identico. Se il sito non risponde 200 lo script ora termina con errore: prima, con un 403, il workflow restava verde e il feed fermo.
- c_l109 (Terlizzi): workflow rosso dalla sera del 31/12 con `Dettaglio non corrispondente alla pubblicazione 2027-2729`. L'atto è il 2729/2026 ma la pubblicazione parte dal 01/01/2027: l'elenco non riporta l'anno del numero e lo scraper lo ricavava dalla data. Ora l'anno viene dalla scheda (o dal feed precedente, per gli atti già noti) e può essere quello della data o il precedente; ogni altro caso resta un errore. Un test nuovo (14 in tutto).

## 2026-12-28

- c_h933 (San Giuseppe Jato): 9 run falliti su 54 dal 25/11, sempre isolati e sempre con timeout alla prima connessione dal runner GitHub. Aggiunta la riserva via proxy (`FONTI_PROXY_URL`, `FONTI_PROXY_TOKEN`) come in c_a965 e c_a638: se la prima connessione diretta fallisce, tutte le pagine del run passano da lì.
- c_a638 (Barcellona Pozzo di Gotto): feed fermo dal 16/12, il proxy usato finora non raggiunge più la fonte (`fetch failed`). Stesso schema di c_a965: connessione diretta e poi proxy (`FONTI_PROXY_URL`, `FONTI_PROXY_TOKEN`), rsspls sul file locale, niente pubblicazione se il feed è senza atti o con link locali. Il job `ritenta` resta: cambia runner, quindi anche l'IP della connessione diretta.
- c_a965 (Bondeno): feed fermo dal 30/11, connessioni in timeout dai runner GitHub in tutti gli ultimi 42 run. La pagina ora si scarica con curl, in modo diretto e poi via proxy (`FONTI_PROXY_URL`, `FONTI_PROXY_TOKEN`), e rsspls legge il file locale. Corretti anche gli accenti: la fonte è in iso-8859-1 e nei titoli uscivano caratteri rotti. Un feed senza atti o con link locali non viene pubblicato.
- c_l109 (Terlizzi): workflow rosso dalla sera del 24/12 con `Pubblicazione 2026-2683 senza documenti accessibili`. L'atto non ha allegati e lo scraper lo trattava come un errore, bloccando l'intero feed. Senza allegati il portale omette la sezione `id="allegati"` della scheda: ora in quel caso l'item resta nel feed, con link all'elenco dell'albo e nota «Nessun documento allegato». Se la sezione c'è ma non si leggono documenti, resta un errore. Due test nuovi (13 in tutto); prova dal vivo: 30 atti, 2683 incluso.

## 2026-12-07

- c_f158 (Messina): workflow rosso il 05/12 e il 06/12 con `jq: Cannot index object with number`. La cella «actions» di ogni riga ha due link (Visualizza Allegato, Apri Dettaglio); una pubblicazione senza allegati ha solo il secondo, `xq` lo restituisce come oggetto invece che come lista e `.td[6].a[-1]` si rompe. Script e workflow erano fermi da agosto: è cambiato il dato, non il codice. Il 07/12 nelle prime 15 pagine dell'albo non c'è più una riga così; riprodotto togliendo un link a una riga dei dati di oggi: stesso errore, alla stessa riga 5093 del file unito del run fallito (una riga con un link in meno accorcia il file di 15 righe, da 5108 a 5093). Ora `(.td[6].a | if type == "array" then .[-1] else . end | ."@href")`. Verificato: output identico sui dati di oggi, 60 voci anche con la riga senza allegato; script completo eseguito con `yq 3.4.3`, `xmltodict 0.13.0` e lo `scrape` del repo.

## 2026-11-11

- c_l109 (Terlizzi), correzione #19: sostituita la vecchia tabella PHP bloccata con il protocollo POST del nuovo Halley, estrazione con scrape CLI delle prime tre pagine (30 atti). Link degli item ai documenti ufficiali, metadati e tutti gli allegati nella descrizione, GUID anno/numero. Verificati 64 documenti senza cookie; cache con controllo HEAD e rigenerazione dei link scaduti. Test: 11 unitari, pipeline completa, errore senza sovrascrittura, seconda esecuzione live in 15,2 s senza recuperare dettagli e con feed identico, tre link HTTP 200 tramite agent-browser. Chiude #19; verifica CI separata dai test locali.
- c_f284 (Molfetta), correzione #18: colonne ID/oggetto/data corrette (1/5/8, indici da zero), selezione dei 30 atti più recenti e permalink `IDALBO` recuperati dal postback e verificati senza cookie. Link già validati riusati dal feed precedente; errori fermano la pubblicazione. Test: 0 → 30 item completi; tutti i nuovi permalink verificati via HTTP e tre dettagli controllati con agent-browser. Prima generazione 55,4 s, seconda 1,2 s senza nuove richieste ai dettagli, feed identico; 8 test unitari, fonte vuota e singola riga verificati. Feed locale aggiornato. Run GitHub sul codice precedente terminato con `startup_failure`: verifica CI della correzione ancora da fare.

## 2026-10-11

- Workflow con apt: dal 04/10 all'08/10 c_a893 e c_a026 falliti con exit 100 su `apt install tor` (404 su libevent dal mirror) - l'indice pacchetti dell'immagine del runner (ubuntu24/20260927.320) puntava a una versione non più servita; tornati verdi solo col cambio d'immagine. Aggiunto `sudo apt-get update` prima della prima installazione in ogni job (17 workflow, entrambi i job di c_a638) e `apt-get install -y` ovunque, sul modello di c_f158. In c_i725 resta anche l'update dopo l'aggiunta del repo Google. Chiude #17

## 2026-08-14

- c_f158 (Messina): workflow rosso il 08/08 e il 14/08, sempre con `jq: Cannot iterate over null` — la `curl` non aveva timeout né controllo del codice HTTP, così quando la fonte restava appesa il job durava 13 e 22 minuti (contro i 30-45 secondi dei run riusciti) e restituiva HTML senza righe; lo `scrape` non trovava nulla, il merge `map(.html.body.tr) | add` produceva `null` e la jq successiva esplodeva. Non era un cambio di markup: la stessa pagina risponde 200 in 1,1s con 40 righe. Aggiunta `fetch_page` con `--connect-timeout 20 --max-time 60 --retry 3` e verifica del codice, sul modello di c_e047 e c_e036. Aggiunto soprattutto un controllo **per pagina** sul numero di righe: `add` restituisce `null` solo se sono vuote tutte e tre, quindi una sola pagina vuota su tre pubblicava in silenzio un feed troncato — caso che nessuna guardia copriva e che non avrebbe mai fatto diventare rosso il workflow. Retry `for i in 1 2 3` nel workflow: qui, a differenza di c_a638, il problema è lentezza della fonte e non blocco per IP, quindi ritentare sullo stesso runner ha senso. I tre percorsi di errore (pagina senza righe, 404, host appeso) verificati in locale, ognuno con `exit 1` e feed pubblicato byte-identico. Chiude #16

## 2026-08-02

- c_a546 (Bagheria PA): i link e i guid degli atti contenevano il token di sessione `p_auth`, che il portale rigenera a ogni richiesta — i lettori RSS riproponevano come nuovi tutti gli atti a ogni aggiornamento, e ogni run produceva un commit inutile (13 in 7 giorni con gli stessi atti). Il token viene ora rimosso dal feed dopo la generazione: il dettaglio resta raggiungibile senza. Due run consecutivi producono feed byte-identici. Aggiunta la guardia sul numero di item e un `cd "$folder"` iniziale, perché rsspls risolve l'output rispetto alla directory corrente e non al `feeds.toml` (in CI non si notava, il workflow fa `cd` prima di eseguire; in locale il feed finiva fuori dal repo). Non introdotto il fallback proxy: qui i fallimenti sono 1 su 40 e si riassorbono allo schedule dopo. Chiude #15
- c_a638 (Barcellona Pozzo di Gotto ME): feed aggiornato solo nel 30% dei run (21 fallimenti su 30 dal 20/07) — la fonte rifiuta le connessioni da parte degli IP dei runner. Quattro run lanciati nella stessa finestra di 15 secondi hanno dato 2 successi e 1 fallimento: l'esito dipende dal runner assegnato, non dall'orario, quindi il retry dentro lo script (3 tentativi da 10s, stesso IP) era inutile e non ha mai salvato un run. Rimosso, e aggiunto al workflow un job `ritenta` che rifà il tentativo su un runner nuovo: il job principale non blocca più il workflow e il feed si aggiorna nel ~51% degli schedule. Escluse le altre strade: il proxy Cloudflare va in timeout su questo host (mentre Agira dallo stesso worker risponde in 1,3s), `halleyweb.com/c083005` è un'installazione SUAP in anteprima e non l'albo, lo user-agent è irrilevante perché il fallimento è in fase di connessione. Da ricordare: qui gli href sono relativi, quindi la ricetta proxy di c_a070 non sarebbe comunque copiabile senza riscrivere i link. Chiude #14
- c_h933 (San Giuseppe Jato PA): feed fermo dal 28/07 — dal rinnovo del certificato (27/07) il server non invia più l'intermedio Actalis, la catena non si chiude e sia il controllo con curl (exit 60) sia `scrape` si fermano sull'errore TLS. Download spostato su `curl -k` con HTML passato a `scrape` da file. Corretta anche la data degli item, sbagliata da prima: si leggeva `td[3].div[0]`, che è il numero di registro generale e non una data, e tutti e 42 gli item avevano `pubDate(error)`; ora si usa `td[4].div[0]`, la data di inizio pubblicazione. Sostituito l'`if [ $code -eq 200 ]` che usciva 0 in silenzio con un fail-fast, e aggiunte guardie prima della pubblicazione: nessun dato estratto, feed senza item o date non convertite fermano lo script senza toccare il feed buono. Chiude #13
- c_a070 (Agira EN): fallimenti intermittenti del workflow (01/08 e 02/08, in fascia serale) — la fonte non accetta connessioni dagli IP dei runner GitHub (`client error (Connect)`, timeout), mentre da locale risponde 200. Aggiunto fallback via secret `PROXY_URL` sul modello di c_e036, adattato a rsspls: tentativo diretto, poi `feeds.toml` temporaneo fuori dal repo (il workflow fa `git add -A`) con url proxato e output assoluto. Il prefisso proxy viene rimosso dal feed prima della pubblicazione, con guardia `grep -F` che blocca il `cp` se restasse: il valore del secret non entra in `docs/` né nella history. Marcatori `fetch: diretto` / `fetch: via proxy` nel log. Passato `PROXY_URL` all'env del workflow. Chiude #12

## 2026-07-08

- c_e036 (Ginosa TA): feed fermo dal 14/06 — il sito halleyweb blocca gli IP dei runner GitHub (`code=000`) e la vecchia guardia `if [ code -eq 200 ]` saltava tutto in silenzio lasciando il workflow verde. Aggiunta funzione `fetch_url` con fallback via secret `PROXY_URL`, rigenerazione feed solo se ci sono dati (mai svuotarlo) ed `exit 1` in caso di download fallito. Passato `PROXY_URL` all'env del workflow.

## 2026-05-28

- c_a070 (Agira EN): aggiunto nuovo albo — sito JCityGov su `trasparenza-valutazione-merito.it`, stesso pattern `papca/igrid` di Bagheria (c_a546) e Siderno (c_i725); feed generato con rsspls, nessun proxy necessario

## 2026-05-05

- Audit workflow: identificati 2 workflow in fallimento continuo (c_a965, c_e047) e 1 intermittente (c_a638)
- c_a965 (Bondeno FE): risolto errore TLS `UnknownIssuer` — aggiornato `bin/rsspls` buildato da `main` di wezm/rsspls (post-merge branch `disable-cert-verify`) e aggiunta opzione `insecure_disable_certificate_verification = true` in `feeds.toml`
- c_e047 (Giovinazzo BA): riscritto scraper — eliminata paginazione (ora 15 item su pagina singola), aggiunto cookie jar; server blocca IP GitHub Actions, routing via Cloudflare Worker `mio-proxy` in corso di ottimizzazione (Smart Placement abilitato, in attesa di adattamento geografico)
- c_a638 (Barcellona PdG ME): URL invariato, problema di timeout intermittenti lato server comunale (nessuna modifica necessaria)
- mio-proxy Worker: deployata versione aggiornata con endpoint `/normattiva` (doppia richiesta init+target per sessione PHP) e Smart Placement abilitato

## 2026-01-08

- c_a638: aggiunto retry logic a rsspls (3 tentativi, delay 10s) per gestire errori di timeout transitori
- CLAUDE.md: aggiunta sezione Git operations con best practice per pull --rebase

## 2026-01-05

- c_a965: aggiunto retry logic a rsspls (3 tentativi, delay 10s) per gestire errori di timeout transitori

## 2025-12-26

- cdtdr: migliorati retry automatici curl (5 tentativi, delay 10s, flag --retry-all-errors) per connection reset e errori di rete transitori

## 2025-12-24

- Valutazione complessiva progetto salvata in `project/evaluation.md`

## 2025-07-12

- Creazione del file di log
- Aggiunta comune San Giuseppe Jato, codice iPA `c_h933`
