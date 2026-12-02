import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:http_parser/http_parser.dart';
import 'package:sixam_mart_store/api/api_checker.dart';
import 'package:sixam_mart_store/common/models/error_response.dart';
import 'package:sixam_mart_store/util/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' as foundation;

class ApiClient extends GetxService {
  final String appBaseUrl;
  final SharedPreferences sharedPreferences;
  static const String noInternetMessage =
      'Connection to API server failed due to internet connection';
  final int timeoutInSeconds = 30;
  final Duration multipartTimeout;
  final http.Client Function() _multipartClientFactory;

  String? token;
  String? type;
  late Map<String, String> _mainHeaders;

  ApiClient({required this.appBaseUrl, required this.sharedPreferences,
    this.multipartTimeout = const Duration(minutes: 2),
    http.Client Function()? multipartClientFactory,
  }) : _multipartClientFactory = multipartClientFactory ?? http.Client.new {
    token = sharedPreferences.getString(AppConstants.token);
    type = sharedPreferences.getString(AppConstants.type);
    updateHeader(
      token,
      sharedPreferences.getString(AppConstants.languageCode),
      null,
      type,
    );
  }

  void updateHeader(
    String? token,
    String? languageCode,
    int? moduleID,
    String? type,
  ) {
    _mainHeaders = {
      'Content-Type': 'application/json; charset=UTF-8',
      AppConstants.localizationKey:
          languageCode ?? AppConstants.languages[0].languageCode!,
      AppConstants.moduleId: moduleID != null ? moduleID.toString() : '',
      'Authorization': 'Bearer $token',
      'vendorType': type ?? '',
    };
  }

  Map<String, String> getHeader() => _mainHeaders;

  static bool isSensitiveEndpoint(String uri) =>
      uri.startsWith('/api/v1/auth/') || uri.startsWith('/api/v1/ai/') ||
      uri.split('?').first == AppConstants.tokenUri;

