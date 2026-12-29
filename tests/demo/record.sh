#!/bin/bash
# Films demo clips and joins them into one mp4.
# Usage: tests/demo/record.sh <out.mp4> <script.gd> <clip>...   (GODOT names the engine)
set -u
out=$1; script=$2; shift 2
godot=${GODOT:-$HOME/bin/godot}; dir=$(mktemp -d); fps=30
film() {
	xvfb-run -a -s "-screen 0 1280x960x24" "$godot" --path . --rendering-method gl_compatibility --rendering-driver opengl3 \
		--resolution 1280x720 --fixed-fps $fps --write-movie "$dir/$1.avi" -s "$script" -- "$1" > "$dir/$1.log" 2>&1
	from=$(awk '/^ACTION/{print $2}' "$dir/$1.log"); to=$(awk '/^CUT/{print $2}' "$dir/$1.log")
	if [ -z "$from" ] || [ -z "$to" ]; then echo "$1 failed"; grep -A3 "SCRIPT\|ERROR" "$dir/$1.log" | head; return 1; fi
	ffmpeg -v error -y -ss "$(bc -l <<< "$from/$fps")" -i "$dir/$1.avi" -t "$(bc -l <<< "($to-$from)/$fps")" \
		-c:v libx264 -crf 21 -pix_fmt yuv420p -c:a aac -b:a 128k -ar 44100 "$dir/$1.mp4"
	echo "$1: $((($to-$from)/fps)) s"
}
for clip in "$@"; do
	film "$clip" &
	while [ "$(jobs -rp | wc -l)" -ge 3 ]; do wait -n; done
done
wait
for clip in "$@"; do echo "file '$dir/$clip.mp4'"; done > "$dir/list.txt"
ffmpeg -v error -y -f concat -safe 0 -i "$dir/list.txt" -c copy -movflags +faststart "$out" && ls -la "$out"
