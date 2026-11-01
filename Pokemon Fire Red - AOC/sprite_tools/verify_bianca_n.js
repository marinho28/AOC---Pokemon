// Verification Script for Bianca North (Up) Sprites
const fs = require('fs');
const path = require('path');
const { decodePng, save } = require('./png');

const ASSETS_DIR = path.join(__dirname, '..', 'assets', 'sprites');
const OUT_DIR = path.join(__dirname, 'out');

function countComponents(img) {
    const w = img.w, h = img.h;
    const vis = new Uint8Array(w * h);
    let comps = 0;
    for (let y = 0; y < h; y++) {
        for (let x = 0; x < w; x++) {
            const idx = y * w + x;
            if (vis[idx] || img.data[idx * 4 + 3] < 128) continue;
            comps++;
            const q = [[x, y]];
            vis[idx] = 1;
            while (q.length > 0) {
                const [cx, cy] = q.pop();
                for (let dy = -1; dy <= 1; dy++) {
                    for (let dx = -1; dx <= 1; dx++) {
                        if (dx === 0 && dy === 0) continue;
                        const nx = cx + dx, ny = cy + dy;
                        if (nx >= 0 && nx < w && ny >= 0 && ny < h) {
                            const nidx = ny * w + nx;
                            if (!vis[nidx] && img.data[nidx * 4 + 3] >= 128) {
                                vis[nidx] = 1;
                                q.push([nx, ny]);
                            }
                        }
                    }
                }
            }
        }
    }
    return comps;
}

function getStats(img) {
    let minX = img.w, maxX = -1, minY = img.h, maxY = -1, opaque = 0;
    for (let y = 0; y < img.h; y++) {
        for (let x = 0; x < img.w; x++) {
            if (img.data[(y * img.w + x) * 4 + 3] >= 128) {
                opaque++;
                if (x < minX) minX = x;
                if (x > maxX) maxX = x;
                if (y < minY) minY = y;
                if (y > maxY) maxY = y;
            }
        }
    }
    let bottomMaxSpan = 0;
    for (let y = Math.max(0, maxY - 8); y <= maxY; y++) {
        let rowCnt = 0;
        for (let x = 0; x < img.w; x++) if (img.data[(y * img.w + x) * 4 + 3] >= 128) rowCnt++;
        if (rowCnt > bottomMaxSpan) bottomMaxSpan = rowCnt;
    }
    let leftMaxY = 0, rightMaxY = 0;
    for (let y = 235; y <= maxY; y++) {
        for (let x = 0; x < img.w; x++) {
            if (img.data[(y * img.w + x) * 4 + 3] >= 128) {
                if (x < 92) {
                    if (y > leftMaxY) leftMaxY = y;
                } else {
                    if (y > rightMaxY) rightMaxY = y;
                }
            }
        }
    }
    return { minX, maxX, minY, maxY, opaque, bottomMaxSpan, leftMaxY, rightMaxY };
}

function diffRatio(imgA, imgB) {
    let diff = 0, union = 0;
    for (let i = 0; i < imgA.w * imgA.h; i++) {
        const a1 = imgA.data[i * 4 + 3] >= 128, a2 = imgB.data[i * 4 + 3] >= 128;
        if (a1 || a2) {
            union++;
            const dr = Math.abs(imgA.data[i * 4] - imgA.data[i * 4]);
            const dg = Math.abs(imgA.data[i * 4 + 1] - imgB.data[i * 4 + 1]);
            const db = Math.abs(imgA.data[i * 4 + 2] - imgB.data[i * 4 + 2]);
            if (a1 !== a2 || dr + dg + db > 24) diff++;
        }
    }
    return diff / union;
}

