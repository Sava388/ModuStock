#!/usr/bin/env python3
"""Тестовый сервер ModuStock для разработки приложения.

Только стандартная библиотека. Данные демонстрационные и хранятся в памяти.
Формат ответов совпадает с тем, что читает приложение (docs/API_CONTRACT.md).
Это не настоящий сервер ячеек: измерения генерируются случайно.

Запуск:
    MODUSTOCK_API_KEY=ваш_ключ python tools/test_server.py --port 8000

Ключ API берётся только из переменной окружения и в коде не хранится.
Без переменной сервер не запускается.
"""
import argparse
import json
import os
import random
import sys
import threading
import time
import uuid
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse, parse_qs

ROLES = {"employee", "purchaser", "admin"}
LOCK = threading.Lock()

# Демонстрационные ячейки. Значения выдуманы для проверки интерфейса.
CELLS = {
    "demo-1": {"id": "demo-1", "name": "Демо: винты", "material": "Сталь",
               "unit": "шт", "min_stock": 20, "tare_g": 40.0,
               "unit_mass_g": 2.0, "weight_error_g": 0.5,
               "location": "Стеллаж А", "icon_key": "inventory"},
    "demo-2": {"id": "demo-2", "name": "Демо: шайбы", "material": "Сталь",
               "unit": "шт", "min_stock": 50, "tare_g": 35.0,
               "unit_mass_g": 0.8, "weight_error_g": 0.0,
               "location": "Стеллаж Б", "icon_key": "inventory"},
}
PARTS = {"demo-1": 60, "demo-2": 120}
MEASUREMENTS = {cid: [] for cid in CELLS}
EVENTS = []
ORDERS = {}


def now():
    return datetime.now(timezone.utc)


def iso(dt):
    return dt.isoformat().replace("+00:00", "Z")


def new_measurement(cid):
    cell = CELLS[cid]
    noise = random.gauss(0, max(cell["weight_error_g"], 0.05))
    weight = cell["tare_g"] + PARTS[cid] * cell["unit_mass_g"] + noise
    return {"cell_id": cid, "weight_g": round(max(weight, 0.0), 3),
            "timestamp": iso(now()), "stable": True}


def tick():
    while True:
        time.sleep(5)
        with LOCK:
            for cid in CELLS:
                MEASUREMENTS[cid].append(new_measurement(cid))
                del MEASUREMENTS[cid][:-500]


def add_event(cid, etype, delta, actor, comment=None, confirmation="not_applicable"):
    ev = {"id": str(uuid.uuid4()), "cell_id": cid, "type": etype,
          "timestamp": iso(now()), "delta": delta,
          "count_after": PARTS.get(cid, 0), "actor_role": actor,
          "comment": comment, "confirmation": confirmation}
    EVENTS.append(ev)
    return ev


def cell_view(cid):
    view = dict(CELLS[cid])
    ms = MEASUREMENTS[cid]
    view["latest_measurement"] = ms[-1] if ms else None
    return view


