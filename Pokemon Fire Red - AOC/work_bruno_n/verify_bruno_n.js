const fs = require('fs');
const path = require('path');
const { decodePng } = require('../sprite_tools/png');

const ASSETS_DIR = path.resolve('assets/sprites');
const OUT_DIR = path.resolve('sprite_tools/out');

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
    const splitX = 92;
    for (let y = 235; y <= maxY; y++) {
        for (let x = 0; x < img.w; x++) {
            const i = (y * img.w + x) * 4;
            if (img.data[i + 3] >= 128) {
                if (x < splitX) {
                    leftMass++;
                    if (y > leftMaxY) leftMaxY = y;
                } else {
                    rightMass++;
                    if (y > rightMaxY) rightMaxY = y;
                }
            }
        }
    }
    return { minX, maxX, minY, maxY, opaque, bottomMaxSpan, leftMaxY, rightMaxY, leftMass, rightMass };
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

function verifyBrunoNorth() {
    const errors = [];
    console.log('--- VERIFYING BRUNO NORTH (m, up) ---');

    for (const mode of ['walk', 'run']) {
        const seq = [];
        for (let f = 0; f < 8; f++) {
            const fname = `player_m_${mode}_up_${f}.png`;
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
                errors.push(`${fname}: Ground alignment out of range maxY=${stats.maxY} (expected 280..315)`);
            }
            if (stats.bottomMaxSpan > 115) {
                errors.push(`${fname}: Baked floor shadow detected! bottomMaxSpan=${stats.bottomMaxSpan}`);
            }
            seq.push({ fname, img, stats });
            console.log(`[OK] ${fname}: comps=1, minY=${stats.minY}, maxY=${stats.maxY}, leftMaxY=${stats.leftMaxY}, rightMaxY=${stats.rightMaxY}`);
        }

        if (seq.length === 8) {
            // Temporal continuity check
            for (let f = 0; f < 8; f++) {
                const next = (f + 1) % 8;
                const ratio = frameDiffRatio(seq[f].img, seq[next].img);
                if (ratio < 0.012) {
                    errors.push(`${mode} up: Frame ${f}->${next} nearly identical (diff=${(ratio*100).toFixed(2)}%)`);
                }
                if (ratio > 0.55) {
                    errors.push(`${mode} up: Frame ${f}->${next} jumps excessively (diff=${(ratio*100).toFixed(2)}%)`);
                }
                console.log(`  diff ${f}->${next}: ${(ratio*100).toFixed(2)}%`);
            }

            // Alternation check between frame 1 and frame 5
            const dy1 = seq[1].stats.leftMaxY - seq[1].stats.rightMaxY;
            const dy5 = seq[5].stats.leftMaxY - seq[5].stats.rightMaxY;
            console.log(`  Leg reach: Frame 1 dy=${dy1}, Frame 5 dy=${dy5}`);
            if (dy1 * dy5 >= 0) {
                errors.push(`${mode} up: Legs do not alternate vertical reach between frame 1 (dy=${dy1}) and frame 5 (dy=${dy5})!`);
            }

            // Flight phase check for RUN
            if (mode === 'run') {
                const f3 = seq[3].stats;
                const f7 = seq[7].stats;
                console.log(`  Run Flight Phase check: Frame 3 maxY=${f3.maxY}, Frame 7 maxY=${f7.maxY}`);
                if (f3.maxY > 290 || f7.maxY > 290) {
                    errors.push(`Run Flight Phase failed: frame 3 (maxY=${f3.maxY}) or frame 7 (maxY=${f7.maxY}) is touching the ground (expected <= 290)`);
                }
            }
        }
    }

    // Verify Legacy Compatibility Files
    const legacyFiles = [
        'player_m_up_0.png',
        'player_m_up_1.png',
        'player_m_up_2.png',
        'player_m_run_up_1.png',
        'player_m_run_up_2.png'
    ];
    for (const lf of legacyFiles) {
        const lp = path.join(ASSETS_DIR, lf);
        if (!fs.existsSync(lp)) {
            errors.push(`Missing legacy file: ${lf}`);
        } else {
            const limg = decodePng(lp);
            if (limg.w !== 184 || limg.h !== 316) {
                errors.push(`Legacy file ${lf} invalid dimensions ${limg.w}x${limg.h}`);
            }
            const lcomps = countComponents(limg);
            if (lcomps !== 1) {
                errors.push(`Legacy file ${lf} comps=${lcomps}`);
            }
            console.log(`[OK] Legacy file ${lf}: dimensions 184x316, comps=1`);
        }
    }

    if (errors.length > 0) {
        console.error(`VERIFICATION FAILED with ${errors.length} error(s):`);
        errors.forEach(e => console.error('  - ' + e));
        process.exit(1);
    } else {
        console.log('ALL CHECKS PASSED 100%! All 16 primary frames + 5 legacy frames are valid!');
    }
}

verifyBrunoNorth();
