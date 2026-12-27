#!/bin/sh
# Run one of the Blender-based kits with clean output and a real exit code:
#   sh tools/bl.sh skinkit  art/recipes/foo.py [name ...]
#   sh tools/bl.sh modelkit art/model_src/foo.py [name ...] [--preview art/previews]
here=$(cd "$(dirname "$0")" && pwd -W 2>/dev/null || pwd); kit=$1; shift
case "$kit" in *.py) ;; *) kit="$here/$kit.py";; esac
out=$(blender -b --factory-startup --python-exit-code 1 -P "$kit" -- "$@" 2>&1); code=$?
printf '%s\n' "$out" | grep -vE '^(Blender [0-9]|Blender quit|Saved:|Time:|$)|^ *Time:|render .*Saved|ImageBuf|retrieved via'
exit $code
