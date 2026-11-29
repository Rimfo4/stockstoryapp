  // 화면 표시용 형식. 값 계산(가격·수익률)은 서버가 하고 앱은 표시만 한다.

String _comma(int n) {
  final digits = n.abs().toString();
  final out = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

/// 25000 → "25,000원"
String won(num amount) => '${_comma(amount.round())}원';

/// 손익: 1150 → "+1,150원", -80 → "-80원"
String signedWon(num amount) => amount > 0 ? '+${won(amount)}' : won(amount);

/// 수익률·등락률(서버가 소수 2자리 % 로 준 값): 4.6 → "+4.60%"
String pct(num rate) => '${rate > 0 ? '+' : ''}${rate.toStringAsFixed(2)}%';
