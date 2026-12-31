"""Prepare a dense, walkable city layout using the existing VANITAS town kit."""

import argparse
import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def prepare(output):
    original = json.loads((ROOT / "assets/data/city_blocks.json").read_text())
    dimensions = {x["key"]: x["size_metres"] for x in json.loads((ROOT / "assets/models/octopath_town/dimensions.json").read_text())}
    buildings = original["buildings"][:5]
    buildings += [
        ["NorthWestTailor", "house_tall", -29.5, -19, 0],
        ["NorthWestMerchant", "merchant_house", -21.5, -19, 0],
        ["NorthEastArchive", "merchant_house", 22, -19, 0],
        ["NorthEastResidence", "house_tall", 30, -19, 0],
        ["WestCivicResidence", "house_tall", -16, -11, 0],
        ["EastCivicResidence", "house_tall", 16, -11, 0],
    ]
    roads = [r for r in original["roads"] if r["name"] in ("WestMarket", "EastGarden")]

    def road(name, a, b, width=3.8, sidewalk=0.65, surface="cobbles"):
        roads.append({"name": name, "points": [a, b], "width": width,
                      "sidewalk_width": sidewalk, "surface": surface})

    road("GrandAvenue", [0, 17], [0, 84], 5.8, 0.8)
    road("CanalBoulevard", [-35, 19], [35, 19], 3.6)
    rows = [24, 36, 48, 60, 70]
    streets = [29.5, 41.5, 53.5, 65.5, 75.5]
    columns = [-29.5, -22.5, -15.5, -8.5, 8.5, 15.5, 22.5, 29.5]
    types = ["house_tall", "shop", "merchant_house", "house_gable"]
    for row, (z, street) in enumerate(zip(rows, streets)):
        road(f"CrossStreet{row}", [-35, street], [35, street])
        for column, x in enumerate(columns):
            name = f"Block{row}House{column}"
            kind = types[(column + row) % len(types)]
            if row == 3 and column == 2:
                name, kind = "Clocktower", "clocktower"
            # The well court interrupts one facade row, leaving a public pocket.
            if row == 1 and column == 1:
                continue
            buildings.append([name, kind, x, z, 0])
            depth = dimensions[kind][2]
            road(name + "Entry", [x, z + depth / 2], [x, street], 1.2, 0.2, "flagstones")
    for x in (-35, 35):
        road("InnerWallLane" + str(x), [x, 19], [x, 75.5], 2.5, 0.35)
        road("NorthWardLink" + str(x), [x, -22], [-11 if x < 0 else 11, -22], 2.8, 0.3)
    for name, kind, x, z, _ in buildings[5:11]:
        destination = -6 if z > -14 else -14
        road(name + "Entry", [x, z + dimensions[kind][2] / 2], [x, destination], 1.3, 0.2, "flagstones")
    road("NorthWestStreet", [-35, -14], [-13, -14], 2.8)
    road("NorthEastStreet", [13, -14], [35, -14], 2.8)
    road("WestCivicLane", [-35, -22], [-35, 9], 2.5, 0.35)
    road("EastCivicLane", [35, -22], [35, 9], 2.5, 0.35)
    road("SouthGateApron", [-5, 80], [5, 80], 8.0, 0.35, "flagstones")
    road("ClockCourt", [-19, 65.5], [-12, 65.5], 4.8, 0.35, "flagstones")
    road("WellCourt", [-22.5, 33], [-22.5, 40], 5.2, 0.35, "flagstones")
    decorations = [
        ["WellCourtWell", "well", -22.5, 35, 0],
        ["WellCourtBench", "bench", -25, 38, 90],
        ["ClockCourtStatue", "statue", -18.5, 64, 0],
        ["ClockCourtBench", "bench", -11.5, 64, 0],
    ]
    for i, x in enumerate((-29.5, -15.5, 15.5, 29.5)):
        decorations += [
            [f"CanalCargo{i}", "barrel", x + 2.4, 21, 0],
            [f"MerchantCart{i}", "wagon", x + 2.3, 57, 0],
        ]
    layout = {"title": "Thành phố Vành Đai · Bản đề xuất", "buildings": buildings,
              "roads": roads, "decorations": decorations,
              "walls": {"outline": [[-40, -39], [40, -39], [40, 80], [-40, 80]],
                        "height": 7.5, "gate_side": 2, "gate_width": 12}}
    output.mkdir(parents=True)
    (output / ".gdignore").touch()
    (output / "layout.json").write_text(json.dumps(layout, ensure_ascii=False, indent=2) + "\n")
    (output / "REVIEW.md").write_text(
        "# Thành phố Vành Đai\n\n**CHỜ NGƯỜI DÙNG DUYỆT**\n\n"
        f"Đô thị lớn gồm {len(buildings)} công trình, đại lộ chính, năm phố ngang, "
        "phố ven kênh, sân giếng, chợ và khu hành chính trên cao. "
        "Tường thành bao quanh, bốn tháp góc, hai tháp cổng và cổng phía nam. "
        "Bố cục mới, tái sử dụng nhà/collider, module lâu đài, texture, cảnh quan, "
        "nhân vật, camera và ngày đêm có sẵn. Không thêm nhạc hoặc dependency.\n\n"
        "Dùng WASD đi, Shift chạy, Space nhảy, Ctrl lăn, cuộn chuột zoom, "
        "N đổi buổi và R về quảng trường. Đây là bản dựng để duyệt bố cục; "
        "nhà chưa có nội thất/mua bán, tháp chưa có cầu thang và lối đi trên thành. "
        "Cửa vào đền được tắt trong proposal để không chuyển về map runtime. "
        "Chưa rà mọi mép va chạm hoặc đo FPS trên nhiều máy.\n\n"
        "Chưa thay map chính, chưa commit/push bộ cảnh quan đang chờ duyệt.\n"
    )
    print(f"Prepared {len(buildings)} buildings and {len(roads)} roads: {output}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    output = parser.parse_args().output.resolve()
    if not output.is_relative_to(ROOT / "art_source/proposals") or output.exists():
        parser.error("Choose a new directory beneath art_source/proposals")
    prepare(output)
