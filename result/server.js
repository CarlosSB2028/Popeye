// Result service: reads the vote counts from PostgreSQL and serves them.
// Stand-in written for this portfolio copy (the school-provided application
// code is not published). The page refreshes itself every 2 seconds.
const http = require("http");
const { Pool } = require("pg");

const OPTIONS = { a: "Tabs", b: "Spaces" };
const PORT = Number(process.env.PORT || 80);

const pool = new Pool({
  host: process.env.POSTGRES_HOST || "localhost",
  port: Number(process.env.POSTGRES_PORT || 5432),
  database: process.env.POSTGRES_DB || "votes",
  user: process.env.POSTGRES_USER || "postgres",
  password: process.env.POSTGRES_PASSWORD || "",
});

async function counts() {
  const { rows } = await pool.query("SELECT vote, COUNT(*)::int AS n FROM votes GROUP BY vote");
  const result = { a: 0, b: 0 };
  for (const row of rows) if (row.vote in result) result[row.vote] = row.n;
  return result;
}

function page(c) {
  const total = c.a + c.b;
  const pct = (n) => (total ? Math.round((100 * n) / total) : 0);
  const row = (k) =>
    `<div class="row"><span>${OPTIONS[k]}</span><div class="bar"><i style="width:${pct(c[k])}%"></i></div>` +
    `<b>${c[k]} (${pct(c[k])} %)</b></div>`;
  return `<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta http-equiv="refresh" content="2"><title>Results</title>
<style>body{font-family:system-ui,sans-serif;max-width:32rem;margin:4rem auto}
.row{display:flex;align-items:center;gap:1rem;margin:1rem 0}.row span{width:5rem}
.bar{flex:1;height:1.4rem;background:#eee;border-radius:.4rem;overflow:hidden}
.bar i{display:block;height:100%;background:#3b82f6}</style></head><body>
<h1>Results</h1>${row("a")}${row("b")}<p>${total} vote${total === 1 ? "" : "s"}</p></body></html>`;
}

http
  .createServer(async (req, res) => {
    try {
      const c = await counts();
      if (req.url === "/api/results") {
        res.writeHead(200, { "Content-Type": "application/json" });
        res.end(JSON.stringify(c));
      } else {
        res.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
        res.end(page(c));
      }
    } catch (err) {
      res.writeHead(503, { "Content-Type": "text/plain" });
      res.end("database not ready: " + err.message);
    }
  })
  .listen(PORT, () => console.log(`Result page on port ${PORT}`));
