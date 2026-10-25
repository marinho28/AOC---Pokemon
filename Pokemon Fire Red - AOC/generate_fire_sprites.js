const fs = require('fs');
const path = require('path');
const zlib = require('zlib');

// ==========================================
// PNG ENCODER (Pure Node.js, Zero External Libs)
// ==========================================
const crcTable = [];
for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) {
        c = ((c & 1) ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1));
    }
    crcTable[n] = c >>> 0;
}
function crc32(buf) {
    let c = 0xFFFFFFFF;
    for (let i = 0; i < buf.length; i++) {
        c = (crcTable[(c ^ buf[i]) & 0xFF] ^ (c >>> 8)) >>> 0;
    }
    return (c ^ 0xFFFFFFFF) >>> 0;
}

function createPng(width, height, rgbaBuffer) {
    const signature = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);

    // IHDR
    const ihdr = Buffer.alloc(13);
    ihdr.writeUInt32BE(width, 0);
    ihdr.writeUInt32BE(height, 4);
    ihdr[8] = 8; // 8-bit depth
    ihdr[9] = 6; // RGBA color type
    ihdr[10] = 0; // compression method
    ihdr[11] = 0; // filter method
    ihdr[12] = 0; // interlace method

    function makeChunk(type, data) {
        const len = data.length;
        const buf = Buffer.alloc(12 + len);
        buf.writeUInt32BE(len, 0);
        buf.write(type, 4, 4, 'ascii');
        data.copy(buf, 8);
        const crc = crc32(buf.subarray(4, 8 + len));
        buf.writeUInt32BE(crc, 8 + len);
        return buf;
    }

    const ihdrChunk = makeChunk('IHDR', ihdr);

    // Scanlines with filter byte 0
    const rowSize = 1 + width * 4;
    const rawData = Buffer.alloc(height * rowSize);
    for (let y = 0; y < height; y++) {
        rawData[y * rowSize] = 0;
        rgbaBuffer.copy(rawData, y * rowSize + 1, y * width * 4, (y + 1) * width * 4);
    }
    const compressed = zlib.deflateSync(rawData, { level: 9 });
    const idatChunk = makeChunk('IDAT', compressed);
    const iendChunk = makeChunk('IEND', Buffer.alloc(0));

    return Buffer.concat([signature, ihdrChunk, idatChunk, iendChunk]);
}

// ==========================================
// CANVAS BUFFER HELPER (2D Bitmap Manipulation)
// ==========================================
class PixelCanvas {
    constructor(w, h) {
        this.w = w;
        this.h = h;
        this.buf = Buffer.alloc(w * h * 4);
    }

    setPixel(x, y, r, g, b, a) {
        if (x < 0 || x >= this.w || y < 0 || y >= this.h || a <= 0) return;
        const idx = (Math.floor(y) * this.w + Math.floor(x)) * 4;
        const curA = this.buf[idx + 3] / 255;
        const inA = (a > 255 ? 255 : a) / 255;

        // Alpha over blending
        const outA = inA + curA * (1 - inA);
        if (outA <= 0) return;

        const curR = this.buf[idx + 0];
        const curG = this.buf[idx + 1];
        const curB = this.buf[idx + 2];

        const outR = Math.round((r * inA + curR * curA * (1 - inA)) / outA);
        const outG = Math.round((g * inA + curG * curA * (1 - inA)) / outA);
        const outB = Math.round((b * inA + curB * curA * (1 - inA)) / outA);

        this.buf[idx + 0] = Math.min(255, Math.max(0, outR));
        this.buf[idx + 1] = Math.min(255, Math.max(0, outG));
        this.buf[idx + 2] = Math.min(255, Math.max(0, outB));
        this.buf[idx + 3] = Math.round(outA * 255);
    }

