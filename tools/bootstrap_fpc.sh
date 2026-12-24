#!/usr/bin/env bash
# Build the Free Pascal 3.2.2 i8086 cross-compiler and its System unit from the distribution's
# sources into .cache/fpc. Needs (Debian/Ubuntu): fp-compiler-3.2.2 fp-units-rtl-3.2.2
# fp-units-base-3.2.2 fpc-source-3.2.2. Takes under a minute. Nothing here is committed.
set -euo pipefail
cd "$(dirname "$0")/.."
version=3.2.2
source=${FPC_SOURCE:-/usr/share/fpcsrc/$version}
host=$(command -v ppcx64) || { echo "bootstrap_fpc: ppcx64 is missing (apt install fp-compiler-$version)" >&2; exit 1; }
[ -f "$source/compiler/pp.pas" ] || { echo "bootstrap_fpc: $source is missing (apt install fpc-source-$version)" >&2; exit 1; }
[ "$("$host" -iV)" = "$version" ] || { echo "bootstrap_fpc: Free Pascal $version is required" >&2; exit 1; }
lib=$(dirname "$(readlink -f "$host")")
out=$PWD/.cache/fpc
[ -x "$out/ppcross8086" ] && [ -f "$out/units/system.ppu" ] && { echo "$out is ready"; exit 0; }
rm -rf "$out"; mkdir -p "$out/hostunits" "$out/units"
cp -r "$source/compiler" "$source/rtl" "$out/"
cd "$out/compiler"
mkdir -p msg; cp "$lib/msg/errore.msg" msg/
units="$lib/units/x86_64-linux"
"$host" -n -v0e "-Fu$units/*" -FE../hostunits utils/msg2inc.pp
../hostunits/msg2inc msg/errore.msg msg msg > /dev/null
"$host" -n -v0e "-Fu$units/*" -di8086 -dNOOPT -Fui8086 -Fux86 -Fusystems -Fii8086 -Fix86 \
    -FU../hostunits -Sc -O2 -o"$out/ppcross8086" pp.pas
cd "$out/rtl/msdos"
"$out/ppcross8086" -n -v0 -Us -Sg -Tmsdos -Cp80286 -WmLarge -O2 -CX -Fu../inc -Fi../inc -Fi../i8086 \
    -Fu../i8086 -Fi. -Fu../objpas -Fi../objpas "-FU$out/units" system.pp
rm -rf "$out/hostunits"
echo "$out is ready: $("$out/ppcross8086" -iV) for $("$out/ppcross8086" -iTP)"
