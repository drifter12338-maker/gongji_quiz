#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""校验题库 JSON：字段、选项、答案、权重、页码、广告词。"""
import json
import re
import sys
from collections import Counter
from pathlib import Path

CHAPTERS = [
    "法理学", "宪法", "刑法", "行政法与行政诉讼法", "民法",
    "劳动和社会保障法", "地理常识", "历史常识", "科技常识", "文学常识",
    "航天科技成就", "经济学", "管理学", "马克思主义原理", "毛思想概论",
    "中国特色社会主义", "中共党史", "政治名词解释", "公民道德", "公文写作",
]
AD_PATTERN = re.compile(r"fq5772|白菜价|加V|微信号", re.IGNORECASE)
WEIGHTS = {"high": 3, "medium": 2, "low": 1}


def load_questions(path: Path):
    data = json.loads(path.read_text(encoding="utf-8"))
    if isinstance(data, list):
        return data
    if isinstance(data, dict) and isinstance(data.get("questions"), list):
        return data["questions"]
    raise ValueError(f"{path} 不是题目数组，也不是包含 questions 的对象")


def validate(questions):
    errors = []
    ids = set()
    for index, q in enumerate(questions):
        name = q.get("id") or f"第{index + 1}题"
        if not isinstance(q, dict):
            errors.append(f"{name}: 不是对象")
            continue
        for field in ("id", "chapter", "knowledgePoint", "type", "stem", "options", "answer", "explanation", "source", "sourcePage", "frequency", "baseWeight"):
            if field not in q:
                errors.append(f"{name}: 缺少字段 {field}")
        if not isinstance(q.get("id"), str) or not q.get("id"):
            errors.append(f"{name}: id 为空")
        elif q["id"] in ids:
            errors.append(f"{name}: id 重复")
        else:
            ids.add(q["id"])
        if q.get("chapter") not in CHAPTERS:
            errors.append(f"{name}: 章节名不合法 {q.get('chapter')!r}")
        if q.get("type") not in ("single", "judge"):
            errors.append(f"{name}: type 必须是 single/judge")
        options = q.get("options")
        if not isinstance(options, list):
            errors.append(f"{name}: options 不是数组")
            options = []
        if q.get("type") == "judge":
            if options != ["正确", "错误"]:
                errors.append(f"{name}: 判断题 options 必须固定为 ['正确', '错误']")
        elif q.get("type") == "single" and len(options) != 4:
            errors.append(f"{name}: 单选题必须有 4 个选项（当前 {len(options)}）")
        if q.get("answer") not in options:
            errors.append(f"{name}: answer 不在 options 中")
        freq = q.get("frequency")
        if freq not in WEIGHTS:
            errors.append(f"{name}: frequency 必须是 high/medium/low")
        elif q.get("baseWeight") != WEIGHTS[freq]:
            errors.append(f"{name}: baseWeight 应为 {WEIGHTS[freq]}")
        page = q.get("sourcePage")
        if not isinstance(page, int) or not (1 <= page <= 184):
            errors.append(f"{name}: sourcePage 必须是 1—184 的整数")
        for field in ("stem", "explanation", "source", "knowledgePoint"):
            if not isinstance(q.get(field), str) or not q.get(field, "").strip():
                errors.append(f"{name}: {field} 不能为空")
        if AD_PATTERN.search(json.dumps(q, ensure_ascii=False)):
            errors.append(f"{name}: 含有广告关键词")
    return errors


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    paths = [Path(p) for p in sys.argv[1:]] or [Path("assets/questions.json")]
    questions = []
    for path in paths:
        if not path.exists():
            print(f"找不到文件：{path}")
            return 1
        questions.extend(load_questions(path))
    errors = validate(questions)
    print(f"文件：{', '.join(str(p) for p in paths)}")
    print(f"题目总数：{len(questions)}")
    print("章节分布：")
    for chapter, count in Counter(q.get("chapter") for q in questions).most_common():
        print(f"  {chapter}: {count}")
    print("频率分布：", dict(Counter(q.get("frequency") for q in questions)))
    print("题型分布：", dict(Counter(q.get("type") for q in questions)))
    if errors:
        print(f"\n发现 {len(errors)} 个问题：")
        for error in errors[:80]:
            print(f"  - {error}")
        return 1
    print("\n校验通过 ✅")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
