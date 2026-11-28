#!/usr/bin/env bash
#
# Everything, in the order that fails fastest.
#
# The build is universal on purpose. An arm64-only bundle builds and tests
# perfectly well here and then fails to load in an Intel Resolume, and the build
# log calls it a success either way -- so the architecture is checked with lipo,
# never with the log.
#
#     tools/verify.sh [BUILD_DIR]
#
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="${1:-$REPO/build-verify}"

cd "$REPO"

# oxbow, the FFGL test host. It sits beside this repo's checkout -- and from
# a git worktree `..` is the worktrees folder, not Projects/resolume, so the
# main checkout is found through git's common dir as well. OXBOW names the
# binary outright.
OXBOW_REPO=""
for candidate in "$REPO/../oxbow" \
                 "$(dirname "$(git -C "$REPO" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)")/../oxbow"; do
	if [ -d "$candidate/build" ]; then
		OXBOW_REPO="$candidate"
		break
	fi
done
OXBOW_REPO="${OXBOW_REPO:-$REPO/../oxbow}"

step() { printf '\n\033[1m== %s\033[0m\n' "$1"; }
fail() { printf '\033[31mFAIL\033[0m %s\n' "$1"; exit 1; }

#---------------------------------------------------------------------------
# Every shader, through a real GLSL compiler, before a host has to find out.
#
# A shader that will not compile presents to an operator as "the effect does
# nothing", with the real message buried in the diagnostics log -- so without
# this it is caught at run time, in a host, or not at all.
#
# --target-env=opengl4.5 with -fauto-map-locations: glslc targets SPIR-V, which
# demands an explicit layout( location ) on every uniform and varying. Those are
# Vulkan rules and not GLSL ones, and without the flag every shader "fails" for
# reasons that have nothing to do with the code.
#
# glslc is optional -- `brew install shaderc` -- so a machine without it skips
# rather than fails.
#---------------------------------------------------------------------------
shaders_compile() {
	local dir bad=0 n=0 shader

	if ! command -v glslc >/dev/null 2>&1; then
		printf '   skipped: glslc not installed (brew install shaderc)\n'
		return 0
	fi

	dir="$( mktemp -d )"

	python3 - "$dir" <<'SHADERS_PY'
import re, sys, pathlib
out = pathlib.Path( sys.argv[ 1 ] )

# Where this repo keeps its GLSL.
FILES = [
	"source/Shaders.cpp",
]

# The effect build, which Shunt.cpp splices into both fragment passes.
VARIANTS = {
	"kBackgroundFragmentShader": [
		( "effect", "#define SHUNT_EFFECT 1\n" ),
	],
	"kShapeFragmentShader": [
		( "effect", "#define SHUNT_EFFECT 1\n" ),
	],
}

named, unnamed = {}, []
for f in FILES:
	text = pathlib.Path( f ).read_text()
	for m in re.finditer( r'(?:(\w+)\s*(?:\[\s*\])?\s*=\s*)?R"\((.*?)\)"', text, re.S ):
		if m.group( 1 ): named[ m.group( 1 ) ] = m.group( 2 )
		else:            unnamed.append( m.group( 2 ) )
	for m in re.finditer( r'(\w+)\s*=\s*((?:"(?:[^"\\\n]|\\.)*"\s*)+);', text ):
		named.setdefault( m.group( 1 ), "".join(
			s.encode().decode( "unicode_escape" )
			for s in re.findall( r'"((?:[^"\\\n]|\\.)*)"', m.group( 2 ) ) ) )

def emit( name, body ):
	# The vertex shader is the one that writes gl_Position; everything else is a
	# fragment shader. glslc takes the stage from the extension.
	ext = ".vert" if re.search( r"\bgl_Position\s*=", body ) else ".frag"
	( out / ( name + ext ) ).write_text( body )

for name, body in named.items():
	if body.lstrip().startswith( "#version" ) and "void main" in body:
		emit( name, body )
		for label, defines in VARIANTS.get( name, [] ):
			# The plugin splices these in after the #version line, which has to
			# stay first. Each build is a separate compile and can fail alone.
			head, rest = body.split( "\n", 1 )
			emit( name + "_" + label, head + "\n" + defines + rest )
SHADERS_PY

	for shader in "$dir"/*.vert "$dir"/*.frag; do
		[ -e "$shader" ] || continue
		n=$(( n + 1 ))
		if ! glslc --target-env=opengl4.5 -fauto-map-locations \
			   "$shader" -o /dev/null 2>"$dir/err"; then
			printf '   %s does not compile\n' "$( basename "$shader" )"
			sed "s|$dir/||; s|^|      |" "$dir/err"
			bad=$(( bad + 1 ))
		fi
	done

	if [ "$n" -eq 0 ]; then
		# No shaders at all is a FAILURE, not a pass. It means the extraction
		# above has lost track of where this repo keeps its GLSL, and a check
		# that silently looks at nothing is worse than no check.
		printf '   no shaders were extracted -- the extraction has gone stale\n'
		rm -rf "$dir"
		return 1
	fi

	if [ "$bad" -eq 0 ]; then
		printf '   %d shaders, all compile\n' "$n"
	fi
	rm -rf "$dir"
	return "$bad"
}

#---------------------------------------------------------------------------
step "Shaders"
#---------------------------------------------------------------------------
shaders_compile || fail "a shader does not compile"

#---------------------------------------------------------------------------
step "Submodule"
#---------------------------------------------------------------------------
if [[ ! -f external/ffgl/CMakeLists.txt ]]; then
	fail "FFGL SDK missing -- run: git submodule update --init --recursive"
fi
echo "ok   FFGL SDK present at $(git -C external/ffgl rev-parse --short HEAD)"

#---------------------------------------------------------------------------
step "Build (universal)"
#---------------------------------------------------------------------------
cmake -B "$BUILD" -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build "$BUILD" -j"$(sysctl -n hw.ncpu)" >/dev/null
echo "ok   built"

#---------------------------------------------------------------------------
step "Bundles"
#---------------------------------------------------------------------------
for name in "Shunt" "Shunt Mask"; do
	binary="$BUILD/$name.bundle/Contents/MacOS/$name"

	[[ -f "$binary" ]] || fail "$name: no binary at $binary"

	# Universal. The failure this catches ships a plugin that simply does not
	# appear in half the Resolume installs it is given to.
	arches="$(lipo -archs "$binary")"
	[[ "$arches" == *arm64* ]]  || fail "$name: no arm64 slice (got: $arches)"
	[[ "$arches" == *x86_64* ]] || fail "$name: no x86_64 slice (got: $arches)"

	# The entry point. Captured, then matched from a herestring -- never
	# `nm ... | grep -q`. Under `set -o pipefail` a `grep -q` that finds its
	# match exits immediately, the writer upstream takes SIGPIPE, and the
	# PIPELINE reports failure even though the symbol is there. It is
	# output-size dependent, so it fires on the bigger binary first and looks
	# intermittent. A herestring is not a pipeline, so nothing can SIGPIPE.
	symbols=$( nm -gU "$binary" 2>/dev/null || true )
	grep -q '_plugMain' <<<"$symbols" || fail "$name: plugMain not exported"

	# The name field is 16 bytes and is NOT null-terminated, so a host reads
	# whatever follows a name that overruns it. Both of ours fit; this is what
	# says so if one is ever renamed.
	plist="$BUILD/$name.bundle/Contents/Info.plist"
	[[ -f "$plist" ]] || fail "$name: no Info.plist"
	/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$plist" >/dev/null \
		|| fail "$name: Info.plist has no bundle identifier"

	codesign --force --sign - "$BUILD/$name.bundle" 2>/dev/null \
		|| fail "$name: will not ad-hoc sign"

	echo "ok   $name: $arches, plugMain exported, signs"
done

#---------------------------------------------------------------------------
step "Checks"
#---------------------------------------------------------------------------
# The ones that need no GL come first: they are seconds rather than minutes,
# and --tile is the one that proves the invariant the whole design rests on.
# --diag runs alone because it times the first constructors in the process.
"$BUILD/shtest" --diag
"$BUILD/shtest" --clock
"$BUILD/shtest" --speed
"$BUILD/shtest" --late
"$BUILD/shtest" --presets
"$BUILD/shtest" --names
"$BUILD/shtest" --tile

# Then the rendered ones, which measure the picture rather than the maths.
"$BUILD/shtest" --place
"$BUILD/shtest" --gap
"$BUILD/shtest" --travel
"$BUILD/shtest" --dwell
"$BUILD/shtest" --order
"$BUILD/shtest" --round
"$BUILD/shtest" --mask

# 0.2.0, from the first field report: the source's Output group, lanes per set,
# drop shadows, and pictures on the shapes.
"$BUILD/shtest" --matte
"$BUILD/shtest" --lanes
"$BUILD/shtest" --shadow
"$BUILD/shtest" --image

# What the host does with the picture and with its own GL context: straight
# alpha out of the source and premultiplied out of the effect, and every piece
# of GL state put back as it was found.
"$BUILD/shtest" --alpha
"$BUILD/shtest" --glstate

#---------------------------------------------------------------------------
step "Repeat draws"
#---------------------------------------------------------------------------
# Resolume draws every instant two or more times (preview, output, thumbnails)
# at the same host time. A shape's place is a pure function of the clock, so a
# frame drawn three times must be byte for byte the frame drawn once -- in Free,
# Beat and Bar, across a Speed change, and through the effect. This is what
# says so if anything stepped per call (a smoother, a feedback buffer) creeps in.
repeat_dir="$( mktemp -d )"
python3 - "$repeat_dir/clip.rgba" <<'CLIP_PY'
import sys
w, h, n = 160, 90, 48
out = bytearray()
for f in range( n ):
	for y in range( h ):
		for x in range( w ):
			# Half opaque and half see-through, so the effect's alpha is in it.
			a = 255 if x < w // 2 else 128
			out += bytes( ( ( x * 255 ) // ( w - 1 ), ( y * 255 ) // ( h - 1 ), ( f * 5 ) & 255, a ) )
open( sys.argv[ 1 ], "wb" ).write( out )
CLIP_PY
printf '0  Speed  0.5\n20  Speed  0.5\n21  Speed  0.8\n47  Speed  0.8\n' >"$repeat_dir/cues.txt"

repeat_once_thrice() {
	local label="$1"; shift
	"$BUILD/shtest" --pipe --size 160x90 --fps 50 --script "$repeat_dir/cues.txt" "$@" --repeat 1 \
		<"$repeat_dir/clip.rgba" >"$repeat_dir/once.rgba"
	"$BUILD/shtest" --pipe --size 160x90 --fps 50 --script "$repeat_dir/cues.txt" "$@" --repeat 3 \
		<"$repeat_dir/clip.rgba" >"$repeat_dir/thrice.rgba"
	[[ -s "$repeat_dir/once.rgba" ]] || fail "repeat draws, $label: no frames came out"
	cmp -s "$repeat_dir/once.rgba" "$repeat_dir/thrice.rgba" \
		|| fail "repeat draws, $label: three draws of each frame differ from one"
	echo "ok   $label: 48 frames drawn three times are the frames drawn once"
}
repeat_once_thrice "source, Free"
repeat_once_thrice "source, Beat" --set "Sync=1"
repeat_once_thrice "source, Bar"  --set "Sync=2"
repeat_once_thrice "effect, Reveal" --effect --set "Mask Mode=1"
rm -rf "$repeat_dir"

#---------------------------------------------------------------------------
step "Dead controls"
#---------------------------------------------------------------------------
# The only thing that catches a uniform whose name does not match the C++.
python3 tools/sweep.py --build "$(basename "$BUILD")"

#---------------------------------------------------------------------------
step "In a real FFGL host"
#---------------------------------------------------------------------------
# oxbow is an FFGL host: it loads the bundle the way Resolume does, reads the
# name, id and type out of the plugin's own registration, and renders frames
# through plugMain. Everything above this line runs the plugin CLASS; this is
# the only step that runs the BUNDLE.
#
# Optional, because it lives in a sibling repo -- but its absence is reported
# rather than passed over in silence.
OXBOW="${OXBOW:-$OXBOW_REPO/build/oxbow}"
if [[ -x "$OXBOW" ]]; then
	for name in "Shunt" "Shunt Mask"; do
		"$OXBOW" probe "$BUILD/$name.bundle" || fail "$name: oxbow could not probe it"
	done
	"$OXBOW" selftest "$BUILD/Shunt Mask.bundle" || fail "Shunt Mask: oxbow selftest failed"
else
	echo "skipped: no oxbow at $OXBOW"
fi

#---------------------------------------------------------------------------
step "Browser demo"
#---------------------------------------------------------------------------
# demo/plugin.js carries this repo's shader text a second time, because a web
# page cannot include a C++ file. A change to Shaders.cpp that is not mirrored
# there is invisible until the demo behaves unlike the plugin, so compare them
# character for character.
python3 demo/tools/check_shaders.py

#---------------------------------------------------------------------------
step "Arena presets"
#---------------------------------------------------------------------------
# Resolume's own preset menu. presets/arena.json is generated from
# source/Presets.h by tools/arena_presets_table.py (plus presets/arena-extra.json),
# and the XML CMake compiles in is built from it by the fleet kit in
# stoatworks-backend/resolume-presets. The kit lives outside this repo, so a
# machine without the backend checkout skips that half.
python3 tools/arena_presets_table.py --check || fail "presets/arena.json is stale: run tools/arena_presets_table.py"
KIT="${ARENA_PRESETS_KIT:-$HOME/Projects/infrastructure/stoatworks-backend/resolume-presets/arena_presets.py}"
if [[ ! -f "$KIT" ]]; then
	printf '   skipped: no kit at %s -- presets/arena/**.xml is UNCHECKED\n' "$KIT"
elif python3 "$KIT" build . --check >/dev/null 2>&1; then
	echo "   presets/arena/**.xml agrees with presets/arena.json"
else
	fail "presets/arena/**.xml is stale: run $KIT build ."
fi

printf '\n\033[32mall green\033[0m\n'
