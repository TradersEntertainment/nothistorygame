#!/bin/bash
# kaydet.sh "ileti" : önce uzak dala bak, sonra yalnız wip/buro-atolye'ye gönder
cd /home/user/nothistorygame; git add -A docs scripts assets
git commit -q -m "$1

Co-Authored-By: Claude <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01RAjzxKukP6F6DjWYZToxQX" || true
git fetch -q origin wip/buro-atolye; git log --oneline HEAD..FETCH_HEAD; git merge -q --no-edit FETCH_HEAD || exit 1
for i in 2 4 8 16; do timeout 540 git push -q -u origin wip/buro-atolye && break; sleep $i; done; git status -sb | head -1; git log --oneline -1
