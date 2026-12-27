#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
PORT="${PORT:-3000}"
BUILD_DIR="$PROJECT_DIR/dist"

run_timed() {
  /usr/bin/time -p "$@"
}

run_timed test -f "$PROJECT_DIR/public/index.html"
run_timed mkdir -p "$BUILD_DIR"
run_timed cp -R "$PROJECT_DIR/public/." "$BUILD_DIR/"

# If a package manifest is added later, honor its normal install/build flow.
if [[ -f "$PROJECT_DIR/package.json" ]]; then
  run_timed npm install
  has_build="$(run_timed node -e "const p=require('./package.json'); process.stdout.write(p.scripts?.build ? 'yes' : 'no')")"
  if [[ "$has_build" == yes ]]; then
    run_timed npm run build
    if [[ -d "$PROJECT_DIR/dist" ]]; then BUILD_DIR="$PROJECT_DIR/dist"; fi
  fi
fi

run_timed test -f "$BUILD_DIR/index.html"
WEB_META_DIR="${OPENCODE_WEB_DIR:-/home/runner/work/_temp/omgithub-web}"
run_timed mkdir -p "$WEB_META_DIR"
run_timed node -e 'const fs=require("node:fs"); const p=process.argv[1]; const dir=process.argv[2]; fs.writeFileSync(p, JSON.stringify({project:process.argv[3],directory:dir}, null, 2)+"\n")' \
  "$WEB_META_DIR/deployment-output.json" "$BUILD_DIR" "$PROJECT_DIR"

export PORT BUILD_DIR
run_timed node -e '
const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const root = path.resolve(process.env.BUILD_DIR);
const types = {".html":"text/html; charset=utf-8", ".css":"text/css; charset=utf-8", ".js":"text/javascript; charset=utf-8", ".json":"application/json; charset=utf-8", ".svg":"image/svg+xml", ".png":"image/png", ".jpg":"image/jpeg", ".ico":"image/x-icon"};
http.createServer((req,res) => {
  let requested;
  try { requested = decodeURIComponent(new URL(req.url, "http://localhost").pathname); }
  catch { res.writeHead(400); return res.end("Bad request"); }
  let file = path.resolve(root, "." + requested);
  if (!file.startsWith(root + path.sep) && file !== root) { res.writeHead(403); return res.end("Forbidden"); }
  if (requested.endsWith("/")) file = path.join(file, "index.html");
  fs.stat(file, (err, stat) => {
    if (err || !stat.isFile()) { res.writeHead(404); return res.end("Not found"); }
    res.writeHead(200, {"Content-Type": types[path.extname(file)] || "application/octet-stream", "Cache-Control":"no-cache"});
    fs.createReadStream(file).pipe(res);
  });
}).listen(Number(process.env.PORT), "0.0.0.0", () => console.log(`Serving ${root} on port ${process.env.PORT}`));
'
