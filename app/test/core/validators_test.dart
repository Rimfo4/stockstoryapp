import 'package:flutter_test/flutter_test.dart';
import 'package:stockstoryapp/core/validators.dart';

// 서버 검증·DB 제약과 같은 기준 (users.email VARCHAR(100), nickname VARCHAR(20), bcrypt 72바이트)
void main() {
  test('이메일: 형식, 5~100자', () {
    expect(validateEmail('jm@example.com'), isNull);
    expect(validateEmail('  jm@example.com  '), isNull);
    expect(validateEmail(''), isNotNull);
    expect(validateEmail('jm@example'), isNotNull);
    expect(validateEmail('jm example@x.com'), isNotNull);
    expect(validateEmail('${'a' * 95}@x.com'), isNotNull); // 101자
  });

  test('비밀번호: 8자 이상, 72바이트 이하', () {
    expect(validatePassword('12345678'), isNull);
    expect(validatePassword('1234567'), isNotNull);
    expect(validatePassword('a' * 72), isNull);
    expect(validatePassword('a' * 73), isNotNull);
    expect(validatePassword('가' * 25), isNotNull); // 한글 25자 = 75바이트
  });

  test('닉네임: 앞뒤 공백 제외 2~20자', () {
    expect(validateNickname('투자왕JM'), isNull);
    expect(validateNickname(' 곰 '), isNotNull);
    expect(validateNickname('가' * 20), isNull);
    expect(validateNickname('가' * 21), isNotNull);
  });
}
