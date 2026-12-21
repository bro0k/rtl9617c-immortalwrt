#!/bin/sh
set -eu
file=${1:-/usr/share/honk/control.sh}
if [ "$#" -eq 0 ]; then
    grep -Eq '(^|/)sch_ingress\.ko$' "/lib/modules/$(uname -r)/modules.builtin" || {
        echo '未确认内核内置 sch_ingress，未修改'
        exit 1
    }
fi
if grep -q '^module_builtin()' "$file"; then
    echo '已存在内置模块检测，未修改'
    exit 0
fi
test "$(grep -c '^module_loaded() {' "$file")" = 1
tmp=$(mktemp "$file.XXXXXX")
trap 'rm -f "$tmp"' EXIT
awk '
/^module_loaded\(\) \{/ {
    print "module_builtin() {"
    print "    local list name"
    print "    list=/lib/modules/$(uname -r)/modules.builtin"
    print "    [ -r \"$list\" ] || return 1"
    print "    name=$(echo \"$1\" | tr _ -)"
    print "    grep -Eq \"(^|/)($1|$name)[.]ko$\" \"$list\""
    print "}"
    print ""
    print
    print "    module_builtin \"$1\" && return 0"
    next
}
{print}
' "$file" > "$tmp"
sh -n "$tmp"
grep -Fq 'module_builtin "$1" && return 0' "$tmp"
chmod 755 "$tmp"
if [ "$#" -eq 0 ]; then
    cp -p "$file" "$file.bak"
fi
mv "$tmp" "$file"
echo 'Honk 内置模块检测已修复'
