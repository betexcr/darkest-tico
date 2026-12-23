#!/usr/bin/env bash
# P8-01: export the release builds (doc 10 "Builds", doc 14 §2.7).
#
#   tools/build.sh [--templates-dir DIR] [--only linux|windows|macos] [--godot PATH] [--no-smoke]
#
# - Fetches the official export templates for the Godot version in use into DIR (default:
#   where Godot looks: ~/.local/share/godot/export_templates/<ver>, or
#   %APPDATA%/Godot/export_templates/<ver> on Windows), unless they are there.
#   With another DIR, the default place becomes a symlink to it.
# - Imports the project (the *.import files are not in git), writes the texture import settings
#   from data/perf_budget.json (tools/texture_import.py, P7-06) and imports again what changed,
#   then runs --export-release for each preset in export_presets.cfg into build/<platform>/.
# - The Windows file/product version fields are synced from application/config/version in
#   project.godot first (Windows wants four numbers: 0.7.0-beta -> 0.7.0.0; macOS three: 0.7.0).
# - Works on Linux and in Git Bash on Windows (P8-09). The macOS build (P8-12) is a zip with the
#   universal .app, signed ad hoc by Godot itself; it can only be started on a Mac, so
#   .github/workflows/release.yml does that.
# - The build for the system it runs on is then started headless with `-- --smoke`
#   (scripts/bootstrap/smoke_check.gd: every data file in the pack, title, town, one expedition
#   played to its end). A failure, SCRIPT ERROR or missing file fails the build. --no-smoke skips
#   it. (Release templates ignore `-s`, so tests/smoke_expedition.gd can't run on a build.)
# - Prints the size of each build.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT:-godot}"
TEMPLATES_DIR=""
ONLY=""
SMOKE=1
case "$(uname -s)" in
	MINGW*|MSYS*|CYGWIN*)
		HOST=windows
		TEMPLATES_ROOT="$(cygpath -u "$APPDATA")/Godot/export_templates" ;;
	*)
		HOST=linux
		TEMPLATES_ROOT="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates" ;;
esac

while [[ $# -gt 0 ]]; do
	case "$1" in
		--templates-dir) TEMPLATES_DIR="$2"; shift 2 ;;
		--only) ONLY="$2"; shift 2 ;;
		--godot) GODOT="$2"; shift 2 ;;
		--no-smoke) SMOKE=0; shift ;;
		-h|--help) sed -n '2,22p' "$0"; exit 0 ;;
		*) echo "build.sh: unknown argument $1" >&2; exit 2 ;;
	esac
done

command -v "$GODOT" >/dev/null 2>&1 || { echo "build.sh: Godot not found ($GODOT); pass --godot PATH or set GODOT" >&2; exit 2; }

# "4.7.2.stable.official.ed1daf0bf" -> 4.7.2.stable (template folder) / 4.7.2-stable (release tag)
GODOT_VER="$("$GODOT" --version | head -n1 | cut -d. -f1-4)"
case "$GODOT_VER" in
	*.*.*.*) ;;
	*) echo "build.sh: cannot read the Godot version ($GODOT_VER)" >&2; exit 2 ;;
esac
TAG="${GODOT_VER%.*}-${GODOT_VER##*.}"
# 4.7.0 releases are tagged "4.7-stable".
TAG="${TAG/.0-/-}"
DEFAULT_DIR="$TEMPLATES_ROOT/$GODOT_VER"
TEMPLATES_DIR="${TEMPLATES_DIR:-$DEFAULT_DIR}"

# --- Templates -----------------------------------------------------------------------------
need_templates() {
	[[ -f "$TEMPLATES_DIR/version.txt" ]] || return 0
	for f in linux_release.x86_64 windows_release_x86_64.exe macos.zip; do
		[[ -f "$TEMPLATES_DIR/$f" ]] || return 0
	done
	return 1
}

if need_templates; then
	mkdir -p "$TEMPLATES_DIR"
	TPZ="$TEMPLATES_DIR/Godot_v${TAG}_export_templates.tpz"
	URL="https://github.com/godotengine/godot/releases/download/${TAG}/Godot_v${TAG}_export_templates.tpz"
	if [[ ! -f "$TPZ" ]]; then
		echo "== Downloading export templates $TAG (about 1.3 GB)"
		curl -fL --retry 5 --retry-all-errors -C - -o "$TPZ.part" "$URL"
		mv "$TPZ.part" "$TPZ"
	fi
	echo "== Extracting the desktop templates into $TEMPLATES_DIR"
	# Only what these presets use; the rest (Android, iOS, web, 32-bit, ARM) is ~1 GB.
	unzip -o -j -q "$TPZ" templates/version.txt templates/icudt_godot.dat templates/macos.zip \
		'templates/linux_*.x86_64' 'templates/windows_*_x86_64*.exe' \
		-d "$TEMPLATES_DIR"
	[[ "$(cat "$TEMPLATES_DIR/version.txt")" == "$GODOT_VER" ]] || { echo "build.sh: templates are $(cat "$TEMPLATES_DIR/version.txt"), Godot is $GODOT_VER" >&2; exit 1; }
	rm -f "$TPZ"
fi

