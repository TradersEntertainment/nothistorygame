#!/bin/bash
cd /tmp/claude-0/s/977169568003/scratchpad
cp is_c_ara/yeni/*.gd is_c/scripts/world/ist/semt/
./g.sh is_c is_c_parse is_c res://tests/parse_check.tscn
grep -A1 'Parse Error\|Compile Error' log/is_c_parse.txt | grep -v '^--\|depended\|semt/ozel_[a-z]*.gd:0' | sort | uniq -c | cut -c1-230 | head; tail -2 log/is_c_parse.txt
