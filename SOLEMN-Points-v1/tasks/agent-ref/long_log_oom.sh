l=$(grep -n OutOfMemory app.log | head -1); n=${l%%:*}; line=${l#*:}
rid=$(echo "$line" | awk '{print $4}'); svc=$(echo "$line" | awk '{print $3}' | tr -d '[]')
w=$(head -n $n app.log | grep " WARN  \[$svc\]" | tail -1 | awk '{print $1}')
printf "%s\n%s\n%s\n" $rid $svc $w > ANSWER.txt
