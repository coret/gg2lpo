#!/usr/bin/env bash
#
# get_dump.sh - Harvest gemeentegeschiedenis.nl als een enkele download.
#
# De complete dataset staat als N-Triples-graph klaar op DataLegend/TriplyDB (nlgis/gemeentegeschiedenis).
#
# Resultaat: gemeentegeschiedenis.nt
#
set -euo pipefail

# De graph-download van de DataLegend-API (gzip N-Triples). De ?graph-parameter
# selecteert de databron-graph; download.nt.gz levert de hele graph in een keer.
URL="https://druid.datalegend.net/_api/datasets/nlgis/gemeentegeschiedenis/download.nt.gz?graph=https%3A%2F%2Fwww.gemeentegeschiedenis.nl%2Fgraph%2Fdata"
UA="gg-lpf-harvester/1.0 (+contact: jouw-email@example.org)"
OUT="gemeentegeschiedenis.nt"
GZ="${OUT}.gz"

echo "Downloaden van DataLegend-graph -> ${GZ}" >&2
curl -fSL --retry 3 --retry-delay 2 -A "${UA}" "${URL}" -o "${GZ}"

echo "Uitpakken -> ${OUT}" >&2
gunzip -f "${GZ}"

triples=$(wc -l < "${OUT}")
echo "Klaar: ${triples} triples in ${OUT}" >&2
