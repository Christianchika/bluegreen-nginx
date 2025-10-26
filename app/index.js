const express = require('express');
const app = express();
const port = process.env.PORT || 3000;
const pool = process.env.APP_POOL || 'blue';
const release = process.env.RELEASE_ID || 'dev-release';


let chaos = { mode: null, active: false };
let ongoingTimeout = null;


app.get('/version', (req, res) => {
if (chaos.active && chaos.mode === 'timeout') {
// simulate hang - do not respond
return; // timeout on read
}
if (chaos.active && chaos.mode === 'error') {
res.status(500).set({
'Content-Type': 'application/json',
'X-App-Pool': pool,
'X-Release-Id': release
}).send({ ok: false, pool, release, chaos: true });
return;
}


res.set({
'Content-Type': 'application/json',
'X-App-Pool': pool,
'X-Release-Id': release
}).send({ ok: true, pool, release });
});


app.post('/chaos/start', (req, res) => {
// ?mode=error or ?mode=timeout
const mode = (req.query.mode || 'timeout').toLowerCase();
chaos.mode = mode;
chaos.active = true;
// If timeout, block for a long time — but we won't actually block here; instead /version checks chaos.active
res.set({ 'X-App-Pool': pool, 'X-Release-Id': release }).send({ started: true, mode });
});


app.post('/chaos/stop', (req, res) => {
chaos.active = false;
chaos.mode = null;
res.set({ 'X-App-Pool': pool, 'X-Release-Id': release }).send({ stopped: true });
});


app.get('/healthz', (req, res) => {
// don't mark container down — rely on /version behavior for failure simulation
res.set({ 'X-App-Pool': pool, 'X-Release-Id': release }).status(200).send('OK');
});


app.listen(port, () => {
console.log(`App (${pool}) listening on ${port} - release ${release}`);
});
