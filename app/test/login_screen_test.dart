import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockstoryapp/core/theme.dart';
import 'package:stockstoryapp/screens/login_screen.dart';

void main() {
  Future<void> pump(WidgetTester tester) async {
    // 휴대폰 화면 크기 (360x800 dp)
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: const LoginScreen()));
  }

  testWidgets('로그인 ↔ 회원가입 전환: 닉네임 칸과 버튼 문구가 바뀐다', (tester) async {
    await pump(tester);
    expect(find.text('닉네임 (랭킹에 표시)'), findsNothing);
    expect(find.widgetWithText(FilledButton, '로그인'), findsOneWidget);

    await tester.tap(find.text('회원가입'));
    await tester.pumpAndSettle();
    expect(find.text('닉네임 (랭킹에 표시)'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '가입하고 시작하기'), findsOneWidget);
  });

  testWidgets('서버에 보내기 전에 입력 형식을 검사한다', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField).at(0), 'not-an-email');
    await tester.enterText(find.byType(TextField).at(1), '12345678');
    await tester.tap(find.widgetWithText(FilledButton, '로그인'));
    await tester.pump();
    expect(find.text('이메일 형식이 올바르지 않아요'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'jm@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'short');
    await tester.tap(find.widgetWithText(FilledButton, '로그인'));
    await tester.pump();
    expect(find.text('비밀번호는 8자 이상이에요'), findsOneWidget);
  });
}
