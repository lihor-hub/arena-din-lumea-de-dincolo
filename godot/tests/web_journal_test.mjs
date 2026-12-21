// Runs the real durable.gd inside Chrome, in a tiny project, against a working, a full and a blocked localStorage.
// The native test cannot reach JavaScriptBridge. Engine output is read from Chrome's log, so silent failures count.
// Usage: GODOT=/path/godot CHROME_BIN=/path/chrome node godot/tests/web_journal_test.mjs [release|debug] [durable.gd]
// Needs the 4.5.1 web_nothreads_<mode>.zip export template. Uses only temporary files and a temporary profile.
import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import { copyFileSync, createReadStream, existsSync, mkdirSync, mkdtempSync, openSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { setTimeout as sleep } from 'node:timers/promises';

const [mode = 'release', durable = path.join(import.meta.dirname, '../durable.gd')] = process.argv.slice(2);
const work = mkdtempSync(path.join(tmpdir(), 'web-journal-'));
const project = path.join(work, 'project'), web = path.join(work, 'web');
mkdirSync(project); mkdirSync(web);
copyFileSync(durable, path.join(project, 'durable.gd'));
writeFileSync(path.join(project, 'project.godot'), 'config_version=5\n[application]\nconfig/name="JournalProbe"\nrun/main_scene="res://probe.tscn"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n');
writeFileSync(path.join(project, 'probe.tscn'), '[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://probe.gd" id="1"]\n[node name="Probe" type="Node"]\nscript = ExtResource("1")\n');
writeFileSync(path.join(project, 'export_presets.cfg'), '[preset.0]\nname="Web"\nplatform="Web"\nrunnable=true\nexport_filter="all_resources"\nexport_path=""\n[preset.0.options]\nvariant/extensions_support=false\nvariant/thread_support=false\n');
writeFileSync(path.join(project, 'probe.gd'), `extends Node
const Durable = preload('res://durable.gd')
func report(label: String, text: String) -> void:
	var path := 'user://probe.json'
	var ok: Variant = Durable.write(path,text)
	print('JOURNAL ',JSON.stringify({'case':label,'returned':ok,'flag':Durable.last_write_ok,'stored':Durable.read(path)==text,'risk':Durable.risk()}))
func _ready() -> void:
	report('first','{"rev":1}')
	JavaScriptBridge.eval('(function(){try{for(var n=1<<20,i=0;n>=1;){try{localStorage.setItem("fill"+i,"x".repeat(n));i++}catch(e){n=n>>1}}}catch(e){}})()',true)
	report('full','{"rev":2,"longer":"text"}')
	JavaScriptBridge.eval('try{localStorage.clear()}catch(e){}',true)
	report('recovered','{"rev":3}')
	print('JOURNAL end')
`);
for (const args of [['--import'], ['--export-' + mode, 'Web', path.join(web, 'index.html')]]) {
    const run = spawnSync(process.env.GODOT ?? 'godot', ['--headless', '--path', project, ...args], { encoding: 'utf8', timeout: 90000 });
    assert.equal(run.status, 0, run.stdout + run.stderr);
}
const types = { '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm' };
const server = createServer((request, response) => {
    const file = path.join(web, path.basename(request.url));
    if (!existsSync(file) || request.url === '/') return response.writeHead(404).end();
    response.setHeader('content-type', types[path.extname(file)] ?? 'application/octet-stream');
    createReadStream(file).pipe(response);
});
await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));

async function browse(name, preferences) {
    const profile = path.join(work, name), log = path.join(work, name + '.log');
    mkdirSync(path.join(profile, 'Default'), { recursive: true });
    writeFileSync(path.join(profile, 'Default/Preferences'), JSON.stringify(preferences));
    const out = openSync(log, 'w');
    const chrome = spawn(process.env.CHROME_BIN ?? 'google-chrome', ['--headless=new', '--user-data-dir=' + profile, '--enable-logging=stderr', '--password-store=basic', '--no-first-run',
        '--enable-unsafe-swiftshader', '--use-angle=swiftshader', `http://127.0.0.1:${server.address().port}/index.html`], { stdio: ['ignore', out, out] });
    const gone = new Promise(resolve => chrome.on('exit', resolve));
    let text = '';
    for (let i = 0; i < 300 && !text.includes('JOURNAL end'); i++) { await sleep(100); text = readFileSync(log, 'utf8'); }
    chrome.kill(); await gone;
    assert(text.includes('JOURNAL end'), text);
    const lines = text.split('\n').filter(line => line.includes(':CONSOLE:')).map(line => line.replace(/^.*?CONSOLE:\d+\] "/, '').replace(/", source: .*/, ''));
    return {
        rows: Object.fromEntries(lines.filter(line => line.startsWith('JOURNAL {')).map(line => { const { case: key, ...row } = JSON.parse(line.slice(8)); return [key, row]; })),
        warnings: lines.filter(line => line.includes('Jurnalul salvării nu a putut fi scris')).length,
        errors: lines.filter(line => line.includes('ERROR')),
    };
}
// A full journal still has IndexedDB behind it; blocked site data has nothing.
const good = { returned: true, flag: true, stored: true, risk: 0 }, bad = { returned: false, flag: false, stored: false, risk: 1 };
let failures = 0;
try {
    const [open, blocked] = await Promise.all([browse('open', {}), browse('blocked', { profile: { default_content_setting_values: { cookies: 2 } } })]);
    for (const [label, seen, wanted] of [
        ['working storage', open.rows.first, good], ['full storage', open.rows.full, bad], ['storage freed again', open.rows.recovered, good],
        ['one warning for the full write', open.warnings, 1], ['no engine errors', open.errors, []],
        ['blocked storage', blocked.rows.first, { ...bad, risk: 2 }], ['a warning per blocked write', blocked.warnings, 3], ['no engine errors when blocked', blocked.errors, []],
    ]) {
        let ok = true;
        try { assert.deepEqual(seen, wanted); } catch { ok = false; failures++; }
        console.log(ok ? 'PASS' : 'FAIL', mode, label, ok ? '' : JSON.stringify(seen));
    }
} finally {
    server.close();
    rmSync(work, { recursive: true, force: true, maxRetries: 5 });
}
console.log('Web journal failures: ' + failures);
process.exitCode = failures ? 1 : 0;
