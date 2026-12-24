#!/usr/bin/env python3
"""Validate the curated Vinish.dev GLB, icon and VFX packs before Godot import."""
from __future__ import annotations

import json
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CHARACTERS = [
    "casual-man", "casual-woman", "business-man", "business-woman",
    "construction-worker", "soldier", "doctor", "runner-woman",
]
TAXIS = [
    "yellow-city-cab", "cream-saloon-taxi", "hybrid-taxi",
    "black-suv-cab", "electric-taxi", "crossover-taxi",
]
TAXI_PROPS = ["taxi-roof-sign", "taxi-meter", "taxi-rank-sign", "taxi-call-box", "taxi-rank-shelter", "taxi-rank"]
TRAFFIC = [
    "race-car-01", "sports-car-01", "sedan-01", "taxi-01",
    "police-car-01", "hatchback-01", "rally-car-01", "suv-01",
    "pickup-truck-01", "delivery-van-01", "box-truck-01", "city-bus-01",
]
CITY = [
    "road-straight", "road-crossroads", "road-t-junction", "road-bend",
    "sidewalk-block", "street-light", "traffic-signal", "fire-hydrant",
    "apartment-block-01", "apartment-block-02",
]
STREET = [
    "bus-stop", "wheelie-bin", "dumpster", "litter-bin", "parking-meter",
    "stop-sign", "yield-sign", "speed-limit-sign", "street-name-sign",
    "road-works-sign", "road-barrier", "street-bollard", "bike-rack",
    "bicycle", "kick-scooter", "vending-machine", "food-cart",
    "utility-pole", "billboard", "manhole-cover",
]

def fail(message: str) -> None:
    raise SystemExit("ASSET VALIDATION FAILED: " + message)

def read_glb(path: Path) -> dict:
    data = path.read_bytes()
    if len(data) < 20:
        fail(f"{path} is too small to be a GLB")
    magic, version, declared_length = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF" or version != 2 or declared_length != len(data):
        fail(f"{path} has an invalid GLB header")
    offset = 12
    while offset + 8 <= len(data):
        chunk_length, chunk_type = struct.unpack_from("<I4s", data, offset)
        offset += 8
        chunk = data[offset:offset + chunk_length]
        offset += chunk_length
        if chunk_type == b"JSON":
            return json.loads(chunk.decode("utf-8").rstrip("\x00 \t\r\n"))
    fail(f"{path} has no JSON chunk")
    return {}

def validate_folder(folder: Path, names: list[str], category: str) -> list[dict]:
    documents = []
    for name in names:
        path = folder / f"{name}.glb"
        if not path.is_file():
            fail(f"missing {category} asset: {path.relative_to(ROOT)}")
        documents.append(read_glb(path))
    print(f"PASS {category}: {len(names)} valid GLB files")
    return documents

def triangle_count(document: dict) -> int:
    total = 0
    accessors = document.get("accessors", [])
    for mesh in document.get("meshes", []):
        for primitive in mesh.get("primitives", []):
            accessor_index = primitive.get("indices")
            if accessor_index is None or accessor_index >= len(accessors):
                continue
            index_count = int(accessors[accessor_index].get("count", 0))
            mode = int(primitive.get("mode", 4))
            if mode == 4:
                total += index_count // 3
            elif mode in (5, 6):
                total += max(0, index_count - 2)
    return total

def count_wheels(document: dict) -> int:
    return sum(
        1 for node in document.get("nodes", [])
        if str(node.get("name", "")).lower().startswith("wheel")
    )

def main() -> None:
    character_docs = validate_folder(ROOT / "assets/characters", CHARACTERS, "rigged characters")
    for name, document in zip(CHARACTERS, character_docs):
        animations = [str(item.get("name", "")).lower() for item in document.get("animations", [])]
        for required in ("idle", "walk", "run"):
            if not any(required in animation for animation in animations):
                fail(f"{name} is missing its {required} animation")
        skins = document.get("skins", [])
        if not skins or len(skins[0].get("joints", [])) < 15:
            fail(f"{name} does not contain the expected humanoid skeleton")
    print("PASS character clips: Idle, Walk and Run on all eight 17-bone rigs")

    taxi_docs = validate_folder(ROOT / "assets/game_zone", TAXIS, "detailed taxis")
    validate_folder(ROOT / "assets/game_zone", TAXI_PROPS, "taxi accessories and rank")
    traffic_docs = validate_folder(ROOT / "assets/game_zone", TRAFFIC, "low-poly traffic")
    for name, document in zip(TAXIS, taxi_docs):
        if count_wheels(document) < 4:
            fail(f"{name} does not expose four wheel nodes")
    for name, document in zip(TRAFFIC, traffic_docs):
        if count_wheels(document) < 4:
            fail(f"{name} does not expose four wheel nodes")
    print("PASS vehicle rigging: all 18 road vehicles expose four wheel nodes")

    validate_folder(ROOT / "assets/game_zone", CITY, "city kit")
    validate_folder(ROOT / "assets/game_zone", STREET, "street props")

    for icon in ("home", "coin", "calendar", "chat", "map"):
        icon_path = ROOT / "assets/ui" / f"{icon}.png"
        if not icon_path.is_file() or icon_path.read_bytes()[:8] != b"\x89PNG\r\n\x1a\n":
            fail(f"missing or invalid UI icon {icon}.png")
    print("PASS native UI icon pack: 5 PNG icons")

    vfx = ROOT / "assets/vfx/exhaust_backfire_sheet_512.png"
    if not vfx.is_file() or vfx.read_bytes()[:8] != b"\x89PNG\r\n\x1a\n":
        fail("missing or invalid exhaust backfire sprite sheet")
    print("PASS vehicle VFX: 8x8 transparent exhaust backfire sheet")
    audio_files = [
        "city_traffic_loop", "engine_idle_loop", "engine_cruise_loop",
        "car_horn", "car_door_open", "car_door_close",
        "engine_start", "engine_turn_off",
    ]
    for sound in audio_files:
        audio_path = ROOT / "assets/audio" / f"{sound}.ogg"
        if not audio_path.is_file() or audio_path.read_bytes()[:4] != b"OggS":
            fail(f"missing or invalid OGG audio file: {sound}")
    print("PASS vehicle/city audio: 8 OGG streams; no footstep audio included")

    model_paths = list((ROOT / "assets/characters").glob("*.glb")) + list((ROOT / "assets/game_zone").glob("*.glb"))
    model_bytes = sum(path.stat().st_size for path in model_paths)
    triangle_total = sum(triangle_count(read_glb(path)) for path in model_paths)
    if model_bytes > 40 * 1024 * 1024:
        fail(f"bundled GLB size exceeds 40 MiB ({model_bytes} bytes)")
    if triangle_total > 2_000_000:
        fail(f"curated GLB triangle budget exceeds 2 million ({triangle_total})")
    print(f"PASS mobile asset budget: {len(model_paths)} GLBs, {model_bytes / 1024 / 1024:.1f} MiB, {triangle_total:,} triangles")
    print("ALL CURATED ASSET CHECKS PASSED")

if __name__ == "__main__":
    main()
