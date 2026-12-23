#!/bin/bash
cd /root/is/w23/semt/arac
LISTE=$PWD/liste3.txt ./kos.sh > log_s3.txt 2>&1
LISTE=$PWD/liste2.txt CIKTI=$PWD/tani SEMT_TANI=1 ./kos.sh kip=tepe > log_s2.txt 2>&1
