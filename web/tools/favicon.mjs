// Builds web/public/favicon.ico from the owner's logo files (standard library only).
//   frame 16 and frame 32: the two favicon PNGs, stored whole as PNG entries;
//   frame 48: the 48-pixel bitmap of logo/web/favicon.ico, with its transparency mask made full length (48 rows of 8 bytes,
//   every bit zero, so every pixel is opaque, as the file's own mask bits all are).
// Usage: node tools/favicon.mjs   Writes web/public/favicon.ico from ../logo/web/ and prints its size.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const HEADER = 6;
const ENTRY = 16;
const FRAMES = 3;

/** The frames of an ICO file: [{ width, height, bytes }] in directory order; throws when an entry runs past the file. */
export function readIco(ico) {
  if (ico.readUInt16LE(0) !== 0 || ico.readUInt16LE(2) !== 1) throw new Error('favicon: not an ICO file');
  const frames = [];
  for (let i = 0; i < ico.readUInt16LE(4); i += 1) {
    const at = HEADER + i * ENTRY;
    const size = ico.readUInt32LE(at + 8);
    const offset = ico.readUInt32LE(at + 12);
    if (offset + size > ico.length) throw new Error(`favicon: frame ${i} runs past the end of the file`);
    frames.push({ width: ico[at] || 256, height: ico[at + 1] || 256, bytes: ico.subarray(offset, offset + size) });
  }
  return frames;
}

/** The 48-pixel bitmap of an ICO as a complete frame: its 40-byte header, 48 x 48 x 3 pixel bytes and a 384-byte mask of zeros. */
export function bitmap48(ico) {
  const frame = readIco(ico).find((entry) => entry.width === 48 && entry.height === 48);
  if (!frame) throw new Error('favicon: the source has no 48-pixel frame');
  const pixels = 40 + 48 * 48 * 3;
  if (frame.bytes.length < pixels) throw new Error('favicon: the 48-pixel frame is shorter than its header and pixels');
  return Buffer.concat([frame.bytes.subarray(0, pixels), Buffer.alloc(48 * 8)]);
}

const pngSize = (png) => ({ width: png.readUInt32BE(16), height: png.readUInt32BE(20) });

/** The bytes of the ICO: three frames, 16 and 32 as the given PNGs, 48 as the bitmap of `ico`. */
export function buildIco(png16, png32, ico) {
  for (const [png, side] of [[png16, 16], [png32, 32]]) {
    const { width, height } = pngSize(png);
    if (width !== side || height !== side) throw new Error(`favicon: a PNG for frame ${side} is ${width} by ${height}`);
  }
  const frames = [
    { side: 16, bytes: png16, bits: 32 },
    { side: 32, bytes: png32, bits: 32 },
    { side: 48, bytes: bitmap48(ico), bits: 24 },
  ];
  const head = Buffer.alloc(HEADER + FRAMES * ENTRY);
  head.writeUInt16LE(1, 2);
  head.writeUInt16LE(FRAMES, 4);
  let offset = head.length;
  frames.forEach((frame, i) => {
    const at = HEADER + i * ENTRY;
    head[at] = frame.side;
    head[at + 1] = frame.side;
    head.writeUInt16LE(1, at + 4);
    head.writeUInt16LE(frame.bits, at + 6);
    head.writeUInt32LE(frame.bytes.length, at + 8);
    head.writeUInt32LE(offset, at + 12);
    offset += frame.bytes.length;
  });
  return Buffer.concat([head, ...frames.map((frame) => frame.bytes)]);
}

/** buildIco from the logo files under a repository root. */
export function buildFromLogo(root) {
  const read = (name) => fs.readFileSync(path.join(root, 'logo', 'web', name));
  return buildIco(read('favicon-16.png'), read('favicon-32.png'), read('favicon.ico'));
}

if (process.argv[1] && fs.realpathSync(process.argv[1]) === fs.realpathSync(fileURLToPath(import.meta.url))) {
  const webDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
  const target = path.join(webDir, 'public', 'favicon.ico');
  const bytes = buildFromLogo(path.resolve(webDir, '..'));
  fs.writeFileSync(target, bytes);
  console.log(`favicon: wrote ${path.relative(webDir, target)} (${bytes.length} bytes)`);
}
