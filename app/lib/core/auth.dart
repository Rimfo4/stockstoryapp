import 'api_client.dart';
import 'token_store.dart';

/// 로그인·가입 성공: 토큰을 메모리(api)와 기기(TokenStore)에 저장
Future<void> saveLogin(String token) async {
  api.token = token;
  await TokenStore.save(token);
}

/// 로그아웃 또는 토큰 만료
Future<void> clearLogin() async {
  api.token = null;
  await TokenStore.clear();
}