  Future<Response> getData(
    String uri, {
    Map<String, dynamic>? query,
    Map<String, String>? headers,
    bool handleError = true,
  }) async {
    try {
      debugPrint('====> API Call: ${isSensitiveEndpoint(uri) ? '[authentication]' : uri}');
      http.Response response = await http
          .get(Uri.parse(appBaseUrl + uri), headers: headers ?? _mainHeaders)
          .timeout(Duration(seconds: timeoutInSeconds));
      return handleResponse(response, uri, handleError);
    } catch (e) {
      return const Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  Future<Response> postData(
    String uri,
    dynamic body, {
    Map<String, String>? headers,
    bool handleError = true,
  }) async {
    try {
      debugPrint('====> API Call: ${isSensitiveEndpoint(uri) ? '[authentication]' : uri}');
      http.Response response = await http
          .post(
            Uri.parse(appBaseUrl + uri),
            body: jsonEncode(body),
            headers: headers ?? _mainHeaders,
          )
          .timeout(Duration(seconds: timeoutInSeconds));
      print("=1p;l.===> API Response: $response");
      return handleResponse(response, uri, handleError);
    } catch (e) {
      return const Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  Future<Response> postMultipartData(
    String uri,
    Map<String, String> body,
    List<MultipartBody> multipartBody, {
    List<MultipartDocument>? multipartDocument,
    Map<String, String>? headers,
    bool handleError = true,
  }) async {
    final abort = Completer<void>();
    http.Client? uploadClient;
    bool sent = false;
    try {
      debugPrint('====> API Call: ${isSensitiveEndpoint(uri) ? '[authentication]' : uri}');
      final request = http.AbortableMultipartRequest(
        'POST',
        Uri.parse(appBaseUrl + uri),
        abortTrigger: abort.future,
      );
      request.headers.addAll(headers ?? _mainHeaders);
      for (MultipartBody multipart in multipartBody) {
        if (multipart.file != null) {
          if (foundation.kIsWeb) {
            Uint8List list = await multipart.file!.readAsBytes();
            http.MultipartFile part = http.MultipartFile(
              multipart.key,
              multipart.file!.readAsBytes().asStream(),
              list.length,
              filename: basename(multipart.file!.path),
              contentType: MediaType('image', 'jpg'),
            );
            request.files.add(part);
          } else {
            File file = File(multipart.file!.path);
            request.files.add(
              http.MultipartFile(
                multipart.key,
                file.readAsBytes().asStream(),
                file.lengthSync(),
                filename: file.path.split('/').last,
              ),
            );
          }
        }
      }

      if (multipartDocument != null && multipartDocument.isNotEmpty) {
        for (MultipartDocument file in multipartDocument) {
          File other = File(file.file!.files.single.path!);
          Uint8List list0 = await other.readAsBytes();
          var part = http.MultipartFile(
            file.key,
            other.readAsBytes().asStream(),
            list0.length,
            filename: basename(other.path),
          );
          request.files.add(part);
        }
      }

      request.fields.addAll(body);
      uploadClient = _multipartClientFactory();
      sent = true;
      final http.Response response = await uploadClient.send(request)
          .then(http.Response.fromStream).timeout(multipartTimeout, onTimeout: () {
        if (!abort.isCompleted) abort.complete();
        uploadClient?.close();
        throw TimeoutException('Multipart response deadline exceeded');
      });
      return handleResponse(response, uri, handleError);
    } catch (_) {
      // Aborting transport cannot undo a write already committed by the server.
      // Never retry mutations automatically or describe an unknown result as a
      // confirmed failure; the user must check the refreshed list first.
      final failure = Response(statusCode: 0,
        statusText: sent ? 'upload_result_unknown'.tr : noInternetMessage);
      if (handleError) ApiChecker.checkApi(failure);
      return failure;
    } finally {
      uploadClient?.close();
    }
  }

  Future<Response> putData(
    String uri,
    dynamic body, {
    Map<String, String>? headers,
    bool handleError = true,
  }) async {
    try {
      debugPrint('====> API Call: ${isSensitiveEndpoint(uri) ? '[authentication]' : uri}');
      http.Response response = await http
          .put(
            Uri.parse(appBaseUrl + uri),
            body: jsonEncode(body),
            headers: headers ?? _mainHeaders,
          )
          .timeout(Duration(seconds: timeoutInSeconds));
      return handleResponse(response, uri, handleError);
    } catch (e) {
      return const Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  Future<Response> deleteData(
    String uri, {
    Map<String, String>? headers,
    bool handleError = true,
  }) async {
    try {
      debugPrint('====> API Call: ${isSensitiveEndpoint(uri) ? '[authentication]' : uri}');
      http.Response response = await http
          .delete(Uri.parse(appBaseUrl + uri), headers: headers ?? _mainHeaders)
          .timeout(Duration(seconds: timeoutInSeconds));
      return handleResponse(response, uri, handleError);
    } catch (e) {
      return const Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  Response handleResponse(
    http.Response response,
    String uri,
    bool handleError,
  ) {
    dynamic body;
    try {
      body = jsonDecode(response.body);
    } catch (_) {}
    // Unwrap the new API envelope centrally, while retaining legacy responses.
    final String? envelopeMessage = envelopeMessageOf(
      body,
      response.statusCode,
    );
    body = unwrapEnvelope(body, response.statusCode);
    Response response0 = Response(
      body: body ?? response.body,
      bodyString: response.body,
      headers: response.headers,
      statusCode: response.statusCode,
      statusText: envelopeMessage ?? response.reasonPhrase,
    );
    if (!isSuccessCode(response0.statusCode) &&
        response0.body != null &&
        response0.body is! String) {
      final String? envelopeError = envelopeErrorMessageOf(response0.body);
      if (envelopeError != null) {
        response0 = Response(
          statusCode: response0.statusCode,
          body: response0.body,
          statusText: envelopeError,
        );
      } else if (response0.body.toString().startsWith('{errors: [{code:')) {
        ErrorResponse errorResponse = ErrorResponse.fromJson(response0.body);
        response0 = Response(
          statusCode: response0.statusCode,
          body: response0.body,
          statusText: errorResponse.errors![0].message,
        );
      } else if (response0.body.toString().startsWith('{message')) {
        response0 = Response(
          statusCode: response0.statusCode,
          body: response0.body,
          statusText: response0.body['message'],
        );
      }
    } else if (!isSuccessCode(response0.statusCode) && response0.body == null) {
      response0 = const Response(statusCode: 0, statusText: noInternetMessage);
    }
    log(
      isSensitiveEndpoint(uri)
          ? '====> Authentication response: [${response0.statusCode}]'
          : '====> API Response: [${response0.statusCode}] $uri',
    );
    if (handleError) {
      if (isSuccessCode(response0.statusCode)) {
        return response0;
      } else {
        ApiChecker.checkApi(response0);
        return const Response();
      }
    } else {
      return response0;
    }
  }

  /// Treat any successful 2xx HTTP status as success.
  static bool isSuccessCode(int? statusCode) =>
      statusCode != null && statusCode >= 200 && statusCode < 300;

  /// Preserve legacy response bodies and error envelopes. Unwrap only a
  /// successful new-format response with a non-null content payload.
  static dynamic unwrapEnvelope(dynamic body, int? statusCode) {
    if (!isSuccessCode(statusCode) || body is! Map) return body;
    if (!body.containsKey('identical_code') || body['content'] == null)
      return body;
    return body['content'];
  }

  static String? envelopeMessageOf(dynamic body, int? statusCode) {
    if (!isSuccessCode(statusCode) || body is! Map) return null;
    if (!body.containsKey('identical_code') || body['content'] == null)
      return null;
    final dynamic message = body['message'];
    return message is String ? message : null;
  }

  /// Surface useful validation errors without losing the raw error envelope.
  static String? envelopeErrorMessageOf(dynamic body) {
    if (body is! Map || !body.containsKey('identical_code')) return null;
    final dynamic errors = body['errors'];
    if (errors is List && errors.isNotEmpty) {
      final dynamic first = errors.first;
      if (first is Map && first['message'] is String) {
        return first['message'] as String;
      }
    } else if (errors is Map && errors.isNotEmpty) {
      final dynamic first = errors.values.first;
      if (first is List && first.isNotEmpty) return first.first?.toString();
      if (first != null && first is! List) return first.toString();
    }
    final dynamic message = body['message'];
    return message is String ? message : null;
  }
}

class MultipartBody {
  String key;
  XFile? file;

  MultipartBody(this.key, this.file);
}

class MultipartDocument {
  String key;
  FilePickerResult? file;
  MultipartDocument(this.key, this.file);
}

extension ApiResponsePayload on Response {
  dynamic get content => body is Map && (body as Map).containsKey('content')
      ? body['content']
      : body;

  String? get apiMessage => body is Map ? body['message']?.toString() : null;

  PaginationModel? get pagination {
    final dynamic value = content is Map ? content['pagination'] : null;
    return value is Map
        ? PaginationModel.fromJson(Map<String, dynamic>.from(value))
        : null;
  }

  List<dynamic> get dataList {
    final dynamic payload = body;
    if (payload is List) return payload;
    if (payload is Map) {
      for (final String key in const [
        'data',
        'items',
        'orders',
        'categories',
        'banners',
        'campaigns',
        'coupons',
        'addons',
        'methods',
        'transactions',
        'disbursements',
        'reviews',
        'zones',
        'vehicles',
        'withdrawals',
      ]) {
        final dynamic value = payload[key];
        if (value is List) return value;
      }
    }
    return <dynamic>[];
  }

  Map<String, dynamic> get contentMap {
    if (body is Map) {
      final dynamic data = body['data'];
      if (data is Map) return Map<String, dynamic>.from(data);
      return Map<String, dynamic>.from(body);
    }
    return <String, dynamic>{};
  }
}

class PaginationModel {
  final int? currentPage;
  final int? lastPage;
  final int? total;

  const PaginationModel({this.currentPage, this.lastPage, this.total});

  factory PaginationModel.fromJson(Map<String, dynamic> json) =>
      PaginationModel(
        currentPage: int.tryParse('${json['current_page'] ?? ''}'),
        lastPage: int.tryParse('${json['last_page'] ?? ''}'),
        total: int.tryParse('${json['total'] ?? json['total_size'] ?? ''}'),
      );
}
