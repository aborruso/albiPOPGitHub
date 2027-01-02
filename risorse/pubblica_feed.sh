#!/bin/bash

# Pubblica docs/<iPA>/ sul branch gh-pages, senza conservare lo storico: il
# branch ha sempre un solo commit, sostituito a ogni aggiornamento.
# Uso, dalla radice del repository: risorse/pubblica_feed.sh <iPA>
# Se il feed non è valido o è senza atti termina con errore e non pubblica.

set -e
set -u
set -o pipefail

iPA="$1"
feed="docs/$iPA/feed.xml"

xmlstarlet val -q "$feed" || { echo "Errore: $feed assente o non valido, non lo pubblico" >&2; exit 1; }
items=$(xmlstarlet sel -t -v 'count(//item)' "$feed")
[ "$items" -gt 0 ] || { echo "Errore: $feed senza atti, non lo pubblico" >&2; exit 1; }

export GIT_AUTHOR_NAME="automatico" GIT_AUTHOR_EMAIL="actions@users.noreply.github.com"
export GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME" GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"

# Indice temporaneo: la cartella di lavoro e il branch corrente non si toccano
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export GIT_INDEX_FILE="$tmp/index"

for tentativo in {1..10}; do
  git fetch -q origin "+refs/heads/gh-pages:refs/remotes/origin/gh-pages"
  base=$(git rev-parse refs/remotes/origin/gh-pages)

  # contenuto attuale di gh-pages, con la sola cartella di questo albo sostituita
  git read-tree "$base"
  git ls-files -z -- "$iPA/" | git update-index -z --force-remove --stdin
  find "docs/$iPA" -type f -print0 | while IFS= read -r -d '' file; do
    git update-index --add --cacheinfo "100644,$(git hash-object -w "$file"),${file#docs/}"
  done
  tree=$(git write-tree)

  if [ "$tree" = "$(git rev-parse "$base^{tree}")" ]; then
    echo "Feed $iPA già aggiornato ($items atti)"
    exit 0
  fi

  # commit senza genitore; il push passa solo se nel frattempo nessun altro
  # workflow ha pubblicato, altrimenti si rilegge e si riprova
  commit=$(git commit-tree "$tree" -m "Feed aggiornati")
  if git push -q --force-with-lease="gh-pages:$base" origin "$commit:refs/heads/gh-pages" 2>"$tmp/push"; then
    echo "Feed $iPA pubblicato ($items atti)"
    exit 0
  fi
  echo "Tentativo $tentativo: push non riuscito, riprovo" >&2
  sleep $((RANDOM % 4 + 1))
done

cat "$tmp/push" >&2
echo "Errore: feed $iPA non pubblicato" >&2
exit 1
