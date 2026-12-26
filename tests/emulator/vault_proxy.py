"""Relay the one test vault's HTTPS connection to the loopback emulator."""

import argparse
import select
import socket
import socketserver
from pathlib import Path


class Handler(socketserver.StreamRequestHandler):
    def handle(self):
        request = self.rfile.readline(4096).decode("ascii", errors="replace").strip()
        allowed = f"CONNECT {self.server.vault_host}:443 HTTP/1.1"
        alternate = f"CONNECT {self.server.vault_host}:443 HTTP/1.0"
        for _ in range(50):
            header = self.rfile.readline(8192)
            if header in (b"\r\n", b"\n", b""):
                break
        if request not in (allowed, alternate):
            self.wfile.write(b"HTTP/1.1 403 Forbidden\r\nConnection: close\r\n\r\n")
            return
        with socket.create_connection(("127.0.0.1", self.server.emulator_port), timeout=10) as upstream:
            self.wfile.write(b"HTTP/1.1 200 Connection Established\r\n\r\n")
            self.wfile.flush()
            connections = (self.connection, upstream)
            while True:
                ready, _, _ = select.select(connections, [], [], 30)
                if not ready:
                    return
                for source in ready:
                    data = source.recv(65536)
                    if not data:
                        return
                    destination = upstream if source is self.connection else self.connection
                    destination.sendall(data)


class Proxy(socketserver.ThreadingTCPServer):
    daemon_threads = True


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("emulator_port", type=int)
    parser.add_argument("vault_host")
    parser.add_argument("port_file", type=Path)
    arguments = parser.parse_args()
    with Proxy(("127.0.0.1", 0), Handler) as server:
        server.emulator_port = arguments.emulator_port
        server.vault_host = arguments.vault_host
        arguments.port_file.write_text(str(server.server_address[1]))
        server.serve_forever()


if __name__ == "__main__":
    main()
