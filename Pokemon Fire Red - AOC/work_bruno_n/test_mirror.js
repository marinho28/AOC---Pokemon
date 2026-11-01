const path = require('path');
const { decodePng, save } = require('../sprite_tools/png');
const base = decodePng(path.resolve('assets/sprites/player_m_up_0.png'));

// Mirror left hand (x: 23..48, y: 218..245) to right hand
// Left hand bounds: minX = 23, maxX = 48 -> width = 26
// Right hand bounds: minX = 138, maxX = 163 -> width = 26
// For any point in left hand: rx = 163 - (x - 23) = 186 - x
for (let y = 218; y <= 245; y++) {
    for (let lx = 23; lx <= 48; lx++) {
        const li = (y * base.w + lx) * 4;
        const rx = 186 - lx;
        const ri = (y * base.w + rx) * 4;
        if (base.data[li+3] >= 128) {
            base.data[ri] = base.data[li];
            base.data[ri+1] = base.data[li+1];
            base.data[ri+2] = base.data[li+2];
            base.data[ri+3] = 255;
        } else {
            base.data[ri+3] = 0;
        }
    }
}

save(path.resolve('work_bruno_n/test_mirrored_hand.png'), base);
console.log('Saved test_mirrored_hand.png');
