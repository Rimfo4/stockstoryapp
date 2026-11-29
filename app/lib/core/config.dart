// 서버 주소는 이 한 곳에만 둔다.
// 기본값 `10.0.2.2` 는 Android 에뮬레이터에서 PC 의 localhost 를 가리킨다.
// 다른 환경(실기기, 웹)은 실행할 때 바꾼다
// `flutter run --dart-define=API_BASE_URL=http://192.168.0.10:3000` (PC 의 IP로 바꿔서 한다.)
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:3000',
);
