const hipY = 238;
const leftBaseH = 52;  // 290 - 238
const rightBaseH = 74; // 312 - 238

function calcY(hip, baseH, scaleY, dy, bobY) {
    return Math.round(hip + baseH * scaleY + dy + bobY);
}

console.log('--- WALK CYCLE TEST ---');
const walkParams = [
    // 0: Contact Left
    { lScale: 1.18, lDy: 0, rScale: 0.98, rDy: 0, bobY: 0 },
    // 1: Peak Left lift, Right drive
    { lScale: 0.82, lDy: -3, rScale: 1.02, rDy: +1, bobY: +1 },
    // 2: Passing Left
    { lScale: 1.05, lDy: 0, rScale: 0.90, rDy: 0, bobY: 0 },
    // 3: High Point
    { lScale: 1.30, lDy: 0, rScale: 0.88, rDy: 0, bobY: -2 },
    // 4: Contact Right
    { lScale: 1.38, lDy: 0, rScale: 0.82, rDy: 0, bobY: 0 },
    // 5: Peak Right lift, Left drive
    { lScale: 1.45, lDy: +1, rScale: 0.60, rDy: -3, bobY: +1 },
    // 6: Passing Right
    { lScale: 1.25, lDy: 0, rScale: 0.74, rDy: 0, bobY: 0 },
    // 7: High Point
    { lScale: 1.28, lDy: 0, rScale: 0.90, rDy: 0, bobY: -2 }
];

walkParams.forEach((p, i) => {
    const ly = calcY(hipY, leftBaseH, p.lScale, p.lDy, p.bobY);
    const ry = calcY(hipY, rightBaseH, p.rScale, p.rDy, p.bobY);
    console.log(`Walk ${i}: left=${ly}, right=${ry}, max=${Math.max(ly, ry)}, dy=${ly - ry}`);
});

console.log('\n--- RUN CYCLE TEST ---');
const runParams = [
    // 0: Drive Contact Right, Left kickback
    { lScale: 0.78, lDy: -4, rScale: 1.01, rDy: +1, bobY: 0 },
    // 1: Peak Kickback Left, Deep Drive Right
    { lScale: 0.60, lDy: -6, rScale: 1.03, rDy: +2, bobY: +1 },
    // 2: Push-off Right
    { lScale: 0.85, lDy: 0, rScale: 0.96, rDy: 0, bobY: 0 },
    // 3: AIRBORNE FLIGHT PHASE 1 (Both feet off ground!)
    { lScale: 0.72, lDy: -4, rScale: 0.66, rDy: -2, bobY: -1 },
    // 4: Drive Contact Left, Right kickback
    { lScale: 1.40, lDy: +1, rScale: 0.68, rDy: -4, bobY: 0 },
    // 5: Peak Kickback Right, Deep Drive Left
    { lScale: 1.44, lDy: +2, rScale: 0.44, rDy: -6, bobY: +1 },
    // 6: Push-off Left
    { lScale: 1.34, lDy: 0, rScale: 0.74, rDy: 0, bobY: 0 },
    // 7: AIRBORNE FLIGHT PHASE 2 (Both feet off ground!)
    { lScale: 0.90, lDy: -2, rScale: 0.52, rDy: -4, bobY: -1 }
];

runParams.forEach((p, i) => {
    const ly = calcY(hipY, leftBaseH, p.lScale, p.lDy, p.bobY);
    const ry = calcY(hipY, rightBaseH, p.rScale, p.rDy, p.bobY);
    console.log(`Run ${i}: left=${ly}, right=${ry}, max=${Math.max(ly, ry)}, dy=${ly - ry}`);
});
