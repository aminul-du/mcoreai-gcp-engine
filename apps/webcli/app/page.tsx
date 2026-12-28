"use client";
import { useEffect, useRef, useState } from "react";


export default function WebCLIPage() {
  const ref = useRef<HTMLDivElement>(null);
  const wsRef = useRef<WebSocket | null>(null);
  const [lang, setLang] = useState<"en" | "bn">("en");
  const [status, setStatus] = useState<"connecting" | "open" | "closed">("connecting");

  useEffect(() => {
    if (!ref.current) return;
    let cancelled = false;
    let dispose = () => {};
    const node = ref.current;
    void import("@xterm/xterm").then(({ Terminal }) => {
    if (cancelled) return;
    const term = new Terminal({
      theme: { background: "#0A1D3B", foreground: "#FFFFFF", cursor: "#D4AF37" },
      fontSize: 14,
      cursorBlink: true,
    });
    term.open(node);
    const endpoint = `wss://${window.location.host}/ws`;
    term.writeln("ShorbornoAI • MCore");
    term.writeln(
      lang === "bn"
        ? "বাংলা ওয়েব টার্মিনাল সংযুক্ত হচ্ছে..."
        : "Connecting to secure gateway…"
    );

    const ws = new WebSocket(endpoint);
    wsRef.current = ws;

    ws.onopen = () => {
      setStatus("open");
      term.writeln("\r\n[CONNECTED] Live WebSocket active.\r\n");
    };
    ws.onmessage = (ev) => term.write(String(ev.data));
    ws.onclose = () => {
      setStatus("closed");
      term.writeln("\r\n[DISCONNECTED] Gateway closed.");
    };
    ws.onerror = () => setStatus("closed");

    term.onData((data) => {
      if (ws.readyState === WebSocket.OPEN) ws.send(data);
    });

    dispose = () => {
      ws.onclose = ws.onmessage = ws.onopen = ws.onerror = null;
      ws.close();
      term.dispose();
    };
    }).catch(() => { if (!cancelled) setStatus("closed"); });
    return () => { cancelled = true; dispose(); };
  }, [lang]);

  return (
    <main style={{ padding: 24, background: "#0A1D3B", color: "#FFF", minHeight: "100vh" }}>
      <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
        <h1 style={{ color: "#D4AF37", margin: 0 }}>ShorbornoAI • MCore WebCLI</h1>
        <div style={{ display: "flex", gap: 12, alignItems: "center" }}>
          <span style={{ fontSize: 12, color: status === "open" ? "#10B981" : "#F59E0B" }}>
            WS: {status.toUpperCase()}
          </span>
          <button
            onClick={() => setLang(lang === "en" ? "bn" : "en")}
            style={{ padding: "6px 12px", background: "#D4AF37", color: "#0A1D3B", border: 0, cursor: "pointer" }}
          >
            {lang === "en" ? "বাংলা" : "English"}
          </button>
        </div>
      </div>
      <div ref={ref} style={{ marginTop: 16, height: 460 }} />
    </main>
  );
}
