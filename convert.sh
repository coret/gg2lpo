#!/usr/bin/env bash
# convert.sh - tweede conversiepijplijn: gemeentegeschiedenis.nt -> linkedplaces.nt
# (LPO-RDF) met Apache Jena's command-line SPARQL, zonder draaiende server.
#
# Jena's `sparql` voert EEN query per aanroep uit, dus de CONSTRUCTs staan in
# losse stage-bestanden (construct_lpf.1.rq .. construct_lpf.N.rq) die elk als
# eigen stap gedraaid worden. De per-stage grafen
# worden met `riot` samengevoegd tot N-Triples: riot scopet blank-node-labels
# per invoerbestand, zodat de `_:bN` uit verschillende stages NIET botsen (een
# Timespan uit stage 1 en een RelAttestation uit stage 3 blijven aparte knopen).
#
# Schaal: voor de volledige landelijke dump is een TDB2-store sneller dan 4x
# in-memory parsen -- laad eenmalig met `tdb2.tdbloader --loc=DB "$SRC"` en draai
# de stages met `sparql --loc=DB --query=...`. Voor deze dataset is --data prima.
set -euo pipefail

cd "$(dirname "$0")"

JENA=/opt/jena/bin
SRC=gemeentegeschiedenis.nt          # bron, gedownload door get_dump.sh
OUT=linkedplaces.nt               # wordt overschreven

[ -x "$JENA/sparql" ] || { echo "Jena 'sparql' niet gevonden in $JENA" >&2; exit 1; }
[ -x "$JENA/riot" ]   || { echo "Jena 'riot' niet gevonden in $JENA"   >&2; exit 1; }
[ -f "$SRC" ]         || { echo "bron $SRC ontbreekt -- draai eerst get_dump.sh" >&2; exit 1; }

# tijdelijke werkmap voor de per-stage Turtle-uitvoer; wordt opgeruimd bij exit
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# 1. verzamel de persistente per-stage query-bestanden (construct_lpf.N.rq).
#    Elk blok draagt zijn eigen PREFIX-set en is dus standalone.
stages=( construct_lpf.[0-9]*.rq )
[ -e "${stages[0]}" ] || { echo "geen construct_lpf.[0-9]*.rq bestanden gevonden" >&2; exit 1; }
echo "${#stages[@]} stages gevonden: ${stages[*]}" >&2

# 2. draai elke stage in een eigen Jena-proces -> Turtle in de werkmap
for q in "${stages[@]}"; do
  n="${q##*.rq}"; n="${q%.rq}"; n="${n##*.}"   # stagenummer uit construct_lpf.N.rq
  echo "[stage $n] $q" >&2
  "$JENA/sparql" --data="$SRC" --query="$q" > "$WORK/stage$n.ttl"
done

# 3. voeg de stage-grafen samen tot N-Triples. riot scopet blank nodes per file,
#    dus de samenvoeging is botsingsvrij; de INFO-regels gaan naar stderr.
"$JENA/riot" --output=NT "$WORK"/stage*.ttl > "$OUT"

# 4. valideer (riot parst opnieuw) en rapporteer
"$JENA/riot" --count "$OUT" >&2
echo "klaar: $(wc -l < "$OUT") triples geschreven naar $OUT" >&2
