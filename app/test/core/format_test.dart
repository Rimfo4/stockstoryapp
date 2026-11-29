import 'package:flutter_test/flutter_test.dart';
import 'package:stockstoryapp/core/format.dart';

void main() {
  test('won: 세 자리 쉼표 + 원', () {
    expect(won(0), '0원');
    expect(won(950), '950원');
    expect(won(25000), '25,000원');
    expect(won(1234567), '1,234,567원');
    expect(won(-17400), '-17,400원');
  });

  test('signedWon: 손익은 부호를 붙인다', () {
    expect(signedWon(1150), '+1,150원');
    expect(signedWon(-80), '-80원');
    expect(signedWon(0), '0원');
  });

  test('pct: 서버가 준 소수 2자리 % 를 부호와 함께 표시', () {
    expect(pct(4.6), '+4.60%');
    expect(pct(-0.79), '-0.79%');
    expect(pct(0), '0.00%');
    expect(pct(22.4), '+22.40%');
  });
}
