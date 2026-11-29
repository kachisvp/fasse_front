import 'package:fasse_front/shared/api/api_exception.dart';
import 'package:fasse_front/shared/api/api_parse.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('変換に成功した場合は結果をそのまま返す', () {
    expect(parseApiResponse(() => 42), 42);
  });

  test('型不一致の場合はApiExceptionになり、メッセージに例外の詳細を含まない', () {
    final Map<String, dynamic> json = {'item_name': 123};

    expect(
      () => parseApiResponse(() => json['item_name'] as String),
      throwsA(
        isA<ApiException>()
            .having((e) => e.message, 'message', apiParseErrorMessage)
            .having((e) => e.message, 'message', isNot(contains('String'))),
      ),
    );
  });

  test('ApiExceptionはそのまま送出する', () {
    final original = ApiException('サーバーエラー', statusCode: 500);

    expect(
      () => parseApiResponse<void>(() => throw original),
      throwsA(same(original)),
    );
  });
}
