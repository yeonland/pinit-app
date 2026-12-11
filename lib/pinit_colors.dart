import 'package:flutter/material.dart';

// 핀잇 포인트 색 (컨셉 B '깔끔한 예약 도구': 진한 로즈 한 가지만 쓰고 나머지는 무채색)
// 흰 글씨 대비 5.4:1 (기준 4.5:1 이상)이라 버튼 바탕 · 글자 · 테두리에 같은 색을 씀
const Color pinitAccent = Color(0xFFC2334D);
// 어두운 바탕(다크 모드)에서 쓸 밝은 톤: #1E1E1E 위 대비 5.8:1
const Color pinitAccentOnDark = Color(0xFFF0707F);

// 밝은 모드 바탕: 연회색이라 흰 카드가 또렷하게 떠 보임
const Color pinitBackground = Color(0xFFF2F2F4);

// 예약 채널 브랜드 색
const Color kakaoYellow = Color(0xFFFEE500);
const Color naverGreen = Color(0xFF03C75A);
const Color instagramPink = Color(0xFFE1306C);

// 이 너비 이상이면 넓은 화면(태블릿·웹) 레이아웃
const double pinitWideWidth = 840;

// 가격 문자열(예: '55,000원')을 숫자로
int priceValue(String? price) => int.tryParse((price ?? '').replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