class Handler(BaseHTTPRequestHandler):
    server_version = "ModuStockTest/0.1"

    def log_message(self, fmt, *args):
        sys.stderr.write("%s %s\n" % (self.command, self.path.split("?")[0]))

    def _send(self, code, payload=None):
        body = b"" if payload is None else json.dumps(payload, ensure_ascii=False).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _auth(self):
        if self.headers.get("X-API-Key") != self.server.api_key:
            self._send(401, {"detail": "Неверный ключ API"})
            return False
        return True

    def _body(self):
        n = int(self.headers.get("Content-Length") or 0)
        if n <= 0:
            return {}
        try:
            data = json.loads(self.rfile.read(n).decode("utf-8"))
        except ValueError:
            return None
        return data if isinstance(data, dict) else None

    def _route(self, method):
        if not self._auth():
            return
        url = urlparse(self.path)
        parts = [p for p in url.path.split("/") if p]
        query = {k: v[0] for k, v in parse_qs(url.query).items()}
        body = self._body() if method in ("POST", "PATCH", "PUT") else {}
        if body is None:
            return self._send(400, {"detail": "Некорректный JSON"})
        if len(parts) < 2 or parts[:2] != ["api", "v1"]:
            return self._send(404, {"detail": "Не найдено"})
        parts = parts[2:]
        actor = body.get("actor_role") or query.get("actor_role")
        if method != "GET" and actor not in ROLES:
            return self._send(422, {"detail": "Укажите actor_role"})
        with LOCK:
            self._handle(method, parts, query, body, actor)

    def _handle(self, method, parts, query, body, actor):
        if parts == ["cells"]:
            if method == "GET":
                return self._send(200, [cell_view(c) for c in CELLS])
            if method == "POST":
                cid = "cell-" + uuid.uuid4().hex[:8]
                cell = {"id": cid, "name": body.get("name", ""),
                        "material": body.get("material", ""),
                        "unit": body.get("unit", "шт"),
                        "min_stock": int(body.get("min_stock", 0)),
                        "tare_g": float(body.get("tare_g", 0)),
                        "unit_mass_g": float(body.get("unit_mass_g", 1)),
                        "weight_error_g": float(body.get("weight_error_g", 0)),
                        "location": body.get("location", ""),
                        "icon_key": body.get("icon_key", "inventory")}
                CELLS[cid] = cell
                PARTS[cid] = 0
                MEASUREMENTS[cid] = []
                return self._send(201, cell)
        if parts == ["events"] and method == "GET":
            items = [e for e in EVENTS
                     if "cell_id" not in query or e["cell_id"] == query["cell_id"]]
            return self._send(200, items[-int(query.get("limit", 200)):])
        if parts == ["purchases"] and method == "GET":
            return self._send(200, list(ORDERS.values()))
        if len(parts) == 3 and parts[0] == "purchases" and parts[2] == "ordered" and method == "PUT":
            cid = parts[1]
            if cid not in CELLS:
                return self._send(404, {"detail": "Ячейка не найдена"})
            if body.get("ordered"):
                ORDERS[cid] = {"cell_id": cid, "ordered_at": iso(now()), "ordered_by": actor}
                return self._send(200, ORDERS[cid])
            ORDERS.pop(cid, None)
            return self._send(204)
        if len(parts) >= 2 and parts[0] == "cells":
            cid = parts[1]
            if cid not in CELLS:
                return self._send(404, {"detail": "Ячейка не найдена"})
            rest = parts[2:]
            if not rest:
                if method == "GET":
                    return self._send(200, cell_view(cid))
                if method == "PATCH":
                    for k in ("name", "material", "unit", "location", "icon_key"):
                        if k in body:
                            CELLS[cid][k] = body[k]
                    for k in ("min_stock",):
                        if k in body:
                            CELLS[cid][k] = int(body[k])
                    if "weight_error_g" in body:
                        CELLS[cid]["weight_error_g"] = float(body["weight_error_g"])
                    return self._send(200, CELLS[cid])
                if method == "DELETE":
                    for d in (CELLS, PARTS, MEASUREMENTS):
                        d.pop(cid, None)
                    return self._send(204)
            if rest == ["measurements"] and method == "GET":
                items = MEASUREMENTS[cid]
                since = query.get("since")
                if since:
                    items = [m for m in items if m["timestamp"] >= since.replace("+00:00", "Z")]
                return self._send(200, items[-int(query.get("limit", 200)):])
            if rest == ["manual-marks"] and method == "POST":
                delta = int(body.get("delta", 0))
                if delta == 0 or not str(body.get("comment", "")).strip():
                    return self._send(422, {"detail": "Нужны количество и комментарий"})
                return self._send(201, add_event(cid, "manual_mark", delta, actor,
                                                 body["comment"].strip(), "pending"))
            if rest == ["corrections"] and method == "POST":
                if not str(body.get("comment", "")).strip():
                    return self._send(422, {"detail": "Комментарий обязателен"})
                new = int(body.get("new_count", -1))
                if new < 0:
                    return self._send(422, {"detail": "Количество не может быть отрицательным"})
                delta = new - PARTS[cid]
                PARTS[cid] = new
                return self._send(201, add_event(cid, "admin_correction", delta, actor,
                                                 body["comment"].strip()))
            if rest == ["calibration"] and method == "POST":
                tare, mass = float(body.get("tare_g", -1)), float(body.get("unit_mass_g", 0))
                if tare < 0 or mass <= 0:
                    return self._send(422, {"detail": "Некорректная калибровка"})
                CELLS[cid]["tare_g"], CELLS[cid]["unit_mass_g"] = tare, mass
                add_event(cid, "calibration", 0, actor)
                return self._send(200, CELLS[cid])
        return self._send(404, {"detail": "Не найдено"})

    def do_GET(self): self._route("GET")
    def do_POST(self): self._route("POST")
    def do_PATCH(self): self._route("PATCH")
    def do_PUT(self): self._route("PUT")
    def do_DELETE(self): self._route("DELETE")


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--host", default="127.0.0.1")
    ap.add_argument("--port", type=int, default=8000)
    args = ap.parse_args()
    key = os.environ.get("MODUSTOCK_API_KEY", "")
    if not key:
        sys.exit("Задайте ключ в переменной окружения MODUSTOCK_API_KEY")
    for cid in CELLS:
        MEASUREMENTS[cid].append(new_measurement(cid))
    threading.Thread(target=tick, daemon=True).start()
    server = ThreadingHTTPServer((args.host, args.port), Handler)
    server.api_key = key
    print("Тестовый сервер: http://%s:%d (данные демонстрационные)" % (args.host, args.port))
    server.serve_forever()


if __name__ == "__main__":
    main()
