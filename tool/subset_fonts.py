"""Pretendard 폰트를 앱에 넣을 크기로 줄이기 (assets/fonts/ 생성)

웹에서 '꽃' · '뺐'처럼 자주 안 쓰는 한글이 네모(☒)로 깨져서 한글 폰트를 앱에 넣는데,
원본은 한 굵기에 1.5MB라 4종이면 6MB가 넘음 (Flutter 웹은 시작할 때 폰트를 전부 받음).
그래서 아래 글자만 남김:
  - 자주 쓰는 한글 2,350자 (KS X 1001, euc-kr로 쓸 수 있는 글자)
  - 앱 코드(lib/)와 샵 데이터(assets/data/)에 실제로 나오는 한글
  - 영문 · 숫자 · 문장부호 · 한글 자모 · 자주 쓰는 기호
여기에 없는 글자는 지금처럼 브라우저가 받아오는 기본 글꼴로 보임.

준비: pip install fonttools
원본: https://github.com/orioncactus/pretendard (v1.3.9, dist/public/static/*.otf, SIL OFL 1.1)
실행: python tool/subset_fonts.py <원본 otf 폴더>
"""

import pathlib
import sys

from fontTools import subset

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / 'assets' / 'fonts'
WEIGHTS = ['Regular', 'SemiBold', 'Bold', 'ExtraBold']  # 앱에서 쓰는 굵기: 400 · 600 · 700 · 800(900도 이걸로)


def is_hangul(ch: str) -> bool:
    return 0xAC00 <= ord(ch) <= 0xD7A3


def ks_x_1001_hangul() -> set[str]:
    chars = set()
    for code in range(0xAC00, 0xD7A4):
        # 2바이트로 쓸 수 있는 글자만 (나머지는 파이썬이 8바이트 조합 코드로 바꿔줘서 걸러야 함)
        if len(chr(code).encode('euc_kr')) == 2:
            chars.add(chr(code))
    return chars


def used_hangul() -> set[str]:
    chars = set()
    for folder, pattern in [('lib', '*.dart'), ('assets/data', '*.json')]:
        for path in (ROOT / folder).rglob(pattern):
            chars.update(ch for ch in path.read_text(encoding='utf-8') if is_hangul(ch))
    return chars


def ranges(*pairs: tuple[int, int]) -> set[str]:
    return {chr(c) for start, end in pairs for c in range(start, end + 1)}


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    src = pathlib.Path(sys.argv[1])

    hangul = ks_x_1001_hangul() | used_hangul()
    others = ranges(
        (0x0020, 0x007E),  # 영문 · 숫자 · 기본 기호
        (0x00A0, 0x00FF),  # · © 등
        (0x2000, 0x206F),  # 문장부호 (… ‘ ’ “ ” –)
        (0x20A9, 0x20A9),  # ₩
        (0x2190, 0x21FF),  # 화살표
        (0x2460, 0x24FF),  # ① ②
        (0x25A0, 0x25FF),  # ■ ● ▲
        (0x2600, 0x26FF),  # ★ ♡
        (0x2713, 0x2713),  # ✓
        (0x3000, 0x303F),  # 「 」 등 CJK 기호
        (0x3131, 0x318E),  # 한글 자모 (ㅋㅋ)
        (0xFF01, 0xFF5E),  # 전각 기호
    )
    text = ''.join(sorted(hangul | others))
    print(f'한글 {len(hangul)}자 (KS X 1001 2,350자 + 앱·데이터에만 있는 {len(hangul) - 2350}자)')

    OUT.mkdir(parents=True, exist_ok=True)
    options = subset.Options()
    options.layout_features = ['*']  # 커닝 등 글자 모양 정보는 유지
    options.name_IDs = ['*']
    options.notdef_outline = True
    for weight in WEIGHTS:
        font = subset.load_font(str(src / f'Pretendard-{weight}.otf'), options)
        subsetter = subset.Subsetter(options)
        subsetter.populate(text=text)
        subsetter.subset(font)
        out = OUT / f'Pretendard-{weight}.otf'
        subset.save_font(font, str(out), options)
        print(f'{out.relative_to(ROOT)}: {out.stat().st_size / 1024:.0f}KB')


if __name__ == '__main__':
    main()
