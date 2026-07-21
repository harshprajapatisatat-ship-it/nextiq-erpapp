#!/usr/bin/env bash
#
# Build the Next.js marketing site and install its output into the Frappe app.
#
#   bash apps/nextiq/run_build.sh
#
# Frappe Cloud runs `bench build` (esbuild), never `next build`, so the export
# is committed into this repo as an artifact. Re-run this and commit the result
# after ANY change under frontend/, or the deployed site stays stale.
set -euo pipefail

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FRONTEND="$APP_DIR/frontend"
DEST="$APP_DIR/nextiq/public/frontend"

# Next 16 needs Node >= 20; the system node in this WSL image is 18.
if [ -s "$HOME/.nvm/nvm.sh" ]; then
	# shellcheck disable=SC1091
	. "$HOME/.nvm/nvm.sh"
	nvm use 24 >/dev/null
fi

echo "==> node $(node -v)"

cd "$FRONTEND"
[ -d node_modules ] || npm install
npm run build

# The whole export ships as-is: nextiq.renderers.NextExportPage serves every
# file under here, so HTML, JS, CSS and media all live together and none of it
# is subject to StaticPage's file-type rules or Jinja parsing.
echo "==> installing export"
rm -rf "$DEST"
mkdir -p "$(dirname "$DEST")"
cp -r "$FRONTEND/out" "$DEST"

echo "==> done: $DEST"
du -sh "$DEST"
echo
echo "Next: bench --site <site> clear-cache && restart bench"