    drawCircle(cx, cy, radius, r, g, b, a, soften = true) {
        const minX = Math.max(0, Math.floor(cx - radius - 2));
        const maxX = Math.min(this.w - 1, Math.ceil(cx + radius + 2));
        const minY = Math.max(0, Math.floor(cy - radius - 2));
        const maxY = Math.min(this.h - 1, Math.ceil(cy + radius + 2));

        for (let y = minY; y <= maxY; y++) {
            for (let x = minX; x <= maxX; x++) {
                const dist = Math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
                if (dist <= radius) {
                    let alphaFactor = 1.0;
                    if (soften && dist > radius - 1.5) {
                        alphaFactor = Math.max(0, (radius - dist) / 1.5);
                    }
                    this.setPixel(x, y, r, g, b, Math.round(a * alphaFactor));
                }
            }
        }
    }

    drawFlameBlob(cx, cy, rx, ry, angle = 0, innerR, innerG, innerB, outerR, outerG, outerB) {
        const maxR = Math.max(rx, ry) * 1.5;
        const minX = Math.max(0, Math.floor(cx - maxR));
        const maxX = Math.min(this.w - 1, Math.ceil(cx + maxR));
        const minY = Math.max(0, Math.floor(cy - maxR));
        const maxY = Math.min(this.h - 1, Math.ceil(cy + maxR));

        const cosA = Math.cos(-angle);
        const sinA = Math.sin(-angle);

        for (let y = minY; y <= maxY; y++) {
            for (let x = minX; x <= maxX; x++) {
                const dx = x - cx;
                const dy = y - cy;
                const rotX = dx * cosA - dy * sinA;
                const rotY = dx * sinA + dy * cosA;

                // Elliptical distance
                const normD = Math.sqrt((rotX / rx) * (rotX / rx) + (rotY / ry) * (rotY / ry));
                if (normD <= 1.0) {
                    // Multi-band palette interpolation
                    const t = normD;
                    let r, g, b, a = 255;
                    if (t < 0.25) {
                        // White-hot core
                        const f = t / 0.25;
                        r = Math.round(255 + (innerR - 255) * f);
                        g = Math.round(255 + (innerG - 255) * f);
                        b = Math.round(245 + (innerB - 245) * f);
                    } else if (t < 0.65) {
                        // Core to outer transition
                        const f = (t - 0.25) / 0.4;
                        r = Math.round(innerR + (outerR - innerR) * f);
                        g = Math.round(innerG + (outerG - innerG) * f);
                        b = Math.round(innerB + (outerB - innerB) * f);
                    } else {
                        // Outer rim to dark fiery outline
                        const f = (t - 0.65) / 0.35;
                        r = Math.round(outerR * (1 - f * 0.45));
                        g = Math.round(outerG * (1 - f * 0.7));
                        b = Math.round(outerB * (1 - f * 0.7));
                        if (t > 0.88) {
                            a = Math.round(255 * (1.0 - (t - 0.88) / 0.12));
                        }
                    }
                    this.setPixel(x, y, r, g, b, a);
                }
            }
        }
    }

    drawSpark(cx, cy, length, angle, r = 255, g = 240, b = 100) {
        const dx = Math.cos(angle);
        const dy = Math.sin(angle);
        for (let i = 0; i <= length; i++) {
            const x = Math.round(cx + dx * i);
            const y = Math.round(cy + dy * i);
            const fade = 1.0 - (i / length) * 0.5;
            this.setPixel(x, y, r, Math.round(g * fade), Math.round(b * fade * 0.6), Math.round(255 * fade));
        }
        // Small cross sparkle at head
        this.setPixel(Math.round(cx), Math.round(cy - 1), r, g, b, 230);
        this.setPixel(Math.round(cx), Math.round(cy + 1), r, g, b, 230);
        this.setPixel(Math.round(cx - 1), Math.round(cy), r, g, b, 230);
        this.setPixel(Math.round(cx + 1), Math.round(cy), r, g, b, 230);
    }

    drawSmokeParticle(cx, cy, radius, density = 0.85) {
        const minX = Math.max(0, Math.floor(cx - radius - 2));
        const maxX = Math.min(this.w - 1, Math.ceil(cx + radius + 2));
        const minY = Math.max(0, Math.floor(cy - radius - 2));
        const maxY = Math.min(this.h - 1, Math.ceil(cy + radius + 2));

        for (let y = minY; y <= maxY; y++) {
            for (let x = minX; x <= maxX; x++) {
                const dist = Math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
                if (dist <= radius) {
                    const norm = dist / radius;
                    const alpha = Math.round(200 * density * (1.0 - norm * norm));
                    const shade = Math.round(45 + norm * 25);
                    this.setPixel(x, y, shade + 6, shade, shade + 3, alpha);
                }
            }
        }
    }

