const path = require('path');
const { decodePng } = require('../sprite_tools/png');
const raw = decodePng(path.resolve('assets/sprites/player_m_up_0.png'));

console.log('Image dimensions:', raw.w, 'x', raw.h);

// Let's inspect the bounding box of each feature
// 1. Remove the crotch artifact (x=90..94, y=244..254)
let artifactCount = 0;
for (let y = 244; y <= 254; y++) {
  for (let x = 90; x <= 94; x++) {
    const i = (y * raw.w + x) * 4;
    if (raw.data[i+3] >= 128) {
      // Check if it's the vertical spur surrounded by empty space on left or right
      const leftEmpty = raw.data[(y * raw.w + (x - 2)) * 4 + 3] < 128;
      const rightEmpty = raw.data[(y * raw.w + (x + 2)) * 4 + 3] < 128;
      if (leftEmpty && rightEmpty) {
        raw.data[i+3] = 0;
        artifactCount++;
      }
    }
  }
}
console.log('Removed dangling crotch artifact pixels:', artifactCount);