function verifyBiancaNorth() {
    const errors = [];
    const walkSeq = [];
    const runSeq = [];

    // Verify 8 Walk frames
    for (let f = 0; f < 8; f++) {
        const p = path.join(ASSETS_DIR, `player_f_walk_up_${f}.png`);
        if (!fs.existsSync(p)) { errors.push(`Missing walk file: ${p}`); continue; }
        const img = decodePng(p);
        if (img.w !== 184 || img.h !== 316) errors.push(`walk_${f}: Bad dims ${img.w}x${img.h}`);
        const comps = countComponents(img);
        if (comps !== 1) errors.push(`walk_${f}: Connected comps = ${comps}`);
        const s = getStats(img);
        if (s.maxY < 280 || s.maxY > 315) errors.push(`walk_${f}: Out-of-bounds maxY=${s.maxY}`);
        if (s.bottomMaxSpan > 115) errors.push(`walk_${f}: Shadow slab span=${s.bottomMaxSpan}`);
        walkSeq.push({ f, img, stats: s });
    }

    // Verify 8 Run frames
    for (let f = 0; f < 8; f++) {
        const p = path.join(ASSETS_DIR, `player_f_run_up_${f}.png`);
        if (!fs.existsSync(p)) { errors.push(`Missing run file: ${p}`); continue; }
        const img = decodePng(p);
        if (img.w !== 184 || img.h !== 316) errors.push(`run_${f}: Bad dims ${img.w}x${img.h}`);
        const comps = countComponents(img);
        if (comps !== 1) errors.push(`run_${f}: Connected comps = ${comps}`);
        const s = getStats(img);
        if (s.maxY < 280 || s.maxY > 315) errors.push(`run_${f}: Out-of-bounds maxY=${s.maxY}`);
        if (s.bottomMaxSpan > 115) errors.push(`run_${f}: Shadow slab span=${s.bottomMaxSpan}`);
        runSeq.push({ f, img, stats: s });
    }

    // Temporal continuity
    for (let f = 0; f < 8; f++) {
        const next = (f + 1) % 8;
        const wDiff = diffRatio(walkSeq[f].img, walkSeq[next].img);
        if (wDiff < 0.012 || wDiff > 0.55) errors.push(`walk_${f}->${next}: Diff ratio out of range: ${(wDiff * 100).toFixed(2)}%`);
        const rDiff = diffRatio(runSeq[f].img, runSeq[next].img);
        if (rDiff < 0.012 || rDiff > 0.55) errors.push(`run_${f}->${next}: Diff ratio out of range: ${(rDiff * 100).toFixed(2)}%`);
    }

    // Leg alternation: dy1 * dy5 < 0
    const wDy1 = walkSeq[1].stats.leftMaxY - walkSeq[1].stats.rightMaxY;
    const wDy5 = walkSeq[5].stats.leftMaxY - walkSeq[5].stats.rightMaxY;
    console.log(`Walk Leg Alternation: dy1=${wDy1}, dy5=${wDy5}, alternate=${wDy1 * wDy5 < 0}`);
    if (wDy1 * wDy5 >= 0) errors.push(`Walk legs do not alternate reach! dy1=${wDy1}, dy5=${wDy5}`);

    const rDy1 = runSeq[1].stats.leftMaxY - runSeq[1].stats.rightMaxY;
    const rDy5 = runSeq[5].stats.leftMaxY - runSeq[5].stats.rightMaxY;
    console.log(`Run Leg Alternation: dy1=${rDy1}, dy5=${rDy5}, alternate=${rDy1 * rDy5 < 0}`);
    if (rDy1 * rDy5 >= 0) errors.push(`Run legs do not alternate reach! dy1=${rDy1}, dy5=${rDy5}`);

    // Check Flight Phase in Run: Frames 3 and 7 must have feet lifted
    const f3MaxY = runSeq[3].stats.maxY;
    const f7MaxY = runSeq[7].stats.maxY;
    const groundMaxY = Math.max(runSeq[1].stats.maxY, runSeq[5].stats.maxY);
    console.log(`Run Flight Phase: Frame 3 maxY=${f3MaxY}, Frame 7 maxY=${f7MaxY}, Ground maxY=${groundMaxY}`);
    if (f3MaxY >= groundMaxY) errors.push(`Run Frame 3 is not airborne! maxY=${f3MaxY} >= ground=${groundMaxY}`);
    if (f7MaxY >= groundMaxY) errors.push(`Run Frame 7 is not airborne! maxY=${f7MaxY} >= ground=${groundMaxY}`);

    // Check Glitches: Zero white pixels in upper back / ponytail area (x: 65..125, y: 100..160)
    for (const seq of [walkSeq, runSeq]) {
        for (const item of seq) {
            for (let y = 100; y <= 160; y++) {
                for (let x = 65; x <= 125; x++) {
                    const i = (y * item.img.w + x) * 4;
                    if (item.img.data[i+3] > 128) {
                        const r = item.img.data[i], g = item.img.data[i+1], b = item.img.data[i+2];
                        if (r > 210 && g > 210 && b > 210) {
                            errors.push(`${item.f}: Stray white pixel at (${x}, ${y}) [${r}, ${g}, ${b}]`);
                        }
                    }
                }
            }
        }
    }

    // Build Contact Sheet (8 columns x 2 rows, scaled 1/2 to 92x158 per cell -> 736x316 image)
    const cw = 92, ch = 158;
    const sheetW = cw * 8, sheetH = ch * 2;
    const sheet = { w: sheetW, h: sheetH, data: Buffer.alloc(sheetW * sheetH * 4) };
    for (let y = 0; y < sheetH; y++) {
        for (let x = 0; x < sheetW; x++) {
            const i = (y * sheetW + x) * 4;
            const c = ((Math.floor(x / 8) + Math.floor(y / 8)) % 2 === 0) ? 235 : 220;
            sheet.data[i] = c; sheet.data[i+1] = c; sheet.data[i+2] = c; sheet.data[i+3] = 255;
        }
    }
    const rows = [walkSeq, runSeq];
    rows.forEach((seq, rIdx) => {
        const gy = rIdx * ch + 154; // ground baseline
        for (let x = 0; x < sheetW; x++) {
            const gi = (gy * sheetW + x) * 4;
            sheet.data[gi] = 220; sheet.data[gi+1] = 120; sheet.data[gi+2] = 120;
        }
        seq.forEach((item, cIdx) => {
            const ox = cIdx * cw, oy = rIdx * ch;
            for (let y = 0; y < ch; y++) {
                for (let x = 0; x < cw; x++) {
                    const si = ((y * 2) * item.img.w + (x * 2)) * 4;
                    if (item.img.data[si + 3] >= 128) {
                        const di = ((oy + y) * sheetW + (ox + x)) * 4;
                        sheet.data[di] = item.img.data[si];
                        sheet.data[di+1] = item.img.data[si+1];
                        sheet.data[di+2] = item.img.data[si+2];
                        sheet.data[di+3] = 255;
                    }
                }
            }
        });
    });
    const sheetPath = path.join(OUT_DIR, 'contact_sheet_bianca_n.png');
    save(sheetPath, sheet);
    console.log(`Saved visual contact sheet: ${sheetPath}`);

    if (errors.length > 0) {
        console.error(`[VERIFY FAIL] Found ${errors.length} error(s):`);
        errors.forEach(e => console.error('  - ' + e));
        process.exit(1);
    } else {
        console.log('[VERIFY 100% PASS] All 16 Bianca North movement frames passed ALL tests without a single error!');
    }
}

verifyBiancaNorth();
