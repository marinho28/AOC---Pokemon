const { decodePng, save } = require('./png');
const path = require('path');

const img = decodePng('assets/sprites/player_f_up_0.png');
const w = img.w, h = img.h;

// 1. Remove floating black severed foot bar at x: 40..75, y: 260..275
for (let y = 260; y <= 275; y++) {
    for (let x = 38; x <= 75; x++) {
        const i = (y * w + x) * 4;
        img.data[i+3] = 0;
    }
}

// 2. Remove dangling line between legs at x: 90..94, y: 235..255
for (let y = 235; y <= 255; y++) {
    for (let x = 90; x <= 94; x++) {
        const i = (y * w + x) * 4;
        img.data[i+3] = 0;
    }
}

// 3. Reconstruct left leg from y=240 down to y=312 by mirroring the right leg (x: 96..142)
// Symmetrical axis between legs: center is at x = 92
// Right leg is at rx = 96..138. Mirrored left leg goes to lx = 92 - (rx - 92) = 184 - rx.
for (let y = 240; y <= 312; y++) {
    for (let rx = 94; rx <= 140; rx++) {
        const ri = (y * w + rx) * 4;
        if (img.data[ri+3] > 128) {
            const lx = 184 - rx;
            const li = (y * w + lx) * 4;
            img.data[li] = img.data[ri];
            img.data[li+1] = img.data[ri+1];
            img.data[li+2] = img.data[ri+2];
            img.data[li+3] = 255;
        }
    }
}

// 4. Sanitize hands
function cleanHand(minX, maxX, minY, maxY) {
    for (let y = minY; y <= maxY; y++) {
        for (let x = minX; x <= maxX; x++) {
            const i = (y * w + x) * 4;
            if (img.data[i+3] < 128) continue;
            const r = img.data[i], g = img.data[i+1], b = img.data[i+2];
            if (g > r && g > b && y <= 217) continue;

            let isBorder = false;
            const dirs = [[-1,0],[1,0],[0,-1],[0,1]];
            for (const [dx, dy] of dirs) {
                const ni = ((y + dy) * w + (x + dx)) * 4;
                if (img.data[ni+3] < 128) { isBorder = true; break; }
            }
            if (isBorder) {
                img.data[i] = 16; img.data[i+1] = 18; img.data[i+2] = 24;
            } else {
                if (y > maxY - 4 || x === minX + 1 || x === maxX - 1) {
                    img.data[i] = 214; img.data[i+1] = 147; img.data[i+2] = 110;
                } else {
                    img.data[i] = 235; img.data[i+1] = 176; img.data[i+2] = 137;
                }
            }
        }
    }
}
cleanHand(28, 52, 214, 245);
cleanHand(136, 162, 214, 245);

// 5. Fill solid hair & hoodie under ponytail base
for (let y = 100; y <= 150; y++) {
    for (let x = 75; x <= 115; x++) {
        const i = (y * w + x) * 4;
        if (img.data[i+3] < 200) {
            if (y <= 138) {
                img.data[i] = 79; img.data[i+1] = 46; img.data[i+2] = 27; img.data[i+3] = 255;
            } else {
                img.data[i] = 24; img.data[i+1] = 90; img.data[i+2] = 40; img.data[i+3] = 255;
            }
        }
    }
}

save('sprite_tools/out/bianca_clean_base.png', img);
console.log('Saved bianca_clean_base.png');
