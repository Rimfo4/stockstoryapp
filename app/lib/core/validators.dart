import 'dart:convert';

// 입력 검증: 서버 검증·DB 제약과 같은 기준. 통과하면 null, 아니면 화면에 보여줄 문구.

final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// users.email VARCHAR(100)
String? validateEmail(String value) {
  final v = value.trim();
  if (v.length < 5 || v.length > 100 || !_emailRe.hasMatch(v)) return '이메일 형식이 올바르지 않아요';
  return null;
}

/// 8자 이상, bcrypt 가 쓰는 72바이트 이하
String? validatePassword(String value) {
  if (value.length < 8) return '비밀번호는 8자 이상이에요';
  if (utf8.encode(value).length > 72) return '비밀번호가 너무 길어요';
  return null;
}

/// 길이 제한이 있는 글자 입력 (앞뒤 공백 제외). 종목명 30, 업종 20, 시나리오 제목 50, 설명 300
String? validateText(String value, String label, int max) {
  final n = value.trim().runes.length;
  if (n == 0) return '$label을(를) 입력해 주세요';
  if (n > max) return '$label은(는) $max자 이하예요';
  return null;
}

/// stocks.base_price CHECK 1,000 ~ 500,000
String? validateBasePrice(String value) {
  final v = int.tryParse(value.trim());
  if (v == null || v < 1000 || v > 500000) return '시작가는 1,000~500,000원이에요';
  return null;
}

/// scenarios.impact_pct DECIMAL(5,2) CHECK -30 ~ 30
String? validateImpactPct(String value) {
  final s = value.trim();
  if (!RegExp(r'^-?\d{1,2}(\.\d{1,2})?$').hasMatch(s)) return '영향률은 소수 둘째 자리까지의 숫자예요';
  final v = double.parse(s);
  if (v < -30 || v > 30) return '영향률은 -30~30% 사이예요';
  return null;
}

/// users.nickname VARCHAR(20), 앞뒤 공백 제외 2~20자
String? validateNickname(String value) {
  final n = value.trim().runes.length;
  if (n < 2 || n > 20) return '닉네임은 2~20자예요';
  return null;
}
