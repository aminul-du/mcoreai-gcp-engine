use axum::{
    extract::ws::{Message, WebSocket, WebSocketUpgrade},
    http::{header, HeaderMap, StatusCode},
    response::{IntoResponse, Response},
    routing::get,
    Router,
};

async fn handle_ws(mut socket: WebSocket) {
    if socket
        .send(Message::Text("MCore local WebCLI demo ready\r\n".into()))
        .await
        .is_err()
    {
        return;
    }

    while let Some(Ok(message)) = socket.recv().await {
        match message {
            Message::Text(_) => {
                if socket
                    .send(Message::Text("[demo] Input received\r\n".into()))
                    .await
                    .is_err()
                {
                    break;
                }
            }
            Message::Close(_) => break,
            _ => {}
        }
    }
}

async fn ws_upgrade(headers: HeaderMap, ws: WebSocketUpgrade) -> Response {
    let origin = headers.get(header::ORIGIN).and_then(|value| value.to_str().ok());
    if !matches!(origin, Some("http://127.0.0.1:3000" | "http://localhost:3000")) {
        return StatusCode::FORBIDDEN.into_response();
    }

    ws.max_message_size(4096)
        .max_frame_size(4096)
        .on_upgrade(handle_ws)
}

async fn health() -> &'static str {
    "ok"
}

#[tokio::main]
async fn main() -> std::io::Result<()> {
    let app = Router::new()
        .route("/health", get(health))
        .route("/ws", get(ws_upgrade));
    let listener = tokio::net::TcpListener::bind("127.0.0.1:8080").await?;
    axum::serve(listener, app).await
}
