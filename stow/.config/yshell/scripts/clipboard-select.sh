#!/usr/bin/env bash
# Puts the CopyQ history entry whose first line is $1 back on the clipboard
# (and moves it to the top of the history).
[[ $1 ]] || exit 1
exec copyq eval -- '
var wanted = str(arguments[1]);
for (var i = 0; i < size(); ++i)
    if (str(read(i)).split("\n")[0] === wanted) { select(i); break; }
' "$1"
