#!/bin/bash
# kaydet.sh "<ileti>" dosya...  : commit + push (yalnız wip/kolel43)
cd /home/user/nothistorygame; m="$1"; shift; git add -- "$@" && git commit -q -m "$m

Co-Authored-By: Claude <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01RAjzxKwCwcZApE4Z6wQKBx" && git log --oneline -1
for i in 1 2 3; do timeout 90 git push -u origin wip/kolel43 2>&1 | tail -2; [ ${PIPESTATUS[0]} = 0 ] && break; sleep 3; done
