// Verification Suite specifically for Bianca West (Left) Sprites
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

    let bottomMaxSpan = 0;
    for (let y = Math.max(0, maxY - 8); y <= maxY; y++) {
        let rowCnt = 0;
        for (let x = 0; x < img.w; x++) {
            if (img.data[(y * img.w + x) * 4 + 3] >= 128) rowCnt++;
        }
        if (rowCnt > bottomMaxSpan) bottomMaxSpan = rowCnt;
    }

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

function verifyBiancaLeft() {
    console.log('=== VERIFYING BIANCA WEST (LEFT) SPRITES ===');
    const errors = [];
    const seqs = {};

    for (const mode of ['walk', 'run']) {
        const seq = [];
        console.log(`Checking player_f_${mode}_left 0..7:`);
        for (let f = 0; f < 8; f++) {
            const fname = `player_f_${mode}_left_${f}.png`;
            const fpath = path.join(ASSETS_DIR, fname);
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
                errors.push(`${fname}: Connected components = ${comps} (expected 1)`);
            }
            const stats = getBBoxAndAnatomy(img);
            if (stats.maxY < 280 || stats.maxY > 315) {
                errors.push(`${fname}: Foot ground alignment out of range maxY=${stats.maxY} (expected 280..315)`);
            }
            if (stats.bottomMaxSpan > 115) {
                errors.push(`${fname}: Baked floor shadow detected! bottomMaxSpan=${stats.bottomMaxSpan}`);
            }

            // Run flight phase check: frames 3 & 7 MUST be airborne!
            if (mode === 'run') {
                if (f === 3 || f === 7) {
                    if (stats.maxY > 308) {
                        errors.push(`${fname}: Run frame ${f} is NOT airborne! maxY=${stats.maxY} (expected <= 308)`);
                    } else {
                        console.log(`  [OK] ${fname}: Flight Phase verified! (maxY=${stats.maxY}, airborne by ${315 - stats.maxY}px)`);
                    }
                } else if (f === 1 || f === 5) {
                    if (stats.maxY < 312) {
                        errors.push(`${fname}: Run frame ${f} does not plant on ground! maxY=${stats.maxY} (expected >= 312)`);
                    } else {
                        console.log(`  [OK] ${fname}: Ground contact verified (maxY=${stats.maxY})`);
                    }
                }
            } else {
                console.log(`  [OK] ${fname}: dimensions 184x316, comps=${comps}, maxY=${stats.maxY}, span=${stats.bottomMaxSpan}`);
            }
            seq.push({ fname, img, stats });
        }
        seqs[mode] = seq;

        // Continuity check
        for (let f = 0; f < 8; f++) {
            const next = (f + 1) % 8;
            const ratio = frameDiffRatio(seq[f].img, seq[next].img);
            console.log(`  Diff ratio ${mode} frame ${f}->${next}: ${(ratio * 100).toFixed(2)}%`);
            if (ratio < 0.012) {
                errors.push(`f_${mode}_left: Frame ${f}->${next} is nearly identical (${(ratio*100).toFixed(2)}%)`);
            }
            if (ratio > 0.55) {
                errors.push(`f_${mode}_left: Frame ${f}->${next} jumps excessively (${(ratio*100).toFixed(2)}%)`);
            }
        }

        // Leg alternation check (frame 1 vs frame 5)
        const s1 = seq[1].stats;
        const s5 = seq[5].stats;
        const dl1 = (s1.leftAvgLuma - s1.rightAvgLuma) + (s1.leftMaxY - s1.rightMaxY);
        const dl5 = (s5.leftAvgLuma - s5.rightAvgLuma) + (s5.leftMaxY - s5.rightMaxY);
        console.log(`  Leg phase delta: Frame 1 dl1=${dl1.toFixed(2)}, Frame 5 dl5=${dl5.toFixed(2)}, product=${(dl1 * dl5).toFixed(2)}`);
        if (dl1 * dl5 >= 0) {
            errors.push(`f_${mode}_left: Legs do not alternate near/far phase between frame 1 and 5!`);
        }
    }

    // Check legacy files
    console.log('Checking legacy compatibility files:');
    const legacyFiles = [
        'player_f_left_0.png', 'player_f_left_1.png', 'player_f_left_2.png',
        'player_f_run_left_1.png', 'player_f_run_left_2.png'
    ];
    for (const lf of legacyFiles) {
        const lp = path.join(ASSETS_DIR, lf);
        if (!fs.existsSync(lp)) {
            errors.push(`Missing legacy file: ${lf}`);
        } else {
            const limg = decodePng(lp);
            const lcomps = countComponents(limg);
            if (limg.w !== 184 || limg.h !== 316 || lcomps !== 1) {
                errors.push(`${lf}: invalid format or severed components (comps=${lcomps})`);
            } else {
                console.log(`  [OK] ${lf}: 184x316, comps=1`);
            }
        }
    }

    // Build contact sheet for Bianca Left (2 rows: walk 0..7, run 0..7)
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
    ['walk', 'run'].forEach((mode, rIdx) => {
        const seq = seqs[mode] || [];
        const gy = rIdx * ch + 154; // Ground line (scaled 308 / 2 = 154)
        for (let x = 0; x < sheetW; x++) {
            const gi = (gy * sheetW + x) * 4;
            sheet.data[gi] = 220; sheet.data[gi+1] = 100; sheet.data[gi+2] = 100;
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
    const sheetPath = path.join(OUT_DIR, 'contact_sheet_bianca_left.png');
    save(sheetPath, sheet);
    console.log(`Generated contact sheet: ${sheetPath}`);

    if (errors.length > 0) {
        console.error(`\n[VERIFY FAIL] Found ${errors.length} errors:`);
        errors.forEach(e => console.error('  - ' + e));
        process.exit(1);
    } else {
        console.log('\n[VERIFY PASS] All Bianca West sprites passed 100% of biomechanical and structural checks!');
    }
}

if (require.main === module) {
    verifyBiancaLeft();
}

module.exports = { verifyBiancaLeft };