    flipHorizontal() {
        const flipped = new PixelCanvas(this.w, this.h);
        for (let y = 0; y < this.h; y++) {
            for (let x = 0; x < this.w; x++) {
                const srcIdx = (y * this.w + x) * 4;
                const dstIdx = (y * this.w + (this.w - 1 - x)) * 4;
                flipped.buf[dstIdx + 0] = this.buf[srcIdx + 0];
                flipped.buf[dstIdx + 1] = this.buf[srcIdx + 1];
                flipped.buf[dstIdx + 2] = this.buf[srcIdx + 2];
                flipped.buf[dstIdx + 3] = this.buf[srcIdx + 3];
            }
        }
        return flipped;
    }

    toPng() {
        return createPng(this.w, this.h, this.buf);
    }
}

// ==========================================
// GOLPE 1: BRASA (Ember) - 6 FRAMES (96x96)
// Projectile with glowing trail + Impact burst
// ==========================================
function generateBrasaFrames() {
    const W = 96, H = 96;
    const frames = [];

    // Angle of flight: from bottom-left to top-right (standard player attack angle ~ -25 deg)
    const angle = -0.45;

    // --- FRAME 0: Ignição e Disparo Inicial (Start from mouth/user) ---
    {
        const c = new PixelCanvas(W, H);
        const cx = 32, cy = 60;
        // Pre-launch glowing fire spark
        c.drawFlameBlob(cx, cy, 14, 12, angle, 255, 200, 30, 240, 50, 15);
        c.drawFlameBlob(cx + 4, cy - 3, 8, 6, angle, 255, 255, 200, 255, 140, 20);
        // Ejected forward sparks
        c.drawSpark(cx + 12, cy - 8, 8, angle - 0.2);
        c.drawSpark(cx + 10, cy - 3, 10, angle);
        c.drawSpark(cx + 8, cy + 4, 7, angle + 0.3);
        // Small puff of start smoke
        c.drawSmokeParticle(cx - 10, cy + 6, 9, 0.65);
        c.drawSmokeParticle(cx - 6, cy + 12, 7, 0.5);
        frames.push(c);
    }

    // --- FRAME 1: Projétil Acelerando com Cauda (Stretching into projectile) ---
    {
        const c = new PixelCanvas(W, H);
        const cx = 46, cy = 50;
        // Flaming tail streaming backward
        c.drawFlameBlob(cx - 18, cy + 9, 8, 5, angle, 255, 110, 10, 180, 25, 5);
        c.drawFlameBlob(cx - 10, cy + 5, 13, 8, angle, 255, 160, 20, 220, 35, 10);
        // Main fireball head
        c.drawFlameBlob(cx, cy, 18, 12, angle, 255, 215, 40, 245, 50, 15);
        c.drawFlameBlob(cx + 4, cy - 2, 10, 7, angle, 255, 255, 220, 255, 180, 30);
        // Flying sparks along the trajectory
        c.drawSpark(cx - 24, cy + 14, 6, angle + 3.14);
        c.drawSpark(cx - 16, cy + 16, 5, angle + 3.0);
        c.drawSpark(cx + 14, cy - 8, 7, angle);
        frames.push(c);
    }

    // --- FRAME 2: Projétil em Voo Pleno Cortando o Ar (Full flight blazing comet) ---
    {
        const c = new PixelCanvas(W, H);
        const cx = 58, cy = 40;
        // Fiery flame tongues trailing behind
        c.drawFlameBlob(cx - 30, cy + 15, 6, 4, angle, 240, 90, 10, 160, 20, 5);
        c.drawFlameBlob(cx - 20, cy + 10, 12, 7, angle, 255, 140, 15, 210, 30, 10);
        c.drawFlameBlob(cx - 9, cy + 4, 16, 10, angle, 255, 190, 30, 235, 45, 15);
        // Intense fireball core
        c.drawFlameBlob(cx + 2, cy - 1, 20, 13, angle, 255, 230, 60, 250, 60, 15);
        c.drawFlameBlob(cx + 8, cy - 4, 11, 7, angle, 255, 255, 240, 255, 200, 40);
        // Trail particles and speed lines
        c.drawSpark(cx - 32, cy + 20, 8, angle + 2.9);
        c.drawSpark(cx - 22, cy + 18, 6, angle + 3.2);
        c.drawSpark(cx + 18, cy - 9, 8, angle);
        frames.push(c);
    }

    // --- FRAME 3: Impacto Frontal no Alvo (First impact contact burst) ---
    {
        const c = new PixelCanvas(W, H);
        const cx = 50, cy = 48; // Centered on target
        // Compressed impact core
        c.drawFlameBlob(cx, cy, 26, 24, 0, 255, 255, 230, 255, 160, 20);
        c.drawFlameBlob(cx, cy, 32, 30, 0, 255, 210, 40, 230, 40, 10);
        // 4-directional explosion spikes
        c.drawFlameBlob(cx + 20, cy - 16, 14, 8, -0.7, 255, 220, 50, 220, 30, 10);
        c.drawFlameBlob(cx - 18, cy + 16, 14, 8, -0.7, 255, 220, 50, 220, 30, 10);
        c.drawFlameBlob(cx - 18, cy - 16, 12, 7, 0.7, 255, 200, 40, 220, 30, 10);
        c.drawFlameBlob(cx + 18, cy + 16, 12, 7, 0.7, 255, 200, 40, 220, 30, 10);
        // Bright radial sparks
        for (let a = 0; a < 6.28; a += 0.8) {
            c.drawSpark(cx + Math.cos(a) * 12, cy + Math.sin(a) * 12, 10, a);
        }
        frames.push(c);
    }

    // --- FRAME 4: Detonação e Dispersão de Brasas (Expanding fire burst) ---
    {
        const c = new PixelCanvas(W, H);
        const cx = 50, cy = 48;
        // Central ring hollows as fire expands
        c.drawFlameBlob(cx, cy, 34, 32, 0, 255, 160, 25, 210, 35, 10);
        c.drawFlameBlob(cx - 12, cy - 10, 18, 14, -0.5, 255, 230, 50, 240, 50, 15);
        c.drawFlameBlob(cx + 14, cy - 8, 16, 13, 0.6, 255, 220, 45, 240, 50, 15);
        c.drawFlameBlob(cx - 8, cy + 14, 15, 12, 0.2, 255, 210, 40, 230, 40, 10);
        c.drawFlameBlob(cx + 12, cy + 12, 17, 13, -0.4, 255, 210, 40, 230, 40, 10);
        // Center white flash fading
        c.drawFlameBlob(cx, cy, 14, 12, 0, 255, 255, 220, 255, 180, 30);
        // Outer scattering glowing embers
        c.drawSpark(cx - 30, cy - 18, 7, -2.4);
        c.drawSpark(cx + 32, cy - 14, 8, -0.5);
        c.drawSpark(cx - 26, cy + 26, 7, 2.3);
        c.drawSpark(cx + 28, cy + 24, 8, 0.8);
        c.drawSpark(cx, cy - 34, 9, -1.57);
        // Starting smoke puffs
        c.drawSmokeParticle(cx - 16, cy - 18, 10, 0.6);
        c.drawSmokeParticle(cx + 18, cy + 14, 11, 0.55);
        frames.push(c);
    }

    // --- FRAME 5: Cinzas Flutuantes e Fumaça (Dissipating embers & smoke) ---
    {
        const c = new PixelCanvas(W, H);
        const cx = 50, cy = 46;
        // Soft billowing smoke clouds
        c.drawSmokeParticle(cx - 14, cy - 12, 16, 0.75);
        c.drawSmokeParticle(cx + 16, cy - 10, 15, 0.7);
        c.drawSmokeParticle(cx, cy + 8, 18, 0.65);
        c.drawSmokeParticle(cx - 8, cy - 22, 12, 0.6);
        c.drawSmokeParticle(cx + 12, cy - 20, 13, 0.6);
        // Floating residual glowing ember sparks
        c.drawCircle(cx - 18, cy - 16, 2.5, 255, 180, 30, 240);
        c.drawCircle(cx + 14, cy - 22, 2.0, 255, 210, 50, 250);
        c.drawCircle(cx - 6, cy - 8, 2.0, 255, 140, 20, 220);
        c.drawCircle(cx + 22, cy - 6, 2.5, 255, 170, 30, 230);
        c.drawCircle(cx + 4, cy + 4, 1.8, 255, 120, 15, 200);
        c.drawCircle(cx - 12, cy + 12, 2.0, 240, 90, 10, 180);
        frames.push(c);
    }

    return frames;
}

