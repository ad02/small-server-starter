// A tiny shop page. It exists so there is something to watch, and to break on purpose.
const http = require("node:http");
const PORT = 8080, DRILL = process.env.DRILL === "1";
const LIMITS = [0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5];
const count = {}, buckets = LIMITS.map(() => 0);
let total = 0, seconds = 0, fault = "off", turn = 0;

const metrics = () => [
  "# HELP http_requests_total Requests answered, by status code.", "# TYPE http_requests_total counter",
  ...Object.entries(count).map(([code, n]) => `http_requests_total{code="${code}"} ${n}`),
  "# HELP http_request_duration_seconds Time to answer a request.", "# TYPE http_request_duration_seconds histogram",
  ...LIMITS.map((le, i) => `http_request_duration_seconds_bucket{le="${le}"} ${buckets[i]}`),
  `http_request_duration_seconds_bucket{le="+Inf"} ${total}`, `http_request_duration_seconds_sum ${seconds}`, `http_request_duration_seconds_count ${total}`, "",
].join("\n");

const server = http.createServer((req, res) => {
  const path = req.url.split("?")[0], say = (code, body, type = "text/plain; charset=utf-8") => { res.writeHead(code, { "content-type": type }); res.end(body); };
  if (path === "/healthz") return say(200, "ok");
  if (path === "/metrics") return say(200, metrics(), "text/plain; version=0.0.4");
  if (path.startsWith("/drill/")) { // only answers during a practice run
    if (!DRILL || req.method !== "POST") return say(404, "Not found");
    const want = path.slice(7); if (!["off", "errors", "slow"].includes(want)) return say(400, "Use off, errors or slow");
    fault = want; return say(200, `fault: ${fault}`);
  }
  const start = process.hrtime.bigint();
  res.on("finish", () => {
    const took = Number(process.hrtime.bigint() - start) / 1e9;
    total++; seconds += took; count[res.statusCode] = (count[res.statusCode] || 0) + 1; LIMITS.forEach((le, i) => took <= le && buckets[i]++);
  });
  if (path !== "/") return say(404, "Not found");
  const answer = () => (fault === "errors" && ++turn % 4 === 0 ? say(500, "Something went wrong") : say(200, "<!doctype html><html lang=en><title>Harbor &amp; Pine</title><h1>Harbor &amp; Pine</h1><p>The shop is open.</p></html>", "text/html; charset=utf-8"));
  fault === "slow" ? setTimeout(answer, 1800) : answer();
});
server.listen(PORT, () => console.log(`listening on ${PORT}`));
process.on("SIGTERM", () => server.close(() => process.exit(0)));
