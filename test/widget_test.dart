import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:latlong2/latlong.dart';

import 'package:pinit_app/instagram_embed.dart';
import 'package:pinit_app/main.dart';
import 'package:pinit_app/map_explorer_screen.dart';
import 'package:pinit_app/public_shop.dart';
import 'package:pinit_app/reservation.dart';
import 'package:pinit_app/shop.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('PinItApp builds', (WidgetTester tester) async {
    await tester.pumpWidget(const PinItApp());
    expect(find.byType(PinItApp), findsOneWidget);
  });

  testWidgets('넓은 화면에서는 하단 탭 대신 왼쪽 세로 메뉴가 보이고 예약 양식은 600px까지만 늘어난다', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const PinItApp());

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);

    await tester.tap(find.text('내 예약'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('예약 문의 쓰기'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(ReservationFormScreen)).width, 600);
  });

  testWidgets('홈에서 카테고리를 고르면 그 카테고리 디자인만 보인다', (WidgetTester tester) async {
    await tester.pumpWidget(const PinItApp());

    // 홈: 무엇을 예약하시겠어요? + 6개 카테고리 (메이크업 포함)
    expect(find.text('무엇을 예약하시겠어요?'), findsOneWidget);
    expect(find.text('메이크업'), findsOneWidget);
    expect(find.text('샵 지도 ✓'), findsNWidgets(6)); // 공공데이터로 6개 카테고리 모두 실제 샵이 있음

    await tester.tap(find.text('메이크업'));
    await tester.pumpAndSettle();
    expect(find.text('120,000원'), findsOneWidget);
    expect(find.text('55,000원'), findsNothing); // 네일 디자인은 숨김

    // 상단 카테고리 칩 '전체'로 해제 (첫 번째 '전체'가 카테고리 칩)
    await tester.tap(find.text('전체').first);
    await tester.pumpAndSettle();
    expect(find.text('55,000원'), findsOneWidget);
  });

  testWidgets('내 예약의 디자인 둘러보기는 항상 전체 디자인으로 간다', (WidgetTester tester) async {
    await tester.pumpWidget(const PinItApp());
    await tester.tap(find.text('꽃집'));
    await tester.pumpAndSettle();
    expect(find.text('55,000원'), findsNothing);

    await tester.tap(find.text('내 예약'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('디자인 둘러보기'));
    await tester.pumpAndSettle();
    expect(find.text('55,000원'), findsOneWidget);
  });

  testWidgets('디자인에서 예약 문의하면 예약 양식이 자동으로 채워진다', (WidgetTester tester) async {
    await tester.pumpWidget(const PinItApp());
    await tester.tap(find.text('디자인'));
    await tester.pumpAndSettle();

    // 첫 번째 디자인(루나네일 - 시럽 마블 글리터 아트) 선택
    await tester.tap(find.text('55,000원'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('이 디자인으로 예약 문의하기'));
    await tester.pumpAndSettle();

    // 예약 양식 화면이 열림 + 샵/디자인 자동 입력 확인
    expect(find.byType(ReservationFormScreen), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '루나네일'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '시럽 마블 글리터 아트'), findsOneWidget);
  });

  testWidgets('디자인 탭: 가격대로 거르고 카드의 양식 쓰기로 바로 예약 양식을 연다', (WidgetTester tester) async {
    await tester.pumpWidget(const PinItApp());
    await tester.tap(find.text('디자인'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('가격 전체'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('7만원 이상').last);
    await tester.pumpAndSettle();
    expect(find.text('95,000원'), findsOneWidget);
    expect(find.text('55,000원'), findsNothing);
    expect(find.text('디자인 6개'), findsOneWidget); // 83,000~ · 95,000 · 76,000~ · 80,000 · 70,000 · 120,000

    // 네 번째 카드(잉크타투)의 양식 쓰기
    await tester.tap(find.text('양식 쓰기').at(3));
    await tester.pumpAndSettle();
    expect(find.byType(ReservationFormScreen), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '잉크타투'), findsOneWidget);
    expect(find.text('타사 제거'), findsNothing); // 네일이 아니면 옵션 없음
  });

  testWidgets('날짜와 시간을 고르지 않으면 안내 메시지가 뜬다', (WidgetTester tester) async {
    await tester.pumpWidget(const PinItApp());

    await tester.tap(find.text('내 예약'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('예약 문의 쓰기'));
    await tester.pumpAndSettle();
    await _scrollToSubmit(tester);
    await tester.tap(find.text('카카오톡으로 보내기'));
    await tester.pump();

    expect(find.text('희망 날짜와 시간을 선택해주세요.'), findsOneWidget);
  });

  testWidgets('희망 시간은 30분 간격으로 고르거나 직접 입력할 수 있다', (WidgetTester tester) async {
    await tester.pumpWidget(const PinItApp());
    await tester.tap(find.text('내 예약'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('예약 문의 쓰기'));
    await tester.pumpAndSettle();

    // 오전 9:00부터 오후 9:00까지 30분 간격
    expect(find.text('9:00'), findsOneWidget);
    expect(find.text('9:30'), findsOneWidget);
    await tester.ensureVisible(find.text('21:00'));
    await tester.pumpAndSettle();
    expect(find.text('21:00'), findsOneWidget);
    expect(find.text('21:30'), findsNothing);

    // 직접 입력을 고르면 입력 칸이 나타남
    await tester.ensureVisible(find.text('✏️ 직접 입력'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('✏️ 직접 입력'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '예: 오후 2시 이후 아무 때나 / 퇴근 후 7시 반'), findsOneWidget);
  });

  testWidgets('주문서를 완성하고 복사하면 내 예약 타임라인에 저장된다', (WidgetTester tester) async {
    // 테스트 환경용 가짜 클립보드
    String? clipboardText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboardText = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(const PinItApp());
    await tester.tap(find.text('디자인'));
    await tester.pumpAndSettle();

    // 디자인 선택 → 예약 양식
    await tester.tap(find.text('55,000원'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('이 디자인으로 예약 문의하기'));
    await tester.pumpAndSettle();

    // 날짜(기본값: 내일) · 시간 · 예약자 정보 입력
    await tester.tap(find.text('날짜 선택하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('15:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15:00'));
    // 네일 디자인이라 옵션(제거·연장)이 보임
    await _scrollTo(tester, find.text('타사 제거'));
    await tester.tap(find.text('타사 제거'));
    await tester.pump();
    final nameField = find.widgetWithText(TextFormField, '이름');
    final phoneField = find.widgetWithText(TextFormField, '연락처 (예: 010-1234-5678)');
    await _scrollTo(tester, phoneField);
    await tester.enterText(nameField, '김핀잇');
    await tester.enterText(phoneField, '010-1234-5678');
    await _scrollToSubmit(tester);
    await tester.tap(find.text('카카오톡으로 보내기'));
    await tester.pumpAndSettle();

    // 메시지 복사 → 타임라인 저장
    await tester.tap(find.text('메시지 복사하기'));
    await tester.pumpAndSettle();
    expect(clipboardText, contains('📅 희망 일시:'));
    expect(clipboardText, contains('🧴 제거: 타사 제거'));
    await tester.tap(find.widgetWithText(SnackBarAction, '내 예약'));
    await tester.pumpAndSettle();

    expect(find.text('다가오는 예약 1'), findsOneWidget);
    expect(find.text('D-1'), findsOneWidget);
    expect(find.text('시럽 마블 글리터 아트'), findsOneWidget);

    // 기기 저장소에도 저장됐는지 확인
    final saved = await ReservationStorage.load();
    expect(saved.single.shop, '루나네일');
    expect(saved.single.time, '15:00');
  });

  testWidgets('타임라인에서 단계를 누르면 진행 상황이 바뀐다', (WidgetTester tester) async {
    final reservation = Reservation(
      id: '1',
      shop: '달콤케이크',
      design: '빈티지 레터링 커스텀',
      date: DateTime.now().add(const Duration(days: 3)),
      time: '13:00',
      channel: '💬 카톡',
    );
    SharedPreferences.setMockInitialValues({
      'reservations': jsonEncode([reservation.toJson()]),
    });

    await tester.pumpWidget(const PinItApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('내 예약'));
    await tester.pumpAndSettle();

    expect(find.text('D-3'), findsOneWidget);

    // 방문 완료로 바꾸면 지난 예약으로 이동
    await tester.tap(find.text('방문 완료'));
    await tester.pumpAndSettle();
    expect(find.text('지난 예약 1'), findsOneWidget);
    expect(find.text('완료'), findsOneWidget);
    expect((await ReservationStorage.load()).single.step, 2);
  });

  testWidgets('예약이 없으면 안내 화면이 보인다', (WidgetTester tester) async {
    await tester.pumpWidget(const PinItApp());
    await tester.tap(find.text('내 예약'));
    await tester.pumpAndSettle();

    expect(find.text('아직 예약이 없어요'), findsOneWidget);
  });

  testWidgets('지난 예약 기록하기를 누르면 기록 모드 양식이 열린다', (WidgetTester tester) async {
    await tester.pumpWidget(const PinItApp());
    await tester.tap(find.text('내 예약'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('지난 예약 기록하기'));
    await tester.pumpAndSettle();

    expect(find.textContaining('다녀온 날짜 & 시간'), findsOneWidget);
  });

  testWidgets('보관함에 저장하면 하단 보관함 탭에 모이고 피드에 표시가 생긴다', (WidgetTester tester) async {
    await tester.pumpWidget(const PinItApp());
    await tester.tap(find.text('디자인'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.bookmark), findsNothing);

    // 상세 화면에서 보관함에 저장
    await tester.tap(find.text('55,000원'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('보관함에 저장'));
    await tester.pump();
    expect(find.text('보관함에 있음'), findsOneWidget);

    // 상세 화면 닫기 → 피드에 🔖 표시 + 보관함 탭 배지 1
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.bookmark), findsNWidgets(2)); // 사진 위 표시 + 카드의 「저장됨」 버튼
    expect(find.descendant(of: find.byType(Badge), matching: find.text('1')), findsOneWidget);

    // 보관함 탭에서 카테고리별로 확인
    await tester.tap(find.text('보관함'));
    await tester.pumpAndSettle();
    expect(find.text('#시럽네일 1'), findsOneWidget);
    expect(find.text('시럽 마블 글리터 아트'), findsOneWidget);

    // 기기 저장 확인
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('favorites'), contains('시럽 마블 글리터 아트'));
  });

  testWidgets('보관함에서 빼면 사라지고 되돌리기로 복구된다', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'favorites': jsonEncode([
        {'shop': '달콤케이크', 'title': '빈티지 레터링 커스텀', 'price': '38,000원', 'keyword': '#생일케이크', 'tag': '#레터링', 'img': 'https://example.com/a.jpg'},
      ]),
    });
    await tester.pumpWidget(const PinItApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('보관함'));
    await tester.pumpAndSettle();
    expect(find.text('#생일케이크 1'), findsOneWidget);

    await tester.tap(find.byTooltip('보관함에서 빼기'));
    await tester.pumpAndSettle();
    expect(find.text('아직 보관한 디자인이 없어요'), findsOneWidget);

    await tester.tap(find.text('되돌리기'));
    await tester.pumpAndSettle();
    expect(find.text('#생일케이크 1'), findsOneWidget);
  });

  testWidgets('보관함에서 예약 문의하면 예약 양식으로 이동한다', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'favorites': jsonEncode([
        {'shop': '달콤케이크', 'title': '빈티지 레터링 커스텀', 'price': '38,000원', 'keyword': '#생일케이크', 'tag': '#레터링', 'img': 'https://example.com/a.jpg'},
      ]),
    });
    await tester.pumpWidget(const PinItApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('보관함'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('빈티지 레터링 커스텀'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('빈티지 레터링 커스텀'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('이 디자인으로 예약 문의하기'));
    await tester.pumpAndSettle();

    expect(find.byType(ReservationFormScreen), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '달콤케이크'), findsOneWidget);
  });

  testWidgets('지도 탭: 등록된 채널만 버튼이 보이고 카테고리로 거를 수 있다', (WidgetTester tester) async {
    const testShops = [
      Shop(
        name: '테스트네일',
        category: '💅 네일',
        address: '서울 강남구',
        location: LatLng(37.4990, 127.0290),
        instagram: '@test_nail',
        kakaoUrl: 'https://pf.kakao.com/_test',
      ),
      Shop(
        name: '테스트케이크',
        category: '🎂 케이크',
        address: '서울 강남구',
        location: LatLng(37.5005, 127.0335),
      ),
    ];
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: MultiChannelMapExplorerScreen(shops: testShops)),
    ));
    await tester.pump();

    // 처음엔 아무 샵도 고르지 않음: 카드도 이름표도 없이 점만
    expect(find.text('N 네이버'), findsNothing);
    expect(find.text('💅 테스트네일'), findsNothing);

    // 네일 샵을 고르면 이름표 + 카드: 네이버 + 카톡 + 인스타 모두 표시
    await tester.enterText(find.byType(TextField), '테스트네일');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('💅 테스트네일'), findsOneWidget);
    expect(find.text('테스트네일'), findsNWidgets(2)); // 검색창에 입력한 글자 + 카드 제목
    expect(find.text('💬 카톡문의'), findsOneWidget);
    expect(find.text('📸 인스타'), findsOneWidget);

    // 닫기 버튼을 누르면 카드와 이름표가 사라짐
    await tester.tap(find.byTooltip('닫기'));
    await tester.pumpAndSettle();
    expect(find.text('테스트네일'), findsOneWidget); // 검색창에 입력한 글자만 남음
    expect(find.text('💅 테스트네일'), findsNothing);

    // 케이크만 보기: 링크가 없는 카톡·인스타 버튼은 숨김
    await tester.tap(find.text('🎂 케이크'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '테스트케이크');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('테스트케이크'), findsNWidgets(2)); // 검색창에 입력한 글자 + 카드 제목
    expect(find.text('N 네이버'), findsOneWidget);
    expect(find.text('💬 카톡문의'), findsNothing);

    // 등록된 샵이 없는 카테고리
    await tester.tap(find.text('🎨 타투'));
    await tester.pumpAndSettle();
    expect(find.text('이 카테고리에는 아직 등록된 샵이 없어요.'), findsOneWidget);
  });

  testWidgets('지도 탭: 샵 이름으로 검색하고 이 샵으로 예약 양식을 쓴다', (WidgetTester tester) async {
    const testShops = [
      Shop(name: '테스트네일', category: '💅 네일', address: '서울 강남구', location: LatLng(37.4990, 127.0290)),
      Shop(name: '테스트케이크', category: '🎂 케이크', address: '서울 강남구', location: LatLng(37.5005, 127.0335)),
    ];
    Map<String, String>? reserved;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MultiChannelMapExplorerScreen(shops: testShops, onReserve: (shop) => reserved = shop),
      ),
    ));
    await tester.pump();

    // 네일만 보는 중에 케이크 샵을 검색하면 전체로 바뀌고 카드가 열림
    await tester.tap(find.text('💅 네일'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '케이크');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('테스트케이크'), findsOneWidget);

    await tester.tap(find.text('이 샵으로 예약 양식 쓰기'));
    expect(reserved, {'shop': '테스트케이크', 'category': '🎂 케이크'});

    // 없는 이름
    await tester.enterText(find.byType(TextField), '없는샵');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(find.text("'없는샵' 이름의 샵을 찾지 못했어요."), findsOneWidget);
  });

  test('지도 샵 묶기: 화면에서 가까운 샵끼리 한 묶음, 확대하면 갈라짐', () {
    PublicShop at(String id, double lat, double lng) =>
        PublicShop(id: id, name: id, category: '💅 네일', address: '', floor: '', lat: lat, lng: lng);
    final shops = [
      at('a', 37.4980, 127.0276),
      at('b', 37.4981, 127.0277), // a 바로 옆 (약 15m)
      at('c', 37.5100, 127.0600), // 약 3km 떨어짐
    ];
    // 배율 15: 60px ≈ 270m 칸 → a·b는 한 묶음, c는 따로
    final groups = clusterByScreenCell(shops, 15, 60);
    expect(groups.map((g) => g.length).toList()..sort(), [1, 2]);
    // 배율 19: 60px ≈ 14m 칸 → 셋 다 따로
    expect(clusterByScreenCell(shops, 19, 60).length, 3);
  });

  test('샵 예약 채널 링크 만들기', () {
    const shop = Shop(
      name: '루나네일 강남점',
      category: '💅 네일',
      address: '서울 강남구',
      location: LatLng(37.4990, 127.0290),
      instagram: '@luna_nail',
    );
    // 네이버 링크가 없으면 네이버 지도 검색으로 연결
    expect(shop.naverUri.toString(), 'https://map.naver.com/p/search/${Uri.encodeComponent('루나네일 강남점')}');
    expect(shop.instagramUri.toString(), 'https://www.instagram.com/luna_nail/');
    expect(shop.kakaoUri, isNull);
    expect(shop.distanceLabel, endsWith('m'));
  });

  test('D-day 표시 계산', () {
    final now = DateTime(2026, 10, 4, 21, 30);
    Reservation at(DateTime date) =>
        Reservation(id: 'x', shop: 's', design: 'd', date: date, time: '11:00', channel: 'c');

    expect(at(DateTime(2026, 10, 4)).dDayLabel(now), 'D-day');
    expect(at(DateTime(2026, 10, 7)).dDayLabel(now), 'D-3');
    expect(at(DateTime(2026, 10, 2)).dDayLabel(now), 'D+2');
  });

  test('인스타 게시물 링크를 공식 임베드 주소로 바꾼다', () {
    expect(instagramEmbedUrl('https://www.instagram.com/p/DgMyvgdGEbT/?jplx=abc'),
        'https://www.instagram.com/p/DgMyvgdGEbT/embed/');
    expect(instagramEmbedUrl('instagram.com/reel/Ab_1-2'), 'https://www.instagram.com/reel/Ab_1-2/embed/');
    expect(instagramEmbedUrl('https://www.instagram.com/riyu__nail/'), isNull);
  });
}

Future<void> _scrollToSubmit(WidgetTester tester) => _scrollTo(tester, find.text('카카오톡으로 보내기'));

// 예약 양식 안에서 원하는 위젯이 보일 때까지 스크롤
Future<void> _scrollTo(WidgetTester tester, Finder finder) {
  return tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .descendant(of: find.byType(ReservationFormScreen), matching: find.byType(Scrollable))
        .first,
  );
}
