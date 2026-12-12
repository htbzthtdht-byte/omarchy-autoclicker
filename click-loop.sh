#!/usr/bin/env bash
# Repeat mouse clicks through the local ydotoold socket until stopped.
# Arguments: button interval_ms count jitter_ms hold_ms mode x y
# button: 0 left, 1 right, 2 middle
# count:  0 means keep going until this process is killed
# x/y:    "-" clicks wherever the pointer already is

set -u

button=${1:-0}
interval=${2:-100}
count=${3:-0}
jitter=${4:-0}
hold=${5:-40}
mode=${6:-single}
x=${7:--}
y=${8:--}

die() {
  echo "autoclicker: $*" >&2
  exit 1
}

[[ $button =~ ^[0-9]+$ ]] || die "bad button"
[[ $interval =~ ^[0-9]+$ ]] || die "bad interval"
[[ $count =~ ^[0-9]+$ ]] || die "bad count"
[[ $jitter =~ ^[0-9]+$ ]] || die "bad jitter"
[[ $hold =~ ^[0-9]+$ ]] || die "bad hold"
[[ $mode =~ ^(single|double|hold)$ ]] || die "bad mode"
[[ $x == "-" || $x =~ ^-?[0-9]+$ ]] || die "bad x"
[[ $y == "-" || $y =~ ^-?[0-9]+$ ]] || die "bad y"

if (( interval < 20 || interval > 60000 )); then
  die "interval must be from 20 to 60000 ms"
fi
if (( jitter > 5000 )); then
  die "jitter must be from 0 to 5000 ms"
fi
if (( hold < 1 || hold > 10000 )); then
  die "hold must be from 1 to 10000 ms"
fi
if (( button > 2 )); then
  die "button must be 0, 1, or 2"
fi

command -v ydotool >/dev/null 2>&1 || die "ydotool is not installed. Use Set up ydotool in the panel."

runtime=${XDG_RUNTIME_DIR:-}
socket=""
if [[ -n $runtime && -S $runtime/.ydotool_socket ]]; then
  socket=$runtime/.ydotool_socket
fi
[[ -n $socket ]] || die "ydotoold is not running. Use Set up ydotool in the panel."
export YDOTOOL_SOCKET=$socket

# 0x40 down, 0x80 up, 0xC0 click. Low bits pick the button.
down=$((0x40 | button))
up=$((0x80 | button))
click=$((0xC0 | button))
printf -v down_hex '0x%X' "$down"
printf -v up_hex '0x%X' "$up"
printf -v click_hex '0x%X' "$click"

trap 'exit 0' TERM INT

n=0
while [[ $count -eq 0 || $n -lt $count ]]; do
  if [[ $x != "-" && $y != "-" ]]; then
    ydotool mousemove --absolute "$x" "$y" || die "could not move the pointer"
  fi

  case $mode in
    single)
      ydotool click "$click_hex" || die "click failed"
      ;;
    double)
      ydotool click "$click_hex" "$click_hex" || die "double-click failed"
      ;;
    hold)
      ydotool click -d "$hold" "$down_hex" "$up_hex" || die "hold failed"
      ;;
  esac

  n=$((n + 1))
  extra=0
  if (( jitter > 0 )); then
    extra=$((RANDOM % (jitter + 1)))
  fi
  delay_ms=$((interval + extra))
  sleep "$(printf '%d.%03d' $((delay_ms / 1000)) $((delay_ms % 1000)))"
done

exit 0
