// A static file server for a built folder, standard library only. `serveDist(folder)` listens on 127.0.0.1 and a free port and
// answers GET under /ocudocket/ from the folder, as the instance's screen files do: a missing path with no file extension answers index.html, a missing file with one is a 404, and
// anything outside /ocudocket/ is a 404. The gallery spec serves its own build with it; no instance is involved.
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';

const BASE = '/ocudocket/';
const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.woff2': 'font/woff2',
  '.png': 'image/png',
  '.ico': 'image/x-icon',
  '.txt': 'text/plain; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.json': 'application/json',
  '.map': 'application/json',
  '.woff': 'font/woff',
};

/** The file a request path names inside the folder, or null when it leaves the folder or names a missing file; a missing route path is index.html. */
function fileFor(root, requestPath) {
  const relative = decodeURIComponent(requestPath.slice(BASE.length));
  const full = path.resolve(root, relative);
  if (full !== root && !full.startsWith(root + path.sep)) return null;
  if (fs.existsSync(full) && fs.statSync(full).isFile()) return full;
  return path.extname(relative) === '' ? path.join(root, 'index.html') : null;
}

/** @returns {Promise<{ url: string, close: () => Promise<void> }>} the address ends with /ocudocket/. */
export function serveDist(folder) {
  const root = path.resolve(folder);
  const server = http.createServer((request, response) => {
    const requestPath = new URL(request.url ?? '/', 'http://localhost').pathname;
    let file = null;
    try {
      file = request.method === 'GET' && requestPath.startsWith(BASE) ? fileFor(root, requestPath) : null;
    } catch {
      file = null;
    }
    if (file === null || !fs.existsSync(file)) {
      response.writeHead(404, { 'content-type': 'text/plain; charset=utf-8' });
      response.end('not found');
      return;
    }
    response.writeHead(200, { 'content-type': TYPES[path.extname(file)] ?? 'application/octet-stream' });
    fs.createReadStream(file).pipe(response);
  });
  return new Promise((resolve, reject) => {
    server.once('error', reject);
    server.listen(0, '127.0.0.1', () => {
      const { port } = server.address();
      resolve({
        url: `http://127.0.0.1:${port}${BASE}`,
        close: () =>
          new Promise((done) => {
            server.closeAllConnections();
            server.close(() => done());
          }),
      });
    });
  });
}
