#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""合并分批题库：python tool/merge_bank.py assets/questions.json assets/questions_part_*.json"""
import json
import sys
from collections import Counter
from pathlib import Path

CHAPTERS = [
    "法理学", "宪法", "刑法", "行政法与行政诉讼法", "民法",
    "劳动和社会保障法", "地理常识", "历史常识", "科技常识", "文学常识",
    "航天科技成就", "经济学", "管理学", "马克思主义原理", "毛思想概论",
    "中国特色社会主义", "中共党史", "政治名词解释", "公民道德", "公文写作",
]


def load_questions(path: Path):
    data = json.loads(path.read_text(encoding="utf-8"))
    if isinstance(data, list):
        return data
    return data.get("questions", [])


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    if len(sys.argv) < 3:
        print("用法：python tool/merge_bank.py 输出文件 输入1 输入2 ...")
        return 1
    output = Path(sys.argv[1])
    inputs = [Path(p) for p in sys.argv[2:]]
    merged = []
    seen = set()
    duplicates = []
    for path in inputs:
        if not path.exists():
            print(f"跳过不存在的文件：{path}")
            continue
        for q in load_questions(path):
            qid = q.get("id")
            if not qid:
                continue
            if qid in seen:
                duplicates.append(qid)
                continue
            seen.add(qid)
            merged.append(q)
    merged.sort(key=lambda q: (CHAPTERS.index(q["chapter"]) if q.get("chapter") in CHAPTERS else 99, q.get("id", "")))
    result = {
        "version": "1.0.0",
        "source": "《公共基础知识学霸笔记（推荐）》",
        "description": "公共基础知识离线题库，按 PDF 章节整理；每题含章节、知识点、题型、选项、答案、解析、原文依据、频率与页码。",
        "generatedAt": "2026-12-04",
        "chapters": [c for c in CHAPTERS if any(q.get("chapter") == c for q in merged)],
        "questionCount": len(merged),
        "questions": merged,
    }
    output.write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"已写入 {output}：{len(merged)} 题")
    if duplicates:
        print(f"跳过重复 id {len(duplicates)} 个：{', '.join(duplicates[:10])}")
    print("章节分布：", dict(Counter(q.get("chapter") for q in merged)))
    print("频率分布：", dict(Counter(q.get("frequency") for q in merged)))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
