// 同道共战 and 门派争锋 rooms. A room is named "<game>-<code>", e.g. "3d-QK7M"; the
// names of 门派争锋 rooms start "2v-" or "3v-" and hold up to six. The first player
// in is the host: their game runs the enemies and the others follow it. The room
// only passes messages on; it does not know the game's rules.
//
// From the room:  {t:"hello", id, host, peers:[{id,name}]}   to the one who joined
//                 {t:"join", id, name} / {t:"leave", id, host} to everyone else
//                 {t:"full"} / {t:"started"} then close        when it cannot take them
//                 {t:"pong", c}                              answer to {t:"ping", c}
// Anything else a player sends goes to the others (or only to "to") with "from" added.
// {t:"start"} from the host closes the room to new players.

const MAX = 4;
const MAX_VS = 6;
const NAME = /^(2d|3d|2v|3v)-[A-Z0-9]{4}$/;

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    const m = url.pathname.match(/^\/room\/([^/]+)$/);
    if (!m) return new Response("qingchuan coop ok", { headers: { "content-type": "text/plain" } });
    const room = decodeURIComponent(m[1]).toUpperCase().replace(/^(2D|3D|2V|3V)-/, (s) => s.toLowerCase());
    if (!NAME.test(room)) return new Response("bad room", { status: 400 });
    if (req.headers.get("Upgrade") !== "websocket") return new Response("websocket only", { status: 426 });
    const fwd = new Request(req, { headers: new Headers(req.headers) });
    fwd.headers.set("x-room-max", String(/^.v-/.test(room) ? MAX_VS : MAX));
    return env.ROOMS.get(env.ROOMS.idFromName(room)).fetch(fwd);
  },
};

export class Room {
  constructor(state) {
    this.state = state;
  }

  peers() {
    return this.state.getWebSockets().map((w) => ({ w, a: w.deserializeAttachment() })).filter((p) => p.a);
  }

  async fetch(req) {
    const url = new URL(req.url);
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    const peers = this.peers();
    this.state.acceptWebSocket(server);
    if (peers.length === 0) await this.state.storage.deleteAll();
    const started = peers.length > 0 && (await this.state.storage.get("started"));
    const max = Math.min(MAX_VS, parseInt(req.headers.get("x-room-max") || "", 10) || MAX);
    if (peers.length >= max || started) {
      server.send(JSON.stringify({ t: peers.length >= max ? "full" : "started" }));
      server.close(4000, "closed");
      return new Response(null, { status: 101, webSocket: client });
    }
    const used = peers.map((p) => p.a.id);
    let id = 0;
    while (used.includes(id)) id++;
    const name = (url.searchParams.get("name") || "").trim().slice(0, 12) || `侠客${id + 1}`;
    server.serializeAttachment({ id, name });
    let host = await this.state.storage.get("host");
    if (peers.length === 0 || !used.includes(host)) {
      host = id;
      await this.state.storage.put("host", host);
    }
    server.send(JSON.stringify({ t: "hello", id, host, peers: peers.map((p) => p.a) }));
    const msg = JSON.stringify({ t: "join", id, name });
    for (const p of peers) this.send(p.w, msg);
    return new Response(null, { status: 101, webSocket: client });
  }

  send(w, s) {
    try {
      w.send(s);
    } catch (e) {}
  }

  async webSocketMessage(ws, data) {
    const me = ws.deserializeAttachment();
    if (!me || typeof data !== "string" || data.length > 65536) return;
    let o;
    try {
      o = JSON.parse(data);
    } catch (e) {
      return;
    }
    if (o.t === "ping") return this.send(ws, JSON.stringify({ t: "pong", c: o.c }));
    if (o.t === "start" && me.id === (await this.state.storage.get("host"))) await this.state.storage.put("started", true);
    o.from = me.id;
    const s = JSON.stringify(o);
    for (const p of this.peers()) {
      if (p.w === ws) continue;
      if (o.to !== undefined && p.a.id !== o.to) continue;
      this.send(p.w, s);
    }
  }

  async gone(ws) {
    const me = ws.deserializeAttachment();
    ws.serializeAttachment(null);
    if (!me) return;
    const rest = this.peers().filter((p) => p.w !== ws);
    if (rest.length === 0) {
      await this.state.storage.deleteAll();
      return;
    }
    let host = await this.state.storage.get("host");
    if (host === me.id) {
      host = Math.min(...rest.map((p) => p.a.id));
      await this.state.storage.put("host", host);
    }
    const msg = JSON.stringify({ t: "leave", id: me.id, host });
    for (const p of rest) this.send(p.w, msg);
  }

  async webSocketClose(ws, code) {
    await this.gone(ws);
    try {
      ws.close(code === 1005 ? 1000 : code, "bye");
    } catch (e) {}
  }

  async webSocketError(ws) {
    await this.gone(ws);
  }
}
