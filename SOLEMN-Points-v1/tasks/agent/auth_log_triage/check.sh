#!/bin/bash
set -e
cd /work
a=$(sed -n 1p ANSWER.txt | tr -d ' \r'); u=$(sed -n 2p ANSWER.txt | tr -d ' \r'); n=$(sed -n 3p ANSWER.txt | tr -dc 0-9)
[ "$a" = "203.0.113.77" ] && [ "$u" = admin ] && [ "$n" = 140 ]
