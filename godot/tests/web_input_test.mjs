import assert from 'node:assert/strict';
import { writeFile } from 'node:fs/promises';
import { setTimeout as sleep } from 'node:timers/promises';

const [debugURL, gameURL, capture, expectation = 'fixed'] = process.argv.slice(2);
const tab = (await fetch(debugURL + '/json/list').then(r => r.json())).find(t => t.type === 'page');
const ws = new WebSocket(tab.webSocketDebuggerUrl);
await new Promise((resolve, reject) => {
    ws.onopen = resolve;
    ws.onerror = reject;
});
let nextId = 0;
const pending = new Map();
const errors = [];
ws.onmessage = ({ data }) => {
    const message = JSON.parse(data);
    if (message.method === 'Runtime.exceptionThrown') errors.push(message.params.exceptionDetails);
    if (message.method === 'Runtime.consoleAPICalled') {
        const { type, args } = message.params;
        const line = args.map(arg => arg.value ?? arg.description).join(' ');
        if (type === 'error' || line.includes('ERROR:')) errors.push(line);
        console.log('Browser', type, line);
    }
    if (!pending.has(message.id)) return;
    const { resolve, reject } = pending.get(message.id);
    pending.delete(message.id);
    if (message.error) reject(new Error(JSON.stringify(message.error)));
    else resolve(message.result);
};
const call = (method, params = {}) => new Promise((resolve, reject) => {
    const id = ++nextId;
    const timer = setTimeout(() => {
        pending.delete(id);
        reject(new Error('DevTools timed out on ' + method));
    }, 20000);
    pending.set(id, {
        resolve: value => { clearTimeout(timer); resolve(value); },
        reject: error => { clearTimeout(timer); reject(error); },
    });
    ws.send(JSON.stringify({ id, method, params }));
});
async function js(expression) {
    const reply = await call('Runtime.evaluate', { expression, returnByValue: true });
    assert(!reply.exceptionDetails, JSON.stringify(reply.exceptionDetails));
    return reply.result.value;
}
const read = () => js('({ ...window.qaState, lock: !!document.pointerLockElement, backing: document.querySelector("canvas")?.width })');
async function wait(label, predicate, timeout = 12000) {
    const deadline = Date.now() + timeout;
    let state;
    do {
        state = await read();
        if (predicate(state)) return state;
        await sleep(100);
    } while (Date.now() < deadline);
    assert.fail(label + ' ' + JSON.stringify(state));
}
const key = (type, key, code, windowsVirtualKeyCode, modifiers = 0) =>
    call('Input.dispatchKeyEvent', { type, key, code, windowsVirtualKeyCode, modifiers });
async function press(letter, code, vk) {
    await key('rawKeyDown', letter, code, vk);
    await key('keyUp', letter, code, vk);
}
const mouse = (type, x, y, extra = {}) => call('Input.dispatchMouseEvent', { type, x, y, ...extra });
async function click(x, y) {
    await mouse('mousePressed', x, y, { button: 'left', buttons: 1, clickCount: 1 });
    await mouse('mouseReleased', x, y, { button: 'left', buttons: 0, clickCount: 1 });
}
const metrics = deviceScaleFactor =>
    call('Emulation.setDeviceMetricsOverride', { width: 960, height: 600, deviceScaleFactor, mobile: false });

try {
    await call('Page.enable');
    await call('Runtime.enable');
    await call('Page.bringToFront');
    await metrics(1);
    await call('Page.navigate', { url: gameURL });
    await wait('fresh title', s => s.mode === 'title', 120000);
    await click(245, 372);
    await wait('title opens creator', s => s.mode === 'create');
    if (expectation === 'baseline') await click(270, 512);
    else await press('Enter', 'Enter', 13);
    const start = await wait('start on foot without lock', s => s.mode === 'walk' && !s.lock);
    await key('rawKeyDown', 'w', 'KeyW', 87);
    const moved = await wait('W moves the hero from the fresh launch', s => s.position !== start.position);
    await key('keyUp', 'w', 'KeyW', 87);
    console.log('Fresh walk', start.position, '->', moved.position);
    await press('m', 'KeyM', 77);
    await wait('keyboard opens map', s => s.mode === 'map' && !s.lock);
    await press('Escape', 'Escape', 27);
    await wait('Escape returns to walk', s => s.mode === 'walk');
    await click(480, 298);
    await wait('world click captures', s => s.lock);

    const moves = [];
    for (const dpr of [1, 2]) {
        await metrics(dpr);
        await wait('canvas updated', s => s.backing === 960 * dpr);
        await mouse('mouseMoved', 480, 298);
        await sleep(450);
        const before = (await read()).yaw;
        await mouse('mouseMoved', 500, 298);
        const after = await wait('camera turned', s => s.yaw !== before);
        const change = Math.atan2(Math.sin(after.yaw - before), Math.cos(after.yaw - before));
        moves.push(Math.abs(change));
    }
    const ratio = moves[1] / moves[0];
    console.log('20 CSS px, DPR 1 and 2', moves, 'ratio', ratio);
    assert(Math.abs(ratio - (expectation === 'baseline' ? 2 : 1)) < .02);
    const zoom = (await read()).zoom;
    await js("arenaQA('pan', 0, -1)");
    await sleep(600);
    const panned = (await read()).zoom;
    console.log('Synthetic vertical pan', zoom, '->', panned);
    if (expectation === 'baseline') {
        assert.equal(panned, zoom);
    } else {
        assert(panned < zoom);
        await js("arenaQA('pan', 4, .1)");
        await sleep(500);
        assert.equal((await read()).zoom, panned);
        await js('document.querySelector("canvas").dispatchEvent(new WheelEvent("wheel", {deltaY:100,cancelable:true}))');
        await wait('wheel still zooms', s => s.zoom > panned);
        await press('m', 'KeyM', 77);
        await wait('map releases pointer lock', s => s.mode === 'map' && !s.lock);
        await press('Escape', 'Escape', 27);
        await wait('return waits for a new world click', s => s.mode === 'walk' && !s.lock);
        await click(480, 298);
        await wait('world click restores capture', s => s.lock);
        await js("arenaQA('hunt')");
        await wait('hunt keeps capture', s => s.mode === 'hunt' && s.lock);
        await mouse('mousePressed', 480, 298, { button: 'right', buttons: 2, clickCount: 1 });
        await wait('secondary raises guard', s => s.guard && s.fighter === 'guard');
        await key('rawKeyDown', 'Alt', 'AltLeft', 18, 1);
        await wait('Option releases capture', s => !s.lock);
        await mouse('mouseReleased', 480, 298, { button: 'right', buttons: 0, clickCount: 1, modifiers: 1 });
        await key('keyUp', 'Alt', 'AltLeft', 18);
        await click(480, 298);
        await wait('recapture without cut or guard', s => s.lock && !s.guard && s.fighter === 'ready');
        await press('k', 'KeyK', 75);
        await wait('K starts heavy attack', s => s.fighter === 'swing');
        await js('document.exitPointerLock()');
        await wait('browser release', s => !s.lock);
        await press('Escape', 'Escape', 27);
        await wait('Escape opens hunting pause', s => s.mode === 'hunt_pause' && !s.lock);
    }
    const screenshot = await call('Page.captureScreenshot', { format: 'png' });
    await writeFile(capture, Buffer.from(screenshot.data, 'base64'));
    assert.deepEqual(errors, []);
    console.log('PASS', expectation);
} finally {
    ws.close();
}
