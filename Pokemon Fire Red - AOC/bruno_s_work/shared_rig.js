// Shared Rig & Pixel-Art Articulation Engine for Bruno (m) and Bianca (f) (184x316)
const fs = require('fs');
const path = require('path');
const { decodePng, save } = require('./png');

const REF_DIR = fs.existsSync(path.join(__dirname, 'player_m_down_0.png'))
    ? __dirname
    : fs.existsSync(path.join(__dirname, 'ref'))
        ? path.join(__dirname, 'ref')
        : path.join(__dirname, '..', 'assets', 'sprites');
const OUT_DIR = path.join(__dirname, 'out');
const ASSETS_DIR = path.join(__dirname, '..', 'assets', 'sprites');
if (!fs.existsSync(OUT_DIR)) fs.mkdirSync(OUT_DIR, { recursive: true });

function cloneImg(img) {
    return { w: img.w, h: img.h, data: Buffer.from(img.data) };
}

function createEmpty(w = 184, h = 316) {
    return { w, h, data: Buffer.alloc(w * h * 4) };
}

function getPx(img, x, y) {
    x = Math.round(x); y = Math.round(y);
    if (x < 0 || x >= img.w || y < 0 || y >= img.h) return [0, 0, 0, 0];
    const i = (y * img.w + x) * 4;
    return [img.data[i], img.data[i+1], img.data[i+2], img.data[i+3]];
}

function setPx(img, x, y, r, g, b, a = 255) {
    x = Math.round(x); y = Math.round(y);
    if (x < 0 || x >= img.w || y < 0 || y >= img.h) return;
    const i = (y * img.w + x) * 4;
    img.data[i] = Math.max(0, Math.min(255, Math.round(r)));
    img.data[i+1] = Math.max(0, Math.min(255, Math.round(g)));
    img.data[i+2] = Math.max(0, Math.min(255, Math.round(b)));
    img.data[i+3] = Math.max(0, Math.min(255, Math.round(a)));
}

function blendPx(dst, x, y, r, g, b, a = 255, shade = 1.0) {
    if (a < 128) return;
    const isOutline = (r < 28 && g < 32 && b < 42);
    const sr = isOutline ? r : r * shade;
    const sg = isOutline ? g : g * shade;
    const sb = isOutline ? b : b * shade;
    setPx(dst, x, y, sr, sg, sb, 255);
}

// Mirror an image horizontally
function flipHorizontal(img) {
    const out = createEmpty(img.w, img.h);
    for (let y = 0; y < img.h; y++) {
        for (let x = 0; x < img.w; x++) {
            const si = (y * img.w + x) * 4;
            const di = (y * img.w + (img.w - 1 - x)) * 4;
            out.data[di] = img.data[si];
            out.data[di+1] = img.data[si+1];
            out.data[di+2] = img.data[si+2];
            out.data[di+3] = img.data[si+3];
        }
    }
    return out;
}

// Clean up any isolated floating speckle pixels (< minSize connected pixels)
// and connect 1-2px gaps if needed so the sprite is a single solid component
function cleanConnectedComponents(img, minSize = 25) {
    const w = img.w, h = img.h;
    const vis = new Int32Array(w * h);
    let compId = 0;
    const comps = [];

    for (let y = 0; y < h; y++) {
        for (let x = 0; x < w; x++) {
            const idx = y * w + x;
            if (vis[idx] || img.data[idx * 4 + 3] < 128) continue;
            compId++;
            const q = [[x, y]];
            vis[idx] = compId;
            const pixels = [];
            while (q.length > 0) {
                const [cx, cy] = q.pop();
                pixels.push([cx, cy]);
                for (let dy = -1; dy <= 1; dy++) {
                    for (let dx = -1; dx <= 1; dx++) {
                        if (dx === 0 && dy === 0) continue;
                        const nx = cx + dx, ny = cy + dy;
                        if (nx >= 0 && nx < w && ny >= 0 && ny < h) {
                            const nidx = ny * w + nx;
                            if (!vis[nidx] && img.data[nidx * 4 + 3] >= 128) {
                                vis[nidx] = compId;
                                q.push([nx, ny]);
                            }
                        }
                    }
                }
            }
            comps.push({ id: compId, pixels });
        }
    }

    if (comps.length <= 1) return img;
    comps.sort((a, b) => b.pixels.length - a.pixels.length);
    const mainComp = comps[0];
    const mainSet = new Set(mainComp.pixels.map(([x, y]) => y * w + x));

    for (let i = 1; i < comps.length; i++) {
        const c = comps[i];
        if (c.pixels.length < minSize) {
            // Remove tiny floating speckle
            for (const [x, y] of c.pixels) {
                img.data[(y * w + x) * 4 + 3] = 0;
            }
        } else {
            // Bridge larger component (e.g. a hand or shoe close to body) to nearest pixel of mainComp
            let bestDist = Infinity, bestA = null, bestB = null;
            for (const [ax, ay] of c.pixels) {
                for (const [bx, by] of mainComp.pixels) {
                    const d = (ax - bx) ** 2 + (ay - by) ** 2;
                    if (d < bestDist) {
                        bestDist = d; bestA = [ax, ay]; bestB = [bx, by];
                    }
                }
            }
            if (bestA && bestB && bestDist <= 144) {
                const steps = Math.ceil(Math.sqrt(bestDist));
                for (let s = 0; s <= steps; s++) {
                    const bx = Math.round(bestA[0] + (bestB[0] - bestA[0]) * (s / steps));
                    const by = Math.round(bestA[1] + (bestB[1] - bestA[1]) * (s / steps));
                    for (let oy = -1; oy <= 1; oy++) {
                        for (let ox = -1; ox <= 1; ox++) {
                            const px = bx + ox, py = by + oy;
                            if (px >= 0 && px < w && py >= 0 && py < h) {
                                const pi = (py * w + px) * 4;
                                if (img.data[pi + 3] < 128) {
                                    img.data[pi] = 16; img.data[pi+1] = 18; img.data[pi+2] = 24; img.data[pi+3] = 255;
                                }
                            }
                        }
                    }
                }
            } else {
                // Far floating artifact -> remove
                for (const [x, y] of c.pixels) {
                    img.data[(y * w + x) * 4 + 3] = 0;
                }
            }
        }
    }
    return img;
}

