#!/bin/bash
# tur.sh <proj> <cikti> <bolum:cesit@kim>...  sırayla şerit
S=/tmp/claude-0/s/752809200498/scratchpad; P=$1; K=$2; shift 2
for x in "$@"; do b=${x%%@*}; k=""; [ "$x" != "$b" ] && k=${x#*@}; bash $S/arac/dizi.sh $P $K $b "$k"; done