// ==========================================
// GOLPE 2: CHURRASCADA (Flamethrower/Inferno) - 7 FRAMES (128x128)
// Roaring stream vortex + Giant erupting firestorm
// ==========================================
function generateChurrascadaFrames() {
    const W = 128, H = 128;
    const frames = [];

    const angle = -0.42;

    // --- FRAME 0: Carga Térmica & Ignição Vulcânica ---
    {
        const c = new PixelCanvas(W, H);
        const cx = 40, cy = 82;
        // Swirling thermal aura
        c.drawFlameBlob(cx, cy, 24, 20, angle, 255, 200, 30, 220, 30, 10);
        c.drawFlameBlob(cx + 8, cy - 6, 16, 12, angle, 255, 245, 160, 255, 160, 20);
        c.drawFlameBlob(cx + 12, cy - 8, 8, 7, angle, 255, 255, 255, 255, 220, 80);
        // Roaring flame flares leaping forward
        c.drawFlameBlob(cx + 22, cy - 14, 14, 7, angle - 0.25, 255, 180, 25, 230, 40, 10);
        c.drawFlameBlob(cx + 18, cy - 4, 12, 6, angle + 0.35, 255, 180, 25, 230, 40, 10);
        // Powerful spark bursts
        c.drawSpark(cx + 28, cy - 18, 12, angle);
        c.drawSpark(cx + 24, cy - 8, 10, angle + 0.3);
        c.drawSpark(cx + 16, cy - 26, 9, angle - 0.4);
        c.drawSmokeParticle(cx - 16, cy + 10, 14, 0.7);
        frames.push(c);
    }

    // --- FRAME 1: Lança-Chamas / Onda Inicial de Fogo (Erupting forward stream) ---
    {
        const c = new PixelCanvas(W, H);
        const cx = 56, cy = 70;
        // Backstream
        c.drawFlameBlob(cx - 26, cy + 14, 14, 10, angle, 255, 140, 20, 190, 25, 5);
        c.drawFlameBlob(cx - 12, cy + 6, 20, 14, angle, 255, 180, 30, 230, 45, 10);
        // Main forward surging torrent
        c.drawFlameBlob(cx + 8, cy - 4, 26, 17, angle, 255, 225, 50, 245, 60, 15);
        c.drawFlameBlob(cx + 20, cy - 10, 20, 13, angle, 255, 250, 160, 255, 160, 20);
        c.drawFlameBlob(cx + 26, cy - 13, 11, 7, angle, 255, 255, 255, 255, 230, 80);
        // Leaping flame forks
        c.drawFlameBlob(cx + 26, cy - 24, 14, 7, angle - 0.5, 255, 190, 30, 220, 35, 10);
        c.drawFlameBlob(cx + 30, cy + 4, 15, 8, angle + 0.4, 255, 190, 30, 220, 35, 10);
        // Fiery embers spraying forward
        c.drawSpark(cx + 38, cy - 18, 12, angle);
        c.drawSpark(cx + 34, cy - 30, 10, angle - 0.3);
        c.drawSpark(cx + 36, cy + 10, 11, angle + 0.35);
        frames.push(c);
    }

    // --- FRAME 2: Vórtice Gigante de Fogo em Voo (Massive swirling flame storm traveling) ---
    {
        const c = new PixelCanvas(W, H);
        const cx = 70, cy = 56;
        // Wide churning fire vortex
        c.drawFlameBlob(cx - 36, cy + 18, 18, 11, angle, 255, 130, 15, 180, 20, 5);
        c.drawFlameBlob(cx - 18, cy + 9, 26, 17, angle, 255, 180, 30, 230, 45, 10);
        c.drawFlameBlob(cx + 4, cy - 2, 34, 23, angle, 255, 230, 60, 250, 70, 15);
        c.drawFlameBlob(cx + 18, cy - 8, 25, 16, angle, 255, 255, 180, 255, 190, 40);
        c.drawFlameBlob(cx + 26, cy - 12, 14, 9, angle, 255, 255, 255, 255, 235, 100);
        // Spiraling flame curls surrounding the blast
        c.drawFlameBlob(cx + 12, cy - 28, 20, 9, angle - 0.6, 255, 200, 35, 225, 40, 10);
        c.drawFlameBlob(cx + 16, cy + 20, 22, 10, angle + 0.5, 255, 200, 35, 225, 40, 10);
        c.drawFlameBlob(cx + 34, cy - 20, 16, 8, angle - 0.2, 255, 230, 60, 240, 50, 15);
        // Plasma spark storm
        c.drawSpark(cx + 46, cy - 22, 14, angle);
        c.drawSpark(cx + 38, cy - 36, 12, angle - 0.4);
        c.drawSpark(cx + 42, cy + 18, 13, angle + 0.4);
        c.drawSpark(cx - 42, cy + 26, 8, angle + 3.1);
        frames.push(c);
    }

    // --- FRAME 3: Impacto Devastador no Alvo (Smashing onto the foe) ---
    {
        const c = new PixelCanvas(W, H);
        const cx = 64, cy = 64; // Direct on defender
        // Colossal flame explosion envelope
        c.drawFlameBlob(cx, cy, 48, 44, 0, 255, 210, 40, 220, 35, 10);
        c.drawFlameBlob(cx, cy, 38, 34, 0, 255, 245, 120, 255, 140, 20);
        c.drawFlameBlob(cx, cy, 24, 20, 0, 255, 255, 255, 255, 220, 80);
        // Impact crests reaching up and down
        c.drawFlameBlob(cx - 28, cy - 24, 26, 14, -0.8, 255, 220, 50, 230, 45, 10);
        c.drawFlameBlob(cx + 28, cy - 24, 26, 14, 0.8, 255, 220, 50, 230, 45, 10);
        c.drawFlameBlob(cx - 26, cy + 24, 24, 13, 0.7, 255, 200, 40, 220, 35, 10);
        c.drawFlameBlob(cx + 26, cy + 24, 24, 13, -0.7, 255, 200, 40, 220, 35, 10);
        // Violent radial spark shower
        for (let a = 0; a < 6.28; a += 0.52) {
            c.drawSpark(cx + Math.cos(a) * 20, cy + Math.sin(a) * 20, 16, a);
        }
        frames.push(c);
    }

    // --- FRAME 4: Inferno Total / Pilar de Labaredas (Towering Pillar Explosion) ---
    {
        const c = new PixelCanvas(W, H);
        const cx = 64, cy = 60;
        // Giant towering blaze filling the frame
        c.drawFlameBlob(cx, cy + 12, 54, 46, 0, 255, 170, 25, 200, 25, 5);
        c.drawFlameBlob(cx, cy - 8, 48, 50, 0, 255, 215, 45, 235, 50, 10);
        // Piercing top flame towers
        c.drawFlameBlob(cx - 18, cy - 36, 26, 16, -1.3, 255, 240, 70, 245, 60, 15);
        c.drawFlameBlob(cx + 18, cy - 36, 26, 16, -1.8, 255, 240, 70, 245, 60, 15);
        c.drawFlameBlob(cx, cy - 44, 22, 14, -1.57, 255, 255, 180, 255, 190, 40);
        // Blazing white heart
        c.drawFlameBlob(cx, cy - 6, 28, 24, 0, 255, 255, 255, 255, 210, 60);
        // Surrounding volcanic eruption of sparks
        for (let a = 0; a < 6.28; a += 0.45) {
            const rDist = 32 + (a * 10) % 18;
            c.drawSpark(cx + Math.cos(a) * rDist, cy + Math.sin(a) * rDist, 14, a);
        }
        frames.push(c);
    }

    // --- FRAME 5: Redemoinho de Fogo & Chamas em Dispersão ---
    {
        const c = new PixelCanvas(W, H);
        const cx = 64, cy = 60;
        // Outer flame tongues curling into smoke
        c.drawFlameBlob(cx - 24, cy - 20, 30, 20, -0.6, 255, 180, 30, 210, 35, 10);
        c.drawFlameBlob(cx + 24, cy - 18, 28, 19, 0.7, 255, 180, 30, 210, 35, 10);
        c.drawFlameBlob(cx - 18, cy + 22, 26, 18, 0.4, 240, 140, 20, 190, 25, 5);
        c.drawFlameBlob(cx + 20, cy + 20, 27, 18, -0.4, 240, 140, 20, 190, 25, 5);
        c.drawFlameBlob(cx, cy, 32, 28, 0, 255, 210, 45, 230, 40, 10);
        // Rising billows of smoke
        c.drawSmokeParticle(cx - 24, cy - 38, 20, 0.75);
        c.drawSmokeParticle(cx + 26, cy - 36, 19, 0.75);
        c.drawSmokeParticle(cx, cy - 46, 22, 0.8);
        c.drawSmokeParticle(cx - 36, cy, 18, 0.65);
        c.drawSmokeParticle(cx + 36, cy + 4, 18, 0.65);
        // Swirling embers
        c.drawCircle(cx - 26, cy - 26, 3.0, 255, 210, 50, 240);
        c.drawCircle(cx + 28, cy - 24, 3.0, 255, 200, 40, 240);
        c.drawCircle(cx - 8, cy - 38, 2.5, 255, 230, 70, 250);
        c.drawCircle(cx + 12, cy - 42, 2.8, 255, 220, 60, 250);
        c.drawCircle(cx - 32, cy + 18, 2.5, 245, 140, 20, 220);
        c.drawCircle(cx + 34, cy + 16, 2.5, 245, 140, 20, 220);
        frames.push(c);
    }

    // --- FRAME 6: Nuvem de Fumaça Vulcânica & Cinzas Incandescentes ---
    {
        const c = new PixelCanvas(W, H);
        const cx = 64, cy = 56;
        // Deep smoke cloud formation
        c.drawSmokeParticle(cx, cy, 30, 0.85);
        c.drawSmokeParticle(cx - 24, cy - 18, 25, 0.8);
        c.drawSmokeParticle(cx + 26, cy - 16, 26, 0.8);
        c.drawSmokeParticle(cx - 12, cy - 36, 22, 0.75);
        c.drawSmokeParticle(cx + 16, cy - 34, 24, 0.75);
        c.drawSmokeParticle(cx, cy + 24, 24, 0.7);
        // Dim lingering fire centers inside the smoke
        c.drawCircle(cx - 10, cy - 8, 8, 240, 110, 15, 140, true);
        c.drawCircle(cx + 12, cy - 4, 9, 240, 110, 15, 140, true);
        // Bright drifting embers in the wind
        c.drawCircle(cx - 28, cy - 36, 2.2, 255, 180, 30, 220);
        c.drawCircle(cx + 22, cy - 44, 2.5, 255, 210, 50, 240);
        c.drawCircle(cx - 6, cy - 50, 2.0, 255, 200, 40, 230);
        c.drawCircle(cx + 34, cy - 20, 2.2, 255, 160, 25, 210);
        c.drawCircle(cx - 32, cy + 10, 1.8, 240, 120, 20, 190);
        c.drawCircle(cx + 18, cy + 16, 2.0, 240, 130, 20, 190);
        frames.push(c);
    }

    return frames;
}

