import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stockstoryapp/core/token_store.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('저장 → 불러오기 → 삭제', () async {
    expect(await TokenStore.load(), isNull);
    await TokenStore.save('jwt-token');
    expect(await TokenStore.load(), 'jwt-token');
    await TokenStore.clear();
    expect(await TokenStore.load(), isNull);
  });
}
