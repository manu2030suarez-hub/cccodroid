#!/usr/bin/env node
// Private Codespaces reverse proxy for the original CCCodroid gateway.
// Codespaces authenticates the forwarded port. This proxy rewrites the
// public forwarded Host/Origin to the loopback origin expected by the gateway.
import http from "node:http";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const LISTEN_HOST = process.env.CCAPP_WEB_HOST || "0.0.0.0";
const LISTEN_PORT = Number(process.env.CCAPP_WEB_PORT || 8080);
const UPSTREAM_HOST = "127.0.0.1";
const UPSTREAM_PORT = Number(process.env.CCAPP_PORT || 8790);
const HOME = process.env.CCAPP_HOME || path.join(os.homedir(), ".cccodroid");
const TOKEN_FILE = process.env.CCAPP_TOKEN_FILE || path.join(HOME, ".gateway-token");

function readToken() {
  const token = fs.readFileSync(TOKEN_FILE, "utf8").trim();
  if (!/^[0-9a-f]{64}$/.test(token)) throw new Error("Gateway token is missing or invalid");
  return token;
}

const server = http.createServer((incoming, outgoing) => {
  let requestPath = incoming.url || "/";
  const cookie = String(incoming.headers.cookie || "");
  const hasSession = new RegExp("(^|;\\s*)cc_t_" + UPSTREAM_PORT + "=[0-9a-f]{64}(?=;|$)").test(cookie);
  // Exchange the private token for an HttpOnly cookie on the first page load.
  // The token is added only to the internal upstream request, never the browser URL.
  if (!hasSession && (requestPath === "/" || requestPath.startsWith("/?") || requestPath === "/index.html" || requestPath.startsWith("/index.html?"))) {
    const u = new URL(requestPath, "http://localhost");
    u.searchParams.set("t", readToken());
    requestPath = u.pathname + u.search;
  }

  const headers = { ...incoming.headers, host: `${UPSTREAM_HOST}:${UPSTREAM_PORT}` };
  if (headers.origin) headers.origin = `http://${UPSTREAM_HOST}:${UPSTREAM_PORT}`;
  if (headers.referer) headers.referer = `http://${UPSTREAM_HOST}:${UPSTREAM_PORT}/`;
  delete headers["x-forwarded-host"];
  delete headers["x-forwarded-proto"];

  const upstream = http.request({
    hostname: UPSTREAM_HOST,
    port: UPSTREAM_PORT,
    method: incoming.method,
    path: requestPath,
    headers,
  }, (response) => {
    outgoing.writeHead(response.statusCode || 502, response.headers);
    response.pipe(outgoing);
  });
  upstream.on("error", (error) => {
    if (!outgoing.headersSent) outgoing.writeHead(502, { "content-type": "text/plain; charset=utf-8" });
    outgoing.end("CCCodroid gateway is starting or unavailable: " + error.message);
  });
  incoming.on("aborted", () => upstream.destroy());
  outgoing.on("close", () => { if (!outgoing.writableEnded) upstream.destroy(); });
  incoming.pipe(upstream);
});

server.headersTimeout = 20000;
server.requestTimeout = 600000;
server.maxConnections = 256;
server.listen(LISTEN_PORT, LISTEN_HOST, () => {
  console.log(`CCCodroid private web proxy listening on ${LISTEN_HOST}:${LISTEN_PORT}; gateway 127.0.0.1:${UPSTREAM_PORT}`);
});
