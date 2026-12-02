import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_store/api/api_client.dart';

class _UploadClient extends http.BaseClient {
  _UploadClient(this.handler);
  final Future<http.StreamedResponse> Function(http.BaseRequest) handler;
  int sends = 0;
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    sends++;
    return handler(request);
  }

  @override
  void close() => closed = true;
}

void main() {
  late SharedPreferences preferences;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  ApiClient api(_UploadClient client) => ApiClient(
    appBaseUrl: 'https://upload.example.invalid',
    sharedPreferences: preferences,
    multipartTimeout: const Duration(seconds: 2),
    multipartClientFactory: () => client,
  );

  test('multipart accepts and unwraps 201 without retrying', () async {
    final client = _UploadClient((request) async {
      expect(request, isA<http.AbortableMultipartRequest>());
      expect((request as http.MultipartRequest).fields['name'], 'test banner');
      return http.StreamedResponse(Stream.value(utf8.encode(jsonEncode({
        'identical_code': 'default_201',
        'message': 'Created',
        'content': {'id': 7},
      }))), 201);
    });
    final response = await api(client).postMultipartData('/test-banner',
      {'name': 'test banner'}, [], handleError: false);
    expect(response.statusCode, 201);
    expect(response.body, {'id': 7});
    expect(client.sends, 1);
    expect(client.closed, isTrue);
  });

  testWidgets('header deadline aborts transport and ignores late success', (tester) async {
    final pending = Completer<http.StreamedResponse>();
    bool aborted = false;
    final client = _UploadClient((request) {
      (request as http.Abortable).abortTrigger!.then((_) => aborted = true);
      return pending.future;
    });
    final result = api(client).postMultipartData('/test-banner', {}, [], handleError: false);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    final response = await result;
    expect(response.statusCode, 0);
    expect(response.statusText, 'upload_result_unknown');
    expect(aborted, isTrue);
    expect(client.closed, isTrue);
    pending.complete(http.StreamedResponse(Stream.value(utf8.encode('{}')), 201));
    await tester.pump();
    expect(client.sends, 1);
    expect(response.statusCode, 0);
  });

  testWidgets('response-body deadline also aborts a stalled upload response', (tester) async {
    final stream = StreamController<List<int>>();
    final client = _UploadClient((request) async {
      (request as http.Abortable).abortTrigger!.then((_) => stream.close());
      return http.StreamedResponse(stream.stream, 201);
    });
    final result = api(client).postMultipartData('/test-banner', {}, [], handleError: false);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    final response = await result;
    expect(response.statusCode, 0);
    expect(response.statusText, 'upload_result_unknown');
    expect(client.sends, 1);
    expect(client.closed, isTrue);
    await tester.pump();
  });

  test('transport error after send is uncertain and is never retried', () async {
    final client = _UploadClient((_) async => throw http.ClientException('network unavailable'));
    final response = await api(client).postMultipartData('/test-banner', {}, [], handleError: false);
    expect(response.statusCode, 0);
    expect(response.statusText, 'upload_result_unknown');
    expect(client.sends, 1);
    expect(client.closed, isTrue);
  });
}