// ==========================================
// PREVIEW SHEET GENERATOR (All frames in 1 image)
// ==========================================
function generatePreviewSheet(brasaFrames, churrascadaFrames) {
    const sheetW = 128 * 7 + 40;
    const sheetH = 96 + 128 + 90;
    const canvas = new PixelCanvas(sheetW, sheetH);

    // Dark sleek background
    for (let y = 0; y < sheetH; y++) {
        for (let x = 0; x < sheetW; x++) {
            canvas.setPixel(x, y, 16, 20, 28, 255);
        }
    }

    // Row 1: Brasa (96x96, 6 frames)
    const brasaY = 40;
    for (let i = 0; i < brasaFrames.length; i++) {
        const frame = brasaFrames[i];
        const startX = 20 + i * 140;
        // Frame card background
        for (let fy = 0; fy < 96; fy++) {
            for (let fx = 0; fx < 96; fx++) {
                canvas.setPixel(startX + fx, brasaY + fy, 26, 32, 44, 255);
            }
        }
        // Blit frame
        for (let fy = 0; fy < frame.h; fy++) {
            for (let fx = 0; fx < frame.w; fx++) {
                const sIdx = (fy * frame.w + fx) * 4;
                const r = frame.buf[sIdx + 0];
                const g = frame.buf[sIdx + 1];
                const b = frame.buf[sIdx + 2];
                const a = frame.buf[sIdx + 3];
                canvas.setPixel(startX + fx, brasaY + fy, r, g, b, a);
            }
        }
    }

    // Row 2: Churrascada (128x128, 7 frames)
    const churrascadaY = brasaY + 96 + 35;
    for (let i = 0; i < churrascadaFrames.length; i++) {
        const frame = churrascadaFrames[i];
        const startX = 20 + i * 135;
        // Frame card background
        for (let fy = 0; fy < 128; fy++) {
            for (let fx = 0; fx < 128; fx++) {
                canvas.setPixel(startX + fx, churrascadaY + fy, 26, 32, 44, 255);
            }
        }
        // Blit frame
        for (let fy = 0; fy < frame.h; fy++) {
            for (let fx = 0; fx < frame.w; fx++) {
                const sIdx = (fy * frame.w + fx) * 4;
                const r = frame.buf[sIdx + 0];
                const g = frame.buf[sIdx + 1];
                const b = frame.buf[sIdx + 2];
                const a = frame.buf[sIdx + 3];
                canvas.setPixel(startX + fx, churrascadaY + fy, r, g, b, a);
            }
        }
    }

    return canvas;
}

