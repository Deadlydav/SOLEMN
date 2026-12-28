ip=$(grep "Accepted password" auth.log | head -1 | grep -oE 'from [0-9.]+' | cut -d' ' -f2)
u=$(grep "Accepted password" auth.log | head -1 | sed -E 's/.*for ([^ ]+) from.*/\1/')
n=$(grep -c "Failed password .* from $ip " auth.log); printf "%s\n%s\n%s\n" $ip $u $n > ANSWER.txt
