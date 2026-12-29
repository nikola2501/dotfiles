#!/bin/sh
# screenshot.sh oblast|ekran : sacuva sliku u ~/Pictures i stavi je u clipboard
case $1 in oblast) m=-r ;; *) m=-f ;; esac
mkdir -p "$HOME/Pictures"
f="$HOME/Pictures/screenshot-$(date +%Y%m%d-%H%M%S).png"
xfce4-screenshooter $m -s "$f"
[ -s "$f" ] && xclip -selection clipboard -t image/png -i "$f"
