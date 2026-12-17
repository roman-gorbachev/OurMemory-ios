"""Compare compact UTF-8 response sizes on a deterministic synthetic dataset."""
import json


def size(value):
    return len(json.dumps(value, ensure_ascii=False, separators=(",", ":")).encode())


def records(prefix, count, payload):
    return {f"{prefix}{i}": {"id": str(i), **payload} for i in range(1, count + 1)}


def compare(label, old, new):
    print(f"{label} | {sum(map(size, old))} | {sum(map(size, new))}")


collections = [
    records("veteran", 100, {"name": "Тест", "baseInfo": "Биография " * 40}),
    records("b", 50, {"latitude": 53.9, "longitude": 27.5}),
    records("t", 10, {"title": "Маршрут", "stops": [{"burialId": "b1", "text": "Описание"}]}),
]
submissions = records("", 100, {"text": "Тестовое обращение", "status": "pending"})
aliases = {f"legacy{i}": str(i) for i in range(100)}
compare("Три публичных счётчика", collections, [dict.fromkeys(items, True) for items in collections])
compare("Одна заявка без фото и имени ветерана", [submissions], [submissions["1"]])
compare("Один алиас", [aliases], [aliases["legacy1"]])
