#!/usr/bin/env python3
"""A forward proxy that counts what a toolchain downloads: proxy.py PORT COUNTFILE. It only listens on this machine.
COUNTFILE holds "bytes_down host" lines and a "total N" line, rewritten every second."""
import collections, select, socket, sys, threading, time

down = collections.Counter()
lock = threading.Lock()

def pump(client, server, host):
    socks = [client, server]
    while True:
        ready, _, _ = select.select(socks, [], [], 600)
        if not ready:
            return
        for s in ready:
            data = s.recv(262144)
            if not data:
                return
            (server if s is client else client).sendall(data)
            if s is server:
                with lock:
                    down[host] += len(data)

def serve(client):
    server = None
    try:
        head = b""
        while b"\r\n\r\n" not in head:
            more = client.recv(65536)
            if not more:
                return
            head += more
        first, _, rest = head.partition(b"\r\n")
        method, target, version = first.decode().split(" ", 2)
        if method == "CONNECT":
            host, _, port = target.rpartition(":")
            server = socket.create_connection((host.strip("[]"), int(port)), timeout=60)
            client.sendall(b"HTTP/1.1 200 Connection established\r\n\r\n")
            extra = head.partition(b"\r\n\r\n")[2]
            if extra:
                server.sendall(extra)
        else:
            url = target.split("://", 1)[1]
            hostport, _, path = url.partition("/")
            host, _, port = hostport.partition(":")
            server = socket.create_connection((host, int(port or 80)), timeout=60)
            server.sendall(f"{method} /{path} {version}\r\n".encode() + rest)
        server.settimeout(None)
        pump(client, server, host)
    except (OSError, ValueError):
        pass
    finally:
        client.close()
        if server:
            server.close()

def write(path):
    while True:
        time.sleep(1)
        with lock:
            lines = [f"{n} {h}" for h, n in down.most_common()] + [f"total {sum(down.values())}"]
        with open(path, "w") as f:
            f.write("\n".join(lines) + "\n")

if __name__ == "__main__":
    listener = socket.create_server(("127.0.0.1", int(sys.argv[1])), backlog=256)
    threading.Thread(target=write, args=(sys.argv[2],), daemon=True).start()
    while True:
        conn, _ = listener.accept()
        threading.Thread(target=serve, args=(conn,), daemon=True).start()
