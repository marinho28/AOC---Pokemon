// Builds the 8 individual character+direction inspection sheets (audit_{bruno,bianca}_{N,S,O,L}.png)
// and the 4 directional sheets (contact_sheet_{up,down,left,right}.png) directly in the Artifact Directory
const fs = require('fs');
const path = require('path');
const { decodePng, save } = require('./png');
const { OUT_DIR } = require('./shared_rig');

const ARTIFACT_DIR = 'C:\\Users\\mathe\\.gemini\\antigravity\\brain\\4a4557b0-df1d-4672-aa29-68f676b8a73c';

const SETS = [
    { gender: 'm', name: 'bruno', dir: 'up', axis: 'N' },
    { gender: 'm', name: 'bruno', dir: 'down', axis: 'S' },
    { gender: 'm', name: 'bruno', dir: 'left', axis: 'O' },
    { gender: 'm', name: 'bruno', dir: 'right', axis: 'L' },
    { gender: 'f', name: 'bianca', dir: 'up', axis: 'N' },
    { gender: 'f', name: 'bianca', dir: 'down', axis: 'S' },
    { gender: 'f', name: 'bianca', dir: 'left', axis: 'O' },
    { gender: 'f', name: 'bianca', dir: 'right', axis: 'L' }
];

// Each individual audit sheet shows:
// Row 0: Walk 0..7 (8 columns)
// Row 1: Run 0..7 (8 columns)
// Cell size: 110x180 (scaled at ~0.58x with crisp nearest-neighbor sampling and generous margin + ground reference line)
function buildIndividualSheet(set) {
    const cw = 110, ch = 180;
    const sheetW = cw * 8, sheetH = ch * 2;
    const sheet = { w: sheetW, h: sheetH, data: Buffer.alloc(sheetW * sheetH * 4) };

    // Clean light checkerboard background with subtle cell dividers
    for (let y = 0; y < sheetH; y++) {
        for (let x = 0; x < sheetW; x++) {
            const i = (y * sheetW + x) * 4;
            const isBorder = (x % cw === 0) || (y % ch === 0);
            if (isBorder) {
                sheet.data[i] = 190; sheet.data[i+1] = 195; sheet.data[i+2] = 205; sheet.data[i+3] = 255;
            } else {
                const c = ((Math.floor(x / 10) + Math.floor(y / 10)) % 2 === 0) ? 240 : 226;
                sheet.data[i] = c; sheet.data[i+1] = c; sheet.data[i+2] = c; sheet.data[i+3] = 255;
            }
        }
    }

    const modes = ['walk', 'run'];
    modes.forEach((mode, rIdx) => {
        // Draw ground reference line at y = Math.round(308 * (ch / 316)) = 175
        const gy = rIdx * ch + Math.round(308 * (ch / 316));
        for (let x = 0; x < sheetW; x++) {
            const gi = (gy * sheetW + x) * 4;
            sheet.data[gi] = 225; sheet.data[gi+1] = 110; sheet.data[gi+2] = 110; sheet.data[gi+3] = 255;
        }

        for (let f = 0; f < 8; f++) {
            const fname = `player_${set.gender}_${mode}_${set.dir}_${f}.png`;
            const img = decodePng(path.join(OUT_DIR, fname));
            const ox = f * cw, oy = rIdx * ch;

            for (let y = 0; y < ch; y++) {
                const sy = Math.min(img.h - 1, Math.floor(y * img.h / ch));
                for (let x = 0; x < cw; x++) {
                    const sx = Math.min(img.w - 1, Math.floor(x * img.w / cw));
                    const si = (sy * img.w + sx) * 4;
                    if (img.data[si + 3] >= 128) {
                        const di = ((oy + y) * sheetW + (ox + x)) * 4;
                        sheet.data[di] = img.data[si];
                        sheet.data[di+1] = img.data[si+1];
                        sheet.data[di+2] = img.data[si+2];
                        sheet.data[di+3] = 255;
                    }
                }
            }
        }
    });

    const outName = `audit_${set.name}_${set.axis}.png`;
    save(path.join(OUT_DIR, outName), sheet);
    save(path.join(ARTIFACT_DIR, outName), sheet);
    console.log(`Saved individual inspection sheet: ${outName}`);
}

function main() {
    for (const set of SETS) {
        buildIndividualSheet(set);
    }
    for (const dir of ['up', 'down', 'left', 'right']) {
        const src = path.join(OUT_DIR, `contact_sheet_${dir}.png`);
        const dst = path.join(ARTIFACT_DIR, `contact_sheet_${dir}.png`);
        if (fs.existsSync(src)) {
            fs.copyFileSync(src, dst);
            console.log(`Copied directional contact sheet: contact_sheet_${dir}.png`);
        }
    }
}

main();
