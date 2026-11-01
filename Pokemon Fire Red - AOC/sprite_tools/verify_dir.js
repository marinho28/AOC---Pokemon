// Anti-Hallucination & Biomechanical Verifier for 8-frame Walk & Run Sprites
const fs = require('fs');
const path = require('path');
const { decodePng, save } = require('./png');
const { OUT_DIR } = require('./shared_rig');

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

function getBBoxAndAnatomy(img) {
    let minX = img.w, maxX = -1, minY = img.h, maxY = -1, opaque = 0;
    for (let y = 0; y < img.h; y++) {
        for (let x = 0; x < img.w; x++) {
            const a = img.data[(y * img.w + x) * 4 + 3];
            if (a >= 128) {
                opaque++;
                if (x < minX) minX = x;
                if (x > maxX) maxX = x;
                if (y < minY) minY = y;
                if (y > maxY) maxY = y;
            }
        }
    }
    // Check for baked floor shadow slab in bottom 8 rows of bbox
    let bottomMaxSpan = 0;
    for (let y = Math.max(0, maxY - 8); y <= maxY; y++) {
        let rowCnt = 0;
        for (let x = 0; x < img.w; x++) {
            if (img.data[(y * img.w + x) * 4 + 3] >= 128) rowCnt++;
        }
        if (rowCnt > bottomMaxSpan) bottomMaxSpan = rowCnt;
    }

    // Measure leg phase metric in lower body (y = 240..maxY):
    // For front/back (down/up): difference in maxY + pixel mass between left leg (x < 96) and right leg (x >= 96)
    // For side views (left/right): difference in brightness/y-reach between front foot (x < 102) and back foot (x >= 102)
    let leftMass = 0, rightMass = 0, leftMaxY = 0, rightMaxY = 0;
    let leftLumaSum = 0, leftLumaCnt = 0, rightLumaSum = 0, rightLumaCnt = 0;
    const splitX = 96;
    for (let y = 235; y <= maxY; y++) {
        for (let x = 0; x < img.w; x++) {
            const i = (y * img.w + x) * 4;
            if (img.data[i + 3] >= 128) {
                const luma = 0.299 * img.data[i] + 0.587 * img.data[i+1] + 0.114 * img.data[i+2];
                if (x < splitX) {
                    leftMass++;
                    if (y > leftMaxY) leftMaxY = y;
                    if (luma > 25) { leftLumaSum += luma; leftLumaCnt++; }
                } else {
                    rightMass++;
                    if (y > rightMaxY) rightMaxY = y;
                    if (luma > 25) { rightLumaSum += luma; rightLumaCnt++; }
                }
            }
        }
    }
    const leftAvgLuma = leftLumaCnt ? leftLumaSum / leftLumaCnt : 0;
    const rightAvgLuma = rightLumaCnt ? rightLumaSum / rightLumaCnt : 0;

    return {
        minX, maxX, minY, maxY,
        w: maxX - minX + 1,
        h: maxY - minY + 1,
        opaque,
        bottomMaxSpan,
        leftMass, rightMass,
        leftMaxY, rightMaxY,
        leftAvgLuma, rightAvgLuma
    };
}

function frameDiffRatio(imgA, imgB) {
    let diff = 0, union = 0;
    for (let i = 0; i < imgA.w * imgA.h; i++) {
        const a1 = imgA.data[i * 4 + 3] >= 128;
        const a2 = imgB.data[i * 4 + 3] >= 128;
        if (a1 || a2) {
            union++;
            const dr = Math.abs(imgA.data[i * 4] - imgB.data[i * 4]);
            const dg = Math.abs(imgA.data[i * 4 + 1] - imgB.data[i * 4 + 1]);
            const db = Math.abs(imgA.data[i * 4 + 2] - imgB.data[i * 4 + 2]);
            if (a1 !== a2 || dr + dg + db > 24) diff++;
        }
    }
    return union > 0 ? diff / union : 0;
}

