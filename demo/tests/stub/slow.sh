# Test only: answers one HTTP request after 65 seconds, the way a slow application would. It runs under `nc -lk -e` (demo/tests/stub-iris.yml):
# it reads the request up to its empty line, waits, and writes the status for the number it is given (1: 200, 2: 201, 3: 202) with
# a body that names that number, then closes.
n=${1:-1}
while read -r line; do
  [ "$line" = "$(printf '\r')" ] && break
  [ -z "$line" ] && break
done
sleep 65
case $n in
  1) s="200 OK" ;;
  2) s="201 Created" ;;
  *) s="202 Accepted" ;;
esac
body="slow-$n"
printf 'HTTP/1.1 %s\r\nContent-Type: text/plain\r\nContent-Length: %s\r\nConnection: close\r\n\r\n%s' "$s" "${#body}" "$body"
