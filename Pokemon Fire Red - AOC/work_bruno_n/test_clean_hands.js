const path = require('path');
const { decodePng, save } = require('../sprite_tools/png');
const base = decodePng(path.resolve('assets/sprites/player_m_up_0.png'));
const w = base.w, h = base.h;

// 1. Remove crotch spur
for (let y = 244; y <= 254; y++) {
    for (let x = 90; x <= 94; x++) {
        const i = (y * w + x) * 4;
        if (base.data[i+3] >= 128) {
            const leftEmpty = base.data[(y * w + (x - 2)) * 4 + 3] < 128;
            const rightEmpty = base.data[(y * w + (x + 2)) * 4 + 3] < 128;
            if (leftEmpty && rightEmpty) base.data[i+3] = 0;
        }
    }
}

// 2. Clean hands
function cleanHand(minX, maxX, minY, maxY) {
    for (let y = minY; y <= maxY; y++) {
        for (let x = minX; x <= maxX; x++) {
            const i = (y * w + x) * 4;
            if (base.data[i+3] < 128) continue;
            const r = base.data[i], g = base.data[i+1], b = base.data[i+2];

            // Detect if this pixel is on the outer boundary of the hand
            let isEdge = false;
            for (const [dx, dy] of [[-1,0],[1,0],[0,-1],[0,1]]) {
                const nx = x + dx, ny = y + dy;
                if (nx < 0 || nx >= w || ny < 0 || ny >= h || base.data[(ny * w + nx) * 4 + 3] < 128) {
                    isEdge = true;
                    break;
                }
            }

            if (isEdge) {
                // Outer outline: crisp dark border
                base.data[i] = 16; base.data[i+1] = 18; base.data[i+2] = 24; base.data[i+3] = 255;
            } else {
                // Interior pixel: if it's dirty brown or corrupted black bar
                const isBlackBar = (r < 40 && g < 40 && b < 40);
                const isDirty = (r > 80 && r < 190 && g < 120 && b < 100);
                if (isBlackBar || isDirty) {
                    // Check distance to edge
                    let touchesEdge = false;
                    for (const [dx, dy] of [[-1,0],[1,0],[0,-1],[0,1]]) {
                        const nx = x + dx, ny = y + dy;
                        if (nx >= 0 && nx < w && ny >= 0 && ny < h) {
                            const ni = (ny * w + nx) * 4;
                            if (base.data[ni] === 16 && base.data[ni+1] === 18 && base.data[ni+2] === 24) {
                                touchesEdge = true;
                                break;
                            }
                        }
                    }
                    if (touchesEdge) {
                        base.data[i] = 224; base.data[i+1] = 160; base.data[i+2] = 123; base.data[i+3] = 255;
                    } else {
                        base.data[i] = 242; base.data[i+1] = 189; base.data[i+2] = 153; base.data[i+3] = 255;
                    }
                }
            }
        }
    }
}

cleanHand(22, 50, 222, 246);
cleanHand(138, 164, 222, 246);

save(path.resolve('work_bruno_n/clean_base.png'), base);
console.log('Saved clean_base.png');
