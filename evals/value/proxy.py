"""CONNECT proxy that lets the agent's container reach the Claude API and nothing else."""
import select
import socket
import socketserver

ALLOW = {"api.anthropic.com:443"}


class Handler(socketserver.BaseRequestHandler):
    def handle(self):
        head = self.request.recv(65536).split(b"\r\n")[0].decode("latin-1").split()
        if len(head) < 2 or head[0] != "CONNECT" or head[1] not in ALLOW:
            print("refused", " ".join(head[:2]), flush=True)
            self.request.sendall(b"HTTP/1.1 403 Forbidden\r\n\r\n")
            return
        host, port = head[1].rsplit(":", 1)
        with socket.create_connection((host, int(port))) as up:
            self.request.sendall(b"HTTP/1.1 200 Connection established\r\n\r\n")
            pair = {self.request: up, up: self.request}
            while True:
                for src in select.select(list(pair), [], [])[0]:
                    data = src.recv(65536)
                    if not data:
                        return
                    pair[src].sendall(data)


if __name__ == "__main__":
    socketserver.ThreadingTCPServer.daemon_threads = True
    socketserver.ThreadingTCPServer(("0.0.0.0", 3128), Handler).serve_forever()
