// Turns alerts into plain sentences. Prints them, keeps the last 200, and passes them on if NOTIFY_URL is set.
const http = require("node:http");
const { NOTIFY_URL = "" } = process.env, kept = [], MAX = 1e6;

const sentence = (a) => (a.status === "resolved" ? `Fixed: ${a.annotations.summary}` : `${a.annotations.summary} ${a.annotations.action}`);

async function pass(text) {
  if (!NOTIFY_URL) return;
  try {
    const r = await fetch(NOTIFY_URL, { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ text }), signal: AbortSignal.timeout(8000) });
    if (!r.ok) console.error(`the chat service answered ${r.status}`);
  } catch (e) { console.error(`could not reach the chat service: ${e.message}`); }
}

http.createServer((req, res) => {
  if (req.method === "GET" && req.url === "/healthz") return res.end("ok");
  if (req.method === "GET" && req.url === "/messages") { res.setHeader("content-type", "application/json"); return res.end(JSON.stringify(kept)); }
  if (req.method !== "POST" || req.url !== "/alerts") { res.statusCode = 404; return res.end(); }
  let body = "";
  req.on("data", (c) => { body += c; if (body.length > MAX) req.destroy(); });
  req.on("end", async () => {
    let alerts; try { alerts = JSON.parse(body).alerts; if (!Array.isArray(alerts)) throw 0; } catch { res.statusCode = 400; return res.end("not an alert"); }
    for (const a of alerts) {
      const m = { at: new Date().toISOString(), name: a.labels.alertname, status: a.status, text: sentence(a) };
      kept.push(m); if (kept.length > 200) kept.shift(); console.log(`${m.at} ${m.text}`); await pass(m.text);
    }
    res.end("ok");
  });
}).listen(9000, () => console.log("ready for alerts"));
