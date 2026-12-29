export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (url.pathname === "/icon.png") {
      const icon = await env.APK_STORE.get("icon_png", "arrayBuffer");
      if (!icon) return new Response("Not found", { status: 404 });
      return new Response(icon, {
        headers: {
          "Content-Type": "image/png",
          "Cache-Control": "public, max-age=86400",
        },
      });
    }

    if (url.pathname === "/BluppiesHapdorp.apk") {
      const metaRaw = await env.APK_STORE.get("meta");
      if (!metaRaw) return new Response("APK nog niet geupload", { status: 404 });
      const meta = JSON.parse(metaRaw);
      const totalParts = meta.parts;
      const totalSize = meta.size;

      const stream = new ReadableStream({
        async start(controller) {
          try {
            for (let i = 0; i < totalParts; i++) {
              const key = "part_" + String(i).padStart(2, "0");
              const buf = await env.APK_STORE.get(key, "arrayBuffer");
              if (!buf) {
                controller.error(new Error("Missing chunk " + key));
                return;
              }
              controller.enqueue(new Uint8Array(buf));
            }
            controller.close();
          } catch (err) {
            controller.error(err);
          }
        },
      });

      return new Response(stream, {
        headers: {
          "Content-Type": "application/vnd.android.package-archive",
          "Content-Disposition": 'attachment; filename="BluppiesHapdorp.apk"',
          "Content-Length": String(totalSize),
          "Cache-Control": "no-cache",
        },
      });
    }

    const html = `<!doctype html>
<html lang="nl">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Bluppie's Hapdorp — Android Download</title>
  <style>
    * { box-sizing: border-box; }
    body {
      margin: 0;
      min-height: 100vh;
      display: grid;
      place-items: center;
      padding: 24px;
      font-family: system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
      background: radial-gradient(circle at top, #fff6c2 0%, #7ad3ff 45%, #2ba8ff 100%);
      color: #1b345c;
    }
    .card {
      width: 100%;
      max-width: 440px;
      background: #fffcf4;
      border: 5px solid #ffb829;
      border-radius: 32px;
      padding: 28px 24px;
      text-align: center;
      box-shadow: 0 16px 40px rgba(15, 55, 115, 0.24);
    }
    .icon {
      width: 132px;
      height: 132px;
      border-radius: 30px;
      border: 4px solid #ffffff;
      box-shadow: 0 8px 20px rgba(20, 80, 160, 0.22);
      margin-bottom: 14px;
    }
    h1 {
      margin: 0 0 6px;
      font-size: 28px;
      color: #1698f5;
    }
    .sub {
      margin: 0 0 22px;
      font-size: 15px;
      color: #4a6285;
    }
    .btn {
      display: inline-block;
      width: 100%;
      padding: 18px 22px;
      border-radius: 999px;
      background: linear-gradient(180deg, #32c5ff 0%, #1692f5 100%);
      color: #ffffff;
      font-size: 20px;
      font-weight: 800;
      text-decoration: none;
      border: 4px solid #ffffff;
      box-shadow: 0 8px 0 #0c65b8, 0 14px 24px rgba(12, 101, 184, 0.30);
    }
    .btn:active {
      transform: translateY(3px);
      box-shadow: 0 4px 0 #0c65b8;
    }
    .steps {
      margin: 22px 0 0;
      padding: 14px 16px 14px 32px;
      background: #f0f9ff;
      border-radius: 18px;
      text-align: left;
      font-size: 14px;
      line-height: 1.55;
      color: #29456e;
    }
  </style>
</head>
<body>
  <main class="card">
    <img class="icon" src="/icon.png" alt="Bluppie" />
    <h1>Bluppie's Hapdorp</h1>
    <p class="sub">Android Release-versie voor Samsung Galaxy Tab A9+ (33 MB — v3 Turbo 60 FPS)</p>
    <a class="btn" href="/BluppiesHapdorp.apk?v=3">Download APK</a>
    <ol class="steps">
      <li>Tik op <strong>Download APK</strong>.</li>
      <li>Open het bestand zodra het klaar is.</li>
      <li>Tik op <strong>Installeren</strong> (sta eenmalig <em>Onbekende apps</em> toe).</li>
    </ol>
  </main>
</body>
</html>`;

    return new Response(html, {
      headers: {
        "Content-Type": "text/html; charset=utf-8",
        "Cache-Control": "no-cache",
      },
    });
  },
};
