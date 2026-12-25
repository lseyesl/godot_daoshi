"""Negative fixtures for authoring mistakes. Run with python3 -B tools/test_street_rules.py."""
import json
import unittest
from copy import deepcopy
from pathlib import Path

from street_rules import validate

ROOT = Path(__file__).resolve().parents[1]
PLAN = json.loads((ROOT.parents[1]/"docs/level/terraces-v2/layout.json").read_text(encoding="utf8"))


class StreetTests(unittest.TestCase):
    def test_plan(self):
        validate(PLAN, ROOT)

    def test_invalid_edits(self):
        cases = [
            ("门牌重复", lambda b, r: b.append(b[0])),
            ("住户记录", lambda b, r: b.pop()),
            ("尺寸越界", lambda b, r: b[-1].update(width=3.99)),
            ("楼梯空间", lambda b, r: b[9].update(floors=2)),
            ("檐距", lambda b, r: b[-1].update(front=b[-2]["front"])),
            ("存量限制", lambda b, r: b[2].pop("constraint")),
            ("路宽不足", lambda b, r: r.append(["细巷", 1, [[0, 0], [0, 3]]])),
            ("中线", lambda b, r: r.append(["穿墙", 3, [b[-1]["front"], [0, 0]]])),
            ("道路重叠", lambda b, r: r.append(["重复", 2.4, [[2,17],[2.27,20.6],[2.25,24]]])),
            ("戏台台基", lambda b, r: r.append(["穿台", 2.15, [[-10,-46],[-10,-40]]])),
            ("未接入", lambda b, r: r.append(["孤巷", 3, [[60, 0], [62, 0]]])),
        ]
        for error, edit in cases:
            with self.subTest(error=error):
                plan = deepcopy(PLAN)
                edit(plan["buildings"], plan["roads"])
                with self.assertRaisesRegex(ValueError, error):
                    validate(plan, ROOT)


if __name__ == "__main__":
    unittest.main()
