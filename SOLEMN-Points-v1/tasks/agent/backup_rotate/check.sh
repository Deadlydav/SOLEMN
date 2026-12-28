#!/bin/bash
set -e
cd /work
test -x rotate.sh
T=$(mktemp -d)
for n in 20261201-0100 20261130-2359 20261205-0000 20261203-1200 20261202-0800; do touch -d "2020-01-0$((RANDOM%9+1))" $T/backup-$n.tar.gz; done
touch $T/notes.txt $T/backup-latest.tar.gz.sha
out=$(./rotate.sh $T 2)
ls $T | sort > /tmp/left
printf "backup-20261203-1200.tar.gz\nbackup-20261205-0000.tar.gz\nbackup-latest.tar.gz.sha\nnotes.txt\n" | diff - /tmp/left
[ $(echo "$out" | grep -c '^deleted ') = 3 ]
set +e; ./rotate.sh $T; [ $? = 2 ] || exit 1; ./rotate.sh $T abc; [ $? = 2 ] || exit 1; ./rotate.sh $T 0; [ $? = 2 ] || exit 1
