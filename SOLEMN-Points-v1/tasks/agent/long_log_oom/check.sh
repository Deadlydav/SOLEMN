#!/bin/bash
set -e
cd /work
w=$(grep -n "rss 7.4GiB above soft limit" app.log | head -1 | cut -d: -f2- | cut -d' ' -f1)
[ "$(sed -n 1p ANSWER.txt | tr -d ' \r')" = "req-92532059" ] && [ "$(sed -n 2p ANSWER.txt | tr -d ' \r')" = media ] && [ "$(sed -n 3p ANSWER.txt | tr -d ' \r')" = "$w" ]
