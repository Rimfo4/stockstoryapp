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

/// users.nickname VARCHAR(20), 앞뒤 공백 제외 2~20자
String? validateNickname(String value) {
  final n = value.trim().runes.length;
  if (n < 2 || n > 20) return '닉네임은 2~20자예요';
  return null;
}
