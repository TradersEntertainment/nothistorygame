#!/bin/bash
# bir'deki kaydı ana ağaca alıp gönderir
cd /root/is/bir; git fetch -q origin wip/birlesik44
[ -n "$(git log --oneline HEAD..FETCH_HEAD)" ] && { echo "UZAKTA YENI:"; git log --oneline HEAD..FETCH_HEAD | cat; git merge --no-edit FETCH_HEAD | tail -2; }
cd /home/user/nothistorygame && git merge --ff-only $(git -C /root/is/bir rev-parse HEAD) 2>&1 | tail -1 && git push -q -u origin wip/birlesik44 2>&1 | tail -3; git log --oneline -1 origin/wip/birlesik44 | cat