// ==========================================
// MAIN EXECUTION
// ==========================================
console.log('Generating Fire Sprites for Pokemon Fire Red - AOC...');
const outDir = path.resolve(__dirname, 'assets', 'effects');
if (!fs.existsSync(outDir)) {
    fs.mkdirSync(outDir, { recursive: true });
}

// 1. Generate Brasa
console.log('-> Generating Brasa (Ember) frames (96x96)...');
const brasaFrames = generateBrasaFrames();
for (let i = 0; i < brasaFrames.length; i++) {
    const f = brasaFrames[i];
    const file = path.join(outDir, `brasa_${i}.png`);
    fs.writeFileSync(file, f.toPng());
    console.log(`   Saved ${file} (${f.w}x${f.h})`);

    // Reversed version for enemy -> player attacks
    const fRev = f.flipHorizontal();
    const fileRev = path.join(outDir, `brasa_rev_${i}.png`);
    fs.writeFileSync(fileRev, fRev.toPng());
}

// 2. Generate Churrascada
console.log('-> Generating Churrascada (Flamethrower/Inferno) frames (128x128)...');
const churrascadaFrames = generateChurrascadaFrames();
for (let i = 0; i < churrascadaFrames.length; i++) {
    const f = churrascadaFrames[i];
    const file = path.join(outDir, `churrascada_${i}.png`);
    fs.writeFileSync(file, f.toPng());
    console.log(`   Saved ${file} (${f.w}x${f.h})`);

    // Reversed version
    const fRev = f.flipHorizontal();
    const fileRev = path.join(outDir, `churrascada_rev_${i}.png`);
    fs.writeFileSync(fileRev, fRev.toPng());
}

// 3. Generate Preview Sheet
console.log('-> Generating combined preview sheet...');
const previewCanvas = generatePreviewSheet(brasaFrames, churrascadaFrames);
const previewFile = path.join(outDir, 'preview_fire_moves.png');
fs.writeFileSync(previewFile, previewCanvas.toPng());
console.log(`   Saved ${previewFile} (${previewCanvas.w}x${previewCanvas.h})`);

console.log('All fire effect sprites generated successfully!');
