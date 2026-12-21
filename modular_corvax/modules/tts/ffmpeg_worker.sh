#!/bin/sh
# DreamDaemon hands ffmpeg jobs here because forking the multi-gigabyte server itself stalls the tick
dir=$1
owner=$2

while [ -d "$dir" ] && kill -0 "$owner" 2>/dev/null; do
	for ready in "$dir"/*.job; do
		[ -e "$ready" ] || break
		job=${ready%.job}
		mv "$ready" "$job.run.$$" 2>/dev/null || continue
		sh "$job.cmd" >"$job.out.$$" 2>&1
		echo $? >>"$job.out.$$"
		mv "$job.out.$$" "$job.result"
		rm -f "$job.run.$$" "$job.cmd"
	done
	sleep 0.1
done
