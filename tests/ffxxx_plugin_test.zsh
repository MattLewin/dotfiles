#!/usr/bin/env zsh -f
# Tests for zsh/dot-zsh/plugins/ffxxx.plugin.zsh. ffmpeg, ffplay and ffprobe
# are fake executables that log their arguments; the fake ffprobe reports AV1
# for any input whose name contains "av1". Run with `make test`.

source "${0:A:h}/../zsh/dot-zsh/plugins/ffxxx.plugin.zsh"

failures=0
check() {
    local name=$1; shift
    if "$@"; then
        print "ok   - $name"
    else
        print "FAIL - $name"
        (( failures++ ))
    fi
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
log="$tmp/log"

for tool in ffmpeg ffplay; do
    print -r -- "#!/bin/sh
echo \"$tool \$*\" >>\"$log\"" >"$tmp/$tool"
done
print -r -- "#!/bin/sh
echo \"ffprobe \$*\" >>\"$log\"
for a in \"\$@\"; do last=\$a; done
case \$last in *av1*) echo av1 ;; *) echo h264 ;; esac" >"$tmp/ffprobe"
chmod +x "$tmp"/ff*
path=("$tmp" /usr/bin /bin); rehash

cd "$tmp"
touch clip-av1.mkv clip.mp4 -- -dash-av1.mkv

ran() { rm -f "$log"; "$@" >/dev/null 2>&1; }
last_call() { grep -v '^ffprobe -v error' "$log" | tail -n 1; }
probed() { grep -q '^ffprobe -v error' "$log"; }

# --- ffmpeg: first -i input decides ---

ran ffmpeg -i clip-av1.mkv out.mp4
check "ffmpeg adds libdav1d for an AV1 input" test "$(last_call)" = "ffmpeg -hide_banner -c:v libdav1d -i clip-av1.mkv out.mp4"

ran ffmpeg -i clip.mp4 out.mkv
check "ffmpeg leaves other inputs alone" test "$(last_call)" = "ffmpeg -hide_banner -i clip.mp4 out.mkv"

ran ffmpeg -y -i clip-av1.mkv -i clip.mp4 out.mkv
check "ffmpeg checks only the first input" test "$(last_call)" = "ffmpeg -hide_banner -c:v libdav1d -y -i clip-av1.mkv -i clip.mp4 out.mkv"

ran ffmpeg -version
check "ffmpeg without -i just hides the banner" test "$(last_call)" = "ffmpeg -hide_banner -version"
check "ffmpeg without -i doesn't probe" eval '! probed'

ran ffmpeg -i
check "ffmpeg with a trailing -i doesn't probe" eval '! probed'

# --- ffplay: -i input, else first positional file or URL ---

ran ffplay clip-av1.mkv
check "ffplay adds libdav1d for an AV1 file" test "$(last_call)" = "ffplay -hide_banner -vcodec libdav1d clip-av1.mkv"

ran ffplay -fs clip.mp4
check "ffplay leaves other files alone" test "$(last_call)" = "ffplay -hide_banner -fs clip.mp4"

ran ffplay -i clip-av1.mkv
check "ffplay honors -i" test "$(last_call)" = "ffplay -hide_banner -vcodec libdav1d -i clip-av1.mkv"

ran ffplay https://example.com/stream-av1.mkv
check "ffplay probes a URL" test "$(last_call)" = "ffplay -hide_banner -vcodec libdav1d https://example.com/stream-av1.mkv"

ran ffplay -- -dash-av1.mkv
check "ffplay takes the input after --" test "$(last_call)" = "ffplay -hide_banner -vcodec libdav1d -- -dash-av1.mkv"

ran ffplay notafile-av1
check "ffplay doesn't probe a name that isn't a file or URL" eval '! probed'

# --- ffprobe ---

ran ffprobe clip.mp4
check "ffprobe hides the banner" test "$(last_call)" = "ffprobe -hide_banner clip.mp4"

(( failures == 0 )) || { print "$failures test(s) failed"; exit 1; }
