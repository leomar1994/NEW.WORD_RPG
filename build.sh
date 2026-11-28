#!/bin/sh
# Monta index.html a partir de src/ (o jogo é um arquivo único, pronto para o GitHub Pages)
cd "$(dirname "$0")" && python3 - <<'PY'
rede=open('src/rede.js').read()
js=''.join(open(f'src/jogo{i}.js').read()+"\n" for i in (1,2,3,4)).replace('/*REDE*/',rede)
open('index.html','w').write(open('src/head.html').read()+js+open('src/tail.html').read())
PY