if [[ "$(cd "$TEMPLATES_DIR" && pwd -P)" != "$(mkdir -p "$DEFAULT_DIR" 2>/dev/null; cd "$DEFAULT_DIR" && pwd -P)" ]]; then
	# Godot only looks in the default place: point it at the cache.
	if [[ -L "$DEFAULT_DIR" || -z "$(ls -A "$DEFAULT_DIR" 2>/dev/null)" ]]; then
		rm -rf "$DEFAULT_DIR"
		ln -s "$(cd "$TEMPLATES_DIR" && pwd -P)" "$DEFAULT_DIR"
		echo "== $DEFAULT_DIR -> $TEMPLATES_DIR"
	else
		echo "build.sh: $DEFAULT_DIR already holds templates; using those" >&2
	fi
fi

# --- Version -------------------------------------------------------------------------------
# (tr: a Windows checkout may have CRLF line ends.)
VERSION="$(tr -d '\r' <"$ROOT/project.godot" | sed -n 's/^config\/version="\(.*\)"$/\1/p')"
[[ -n "$VERSION" ]] || { echo "build.sh: no application/config/version in project.godot" >&2; exit 1; }
NUM="${VERSION%%-*}"
NUM="${NUM%%+*}"
IFS=. read -r V1 V2 V3 V4 <<<"$NUM"
WINVER="${V1:-0}.${V2:-0}.${V3:-0}.${V4:-0}"
sed -i \
	-e "s/^application\/file_version=.*/application\/file_version=\"$WINVER\"/" \
	-e "s/^application\/product_version=.*/application\/product_version=\"$WINVER\"/" \
	-e "s/^application\/file_description=.*/application\/file_description=\"Darkest Tico $VERSION\"/" \
	-e "s/^application\/short_version=.*/application\/short_version=\"${V1:-0}.${V2:-0}.${V3:-0}\"/" \
	-e "s/^application\/version=.*/application\/version=\"${V1:-0}.${V2:-0}.${V3:-0}\"/" \
	"$ROOT/export_presets.cfg"
echo "== Darkest Tico $VERSION (Windows $WINVER), Godot $GODOT_VER"

# --- Export --------------------------------------------------------------------------------
mkdir -p "$ROOT/build"
touch "$ROOT/build/.gdignore"  # the editor must not scan or import the builds
echo "== Importing"
"$GODOT" --headless --path "$ROOT" --import >/dev/null 2>&1 || true
# P7-06: the texture import settings (data/perf_budget.json `textures`; *.import is not in
# git), then a second import for the pictures whose settings changed.
TEX_OUT="$(python3 "$ROOT/tools/texture_import.py")"
echo "$TEX_OUT"
if [[ "$TEX_OUT" != *" 0 .import files rewritten"* ]]; then
	"$GODOT" --headless --path "$ROOT" --import >/dev/null 2>&1 || true
fi

declare -A PRESET=( [windows]="Windows Desktop" [linux]="Linux" [macos]="macOS" )
declare -A OUT=( [windows]="windows/DarkestTico.exe" [linux]="linux/DarkestTico.x86_64" [macos]="macos/DarkestTico.zip" )
PLATFORMS=(windows linux macos)
[[ -n "$ONLY" ]] && PLATFORMS=("$ONLY")

for p in "${PLATFORMS[@]}"; do
	[[ -n "${PRESET[$p]:-}" ]] || { echo "build.sh: unknown platform $p (linux|windows|macos)" >&2; exit 2; }
	out="$ROOT/build/${OUT[$p]}"
	rm -rf "$(dirname "$out")"
	mkdir -p "$(dirname "$out")"
	echo "== Exporting ${PRESET[$p]} -> build/${OUT[$p]}"
	log="$ROOT/build/export_$p.log"
	if ! "$GODOT" --headless --path "$ROOT" --export-release "${PRESET[$p]}" "$out" >"$log" 2>&1 || [[ ! -f "$out" ]]; then
		tail -n 30 "$log" >&2
		echo "build.sh: export ${PRESET[$p]} failed (log: build/export_$p.log)" >&2
		exit 1
	fi
	if grep -E "SCRIPT ERROR|^ERROR:" "$log" >&2; then
		echo "build.sh: export ${PRESET[$p]} printed errors (log: build/export_$p.log)" >&2
		exit 1
	fi
done

# --- Smoke (only the build this system can run) --------------------------------------------
if [[ "$SMOKE" == 1 && " ${PLATFORMS[*]} " == *" $HOST "* ]]; then
	bin="$ROOT/build/${OUT[$HOST]}"
	# Godot's own leak report at quit ("... at exit", "leaked") is not a failure.
	bad='SCRIPT ERROR|Parse Error|^ERROR:|not found|Cannot open|Failed loading|No loader found'
	errors() { grep -E "$bad" "$1" | grep -vE 'at exit|leaked' >&2; }
	echo "== Smoke ($HOST): -- --smoke (data files, title, town, one expedition)"
	log="$ROOT/build/smoke.log"
	if ! "$bin" --headless -- --smoke >"$log" 2>&1 || errors "$log"; then
		tail -n 30 "$log" >&2
		echo "build.sh: smoke failed (log: build/smoke.log)" >&2
		exit 1
	fi
	grep -E "^SMOKE" "$log" | tail -n 3
fi

# --- Sizes ---------------------------------------------------------------------------------
echo "== Builds ($VERSION)"
for p in "${PLATFORMS[@]}"; do
	(cd "$ROOT/build" && du -sh "$(dirname "${OUT[$p]}")" && ls -l "$(dirname "${OUT[$p]}")" | tail -n +2)
done