// Ensure 1px dark outline around any exposed interior pixels created during warping
function reinforceOutline(img) {
    const w = img.w, h = img.h;
    const toOutline = [];
    for (let y = 1; y < h - 1; y++) {
        for (let x = 1; x < w - 1; x++) {
            const idx = (y * w + x) * 4;
            if (img.data[idx + 3] >= 128) continue;
            // Check if adjacent to a non-outline opaque pixel
            let touchesInterior = false;
            const dirs = [[-1,0],[1,0],[0,-1],[0,1]];
            for (const [dx, dy] of dirs) {
                const ni = ((y + dy) * w + (x + dx)) * 4;
                if (img.data[ni + 3] >= 128) {
                    const r = img.data[ni], g = img.data[ni+1], b = img.data[ni+2];
                    if (r > 35 || g > 40 || b > 52) {
                        touchesInterior = true;
                        break;
                    }
                }
            }
            if (touchesInterior) toOutline.push([x, y]);
        }
    }
    for (const [x, y] of toOutline) {
        setPx(img, x, y, 16, 18, 24, 255);
    }
    return img;
}

// Load and clean base reference sprites for m and f
function loadCleanRef(gender, dir) {
    if (dir === 'up') {
        const raw = decodePng(path.join(REF_DIR, `player_${gender}_up_0.png`));
        const fClean = decodePng(path.join(REF_DIR, `player_f_up_0.png`));
        const out = createEmpty(raw.w, raw.h);
        // Shift down by +46px so feet sit at y ~ 306 (matching down/left/right!)
        const yShift = 46;
        for (let y = 0; y < raw.h; y++) {
            for (let x = 0; x < raw.w; x++) {
                const i = (y * raw.w + x) * 4;
                if (raw.data[i + 3] < 128) continue;
                // For m_up_0, use f_up_0's clean mask below y=188 to strip the unremoved dark background/shadow
                if (gender === 'm' && y >= 188 && fClean.data[i + 3] < 128) continue;
                const ny = y + yShift;
                if (ny < out.h) {
                    setPx(out, x, ny, raw.data[i], raw.data[i+1], raw.data[i+2], 255);
                }
            }
        }
        return cleanConnectedComponents(out);
    }
    if (dir === 'down') {
        const raw = decodePng(path.join(REF_DIR, `player_${gender}_down_0.png`));
        return cleanConnectedComponents(cloneImg(raw));
    }
    if (dir === 'left') {
        // Use left_1 because left_0 has the broken horizontal seam at y=200!
        const raw = decodePng(path.join(REF_DIR, `player_${gender}_left_1.png`));
        return cleanConnectedComponents(cloneImg(raw));
    }
    if (dir === 'right') {
        // Use right_1 (or flipped left_1) because right_0 has the broken horizontal seam at y=200!
        const raw = decodePng(path.join(REF_DIR, `player_${gender}_right_1.png`));
        return cleanConnectedComponents(cloneImg(raw));
    }
    throw new Error('Unknown dir: ' + dir);
}

// Blit a rectangular/masked region with smooth vertical & horizontal scaling/displacement
function warpRegion(src, dst, filterFn, mapFn, shade = 1.0) {
    // Inverse mapping or dense forward splatting (2x2 supersampled to avoid holes)
    const w = src.w, h = src.h;
    for (let y = 0; y < h; y++) {
        for (let x = 0; x < w; x++) {
            const i = (y * w + x) * 4;
            if (src.data[i + 3] < 128) continue;
            if (!filterFn(x, y, src.data[i], src.data[i+1], src.data[i+2])) continue;
            const [nx, ny] = mapFn(x, y);
            const r = src.data[i], g = src.data[i+1], b = src.data[i+2];
            blendPx(dst, Math.round(nx), Math.round(ny), r, g, b, 255, shade);
            // Fill subpixel neighbors if stretched to prevent 1px gaps
            blendPx(dst, Math.floor(nx), Math.round(ny), r, g, b, 255, shade);
            blendPx(dst, Math.round(nx), Math.floor(ny), r, g, b, 255, shade);
        }
    }
}

module.exports = {
    REF_DIR,
    OUT_DIR,
    ASSETS_DIR,
    cloneImg,
    createEmpty,
    getPx,
    setPx,
    blendPx,
    flipHorizontal,
    cleanConnectedComponents,
    reinforceOutline,
    loadCleanRef,
    warpRegion,
    save,
    decodePng
};
