#!/bin/sh
# Run by iris-main as `--after` in the daily install's one-off container, as the instance's user, once IRIS has initialized its
# data folder on the new volume. The host mounts the verified copy of the dataset's upstream files read-only at /opt/demo/upstream
# and passes the dataset's name as DEMO_DATASET_ID.
#
# It copies those files into /durable/iris/mgr/ocudocket/fetched/<id>/upstream/, the folder the instance's own install fetches
# into, and then sends TERM to process 1, as the instance's after-start command does when its install is done. It writes
# nowhere else, opens no IRIS session and sets nothing in IRIS. The install that follows checks each file's SHA-256 against the
# manifest before it uses the file.
#
# DEMO_SEED_DURABLE, DEMO_SEED_SOURCE and DEMO_SEED_PID (default /durable, /opt/demo/upstream and 1) exist only so that a test can
# supply its own folders and a process of its own to stop.
#
# Exit codes: 0 when the files were copied and the stop was sent; 1 otherwise (the name is not a plain name, the source or the
# initialized data folder is missing, the copy failed, or the stop could not be sent). A non-zero exit makes iris-main stop IRIS.
id=${DEMO_DATASET_ID:-}
case $id in
  [A-Za-z0-9]*) ;;
  *) exit 1 ;;
esac
case $id in
  *[!A-Za-z0-9_-]*) exit 1 ;;
esac
durable=${DEMO_SEED_DURABLE:-/durable}
source_dir=${DEMO_SEED_SOURCE:-/opt/demo/upstream}
stop_pid=${DEMO_SEED_PID:-1}
[ -d "$durable/iris/mgr" ] || exit 1
[ -d "$source_dir" ] || exit 1
target=$durable/iris/mgr/ocudocket/fetched/$id/upstream
mkdir -p "$target" || exit 1
cp -R "$source_dir/." "$target/" || exit 1
kill -TERM "$stop_pid" || exit 1
exit 0
