#!/bin/bash
# paket ciktilarini seyrek calisma agaci olarak alir (salt okunur kaynak)
R=/home/user/tradersentertainment/mstrbought
W=/tmp/claude-0/s/883452612122/scratchpad/koy
mkdir -p $W
al() { b=$1; shift
  if [ ! -d $W/$b ]; then git -C $R worktree add -q --no-checkout --detach $W/$b refs/koy/$b; fi
  ( cd $W/$b && git sparse-checkout set --no-cone "$@" && git checkout -q --detach refs/koy/$b && echo "$b $(du -sh --exclude=.git . | cut -f1)" ) 2>&1 | tail -2
}
al p12 '/devir/ist3d/p12/cikti/' '/devir/ist3d/p12/arac/' '/devir/ist3d/p12/*.md' '/devir/ist3d/*.md'
al p9 '/devir/ist3d/p9/cikti/' '/devir/ist3d/p9/kaynak/godot/' '/devir/ist3d/p9/*.md'
al p4 '/devir/ist3d/p4/cikti/' '/devir/ist3d/p4/arac/' '/devir/ist3d/p4/*.md' '/devir/ist3d/ortak/'
al p11 '/devir/ist3d/p11/cikti/' '/devir/ist3d/p11/*.md'
al p10 '/devir/ist3d/p10/cikti/' '/devir/ist3d/p10/*.md'
al p14 '/devir/ist3d/p14/cikti/' '/devir/ist3d/p14/*.md'
echo KOY BITTI