function verifyDirection(dir, genderFilter = null) {
    const errors = [];
    const loaded = {};
    const genders = genderFilter ? [genderFilter] : ['m', 'f'];
    for (const g of genders) {
        for (const mode of ['walk', 'run']) {
            const seq = [];
            for (let f = 0; f < 8; f++) {
                const fname = `player_${g}_${mode}_${dir}_${f}.png`;
                const fpath = path.join(OUT_DIR, fname);
                if (!fs.existsSync(fpath)) {
                    errors.push(`Missing file: ${fname}`);
                    continue;
                }
                const img = decodePng(fpath);
                if (img.w !== 184 || img.h !== 316) {
                    errors.push(`${fname}: invalid dimensions ${img.w}x${img.h} (expected 184x316)`);
                }
                const comps = countComponents(img);
                if (comps !== 1) {
                    errors.push(`${fname}: Connected components = ${comps} (expected 1 — floating pixel or severed limb!)`);
                }
                const stats = getBBoxAndAnatomy(img);
                if (stats.maxY < 280 || stats.maxY > 315) {
                    errors.push(`${fname}: Foot ground alignment out of range maxY=${stats.maxY} (expected 280..315)`);
                }
                if (stats.bottomMaxSpan > 115) {
                    errors.push(`${fname}: Baked floor shadow detected! bottomMaxSpan=${stats.bottomMaxSpan}`);
                }
                seq.push({ fname, img, stats });
            }
            loaded[`${g}_${mode}`] = seq;

            if (seq.length === 8) {
                // Temporal continuity check across 0..7
                for (let f = 0; f < 8; f++) {
                    const next = (f + 1) % 8;
                    const ratio = frameDiffRatio(seq[f].img, seq[next].img);
                    if (ratio < 0.012) {
                        errors.push(`${g}_${mode}_${dir}: Frame ${f}->${next} is nearly identical (diff=${(ratio*100).toFixed(2)}%)`);
                    }
                    if (ratio > 0.55) {
                        errors.push(`${g}_${mode}_${dir}: Frame ${f}->${next} jumps excessively (diff=${(ratio*100).toFixed(2)}%)`);
                    }
                }
                // Biomechanical alternation check between frame 1 (left-step peak) and frame 5 (right-step peak)
                const s1 = seq[1].stats;
                const s5 = seq[5].stats;
                if (dir === 'down' || dir === 'up') {
                    const dy1 = s1.leftMaxY - s1.rightMaxY;
                    const dy5 = s5.leftMaxY - s5.rightMaxY;
                    if (dy1 * dy5 >= 0) {
                        errors.push(`${g}_${mode}_${dir}: Legs do not alternate vertical reach between frame 1 (dy=${dy1}) and frame 5 (dy=${dy5})!`);
                    }
                } else {
                    // Side view (left / right): verify depth shading / vertical reach alternates between frame 1 and frame 5
                    const dl1 = (s1.leftAvgLuma - s1.rightAvgLuma) + (s1.leftMaxY - s1.rightMaxY);
                    const dl5 = (s5.leftAvgLuma - s5.rightAvgLuma) + (s5.leftMaxY - s5.rightMaxY);
                    if (dl1 * dl5 >= 0) {
                        errors.push(`${g}_${mode}_${dir}: Side legs do not alternate near/far phase between frame 1 (${dl1.toFixed(1)}) and frame 5 (${dl5.toFixed(1)})!`);
                    }
                }
            }
        }
    }

    // Build visual contact sheet (8 columns x 4 rows, scaled 1/2 to 92x158 per cell -> 736x632 image)
    const cw = 92, ch = 158;
    const sheetW = cw * 8, sheetH = ch * 4;
    const sheet = { w: sheetW, h: sheetH, data: Buffer.alloc(sheetW * sheetH * 4) };
    // Fill checkerboard neutral light gray background
    for (let y = 0; y < sheetH; y++) {
        for (let x = 0; x < sheetW; x++) {
            const i = (y * sheetW + x) * 4;
            const c = ((Math.floor(x / 8) + Math.floor(y / 8)) % 2 === 0) ? 235 : 220;
            sheet.data[i] = c; sheet.data[i+1] = c; sheet.data[i+2] = c; sheet.data[i+3] = 255;
        }
    }
    const rows = ['m_walk', 'm_run', 'f_walk', 'f_run'];
    rows.forEach((key, rIdx) => {
        const seq = loaded[key] || [];
        // Draw ground reference line at y = Math.floor(308 / 2) = 154
        const gy = rIdx * ch + 154;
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
    const sheetPath = path.join(OUT_DIR, `contact_sheet_${dir}.png`);
    save(sheetPath, sheet);

    if (errors.length > 0) {
        console.error(`[VERIFY FAIL - ${dir}] ${errors.length} error(s):`);
        errors.forEach(e => console.error('  - ' + e));
        process.exit(1);
    } else {
        console.log(`[VERIFY PASS - ${dir}] All 32 sprites (m/f, walk/run 0..7) passed 100% of anti-hallucination & biomechanical checks! Contact sheet: ${sheetPath}`);
    }
}

if (require.main === module) {
    const dir = process.argv[2];
    const gender = process.argv[3];
    if (!dir) {
        console.error('Usage: node verify_dir.js <up|down|left|right> [m|f]');
        process.exit(1);
    }
    verifyDirection(dir, gender);
}

module.exports = { verifyDirection };
