import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../constants/app_constants.dart';
import '../errors/exceptions.dart';

/// Сервис для работы с сетью
/// Обеспечивает единый интерфейс для HTTP запросов
class NetworkService {
  static final NetworkService _instance = NetworkService._internal();
  factory NetworkService() => _instance;
  NetworkService._internal();

  final http.Client _client = http.Client();
  String? _authToken;

  /// Установить токен авторизации
  void setAuthToken(String? token) {
    _authToken = token;
    print('DEBUG: Auth token set: ${token != null ? "YES" : "NO"}');
  }

  /// Выполняет GET запрос, ожидая JSON-объект
  /// [endpoint] - конечная точка API (без базового URL)
  /// [headers] - дополнительные заголовки
  /// Возвращает Map<String, dynamic> с данными ответа
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? headers,
  }) async {
    try {
      final uri = Uri.parse('${AppConstants.apiBaseUrl}/$endpoint');

      final response = await _client
          .get(uri, headers: _buildHeaders(headers, 'application/json'))
          .timeout(Duration(milliseconds: AppConstants.connectTimeout));

      final decoded = json.decode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ServerException(
          message: 'Invalid response format',
          code: 'INVALID_FORMAT',
        );
      }
      return decoded;
    } on SocketException {
      throw const NetworkException(message: AppConstants.networkError);
    } on http.ClientException {
      throw const NetworkException(message: AppConstants.networkError);
    } catch (e) {
      throw NetworkException(message: 'Unexpected error: $e');
    }
  }

  /// Выполняет DELETE запрос
  Future<void> delete(String endpoint, {Map<String, String>? headers}) async {
    try {
      final uri = Uri.parse('${AppConstants.apiBaseUrl}/$endpoint');

      final response = await _client
          .delete(uri, headers: _buildHeaders(headers, 'application/json'))
          .timeout(Duration(milliseconds: AppConstants.connectTimeout));

      // Для DELETE достаточно того, что статус 2xx, ошибки будут обработаны
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _handleResponse(response); // бросит исключение
      }
    } on SocketException {
      throw const NetworkException(message: AppConstants.networkError);
    } on http.ClientException {
      throw const NetworkException(message: AppConstants.networkError);
    } catch (e) {
      throw NetworkException(message: 'Unexpected error: $e');
    }
  }

  /// Выполняет GET запрос, ожидая JSON-массив
  /// Используется для эндпоинтов, которые возвращают список
  Future<List<dynamic>> getList(
    String endpoint, {
    Map<String, String>? headers,
  }) async {
    try {
      final uri = Uri.parse('${AppConstants.apiBaseUrl}/$endpoint');

      final response = await _client
          .get(uri, headers: _buildHeaders(headers, 'application/json'))
          .timeout(Duration(milliseconds: AppConstants.connectTimeout));

      final decoded = json.decode(response.body);
      if (decoded is! List) {
        throw const ServerException(
          message: 'Invalid response format',
          code: 'INVALID_FORMAT',
        );
      }
      return decoded;
    } on SocketException {
      throw const NetworkException(message: AppConstants.networkError);
    } on http.ClientException {
      throw const NetworkException(message: AppConstants.networkError);
    } catch (e) {
      throw NetworkException(message: 'Unexpected error: $e');
    }
  }

  /// Выполняет POST запрос
  /// [endpoint] - конечная точка API (без базового URL)
  /// [body] - тело запроса
  /// [headers] - дополнительные заголовки
  Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    try {
      final uri = Uri.parse('${AppConstants.apiBaseUrl}/$endpoint');

      final response = await _client
          .post(
            uri,
            body: body != null ? json.encode(body) : null,
            headers: _buildHeaders(headers, 'application/json'),
          )
          .timeout(Duration(milliseconds: AppConstants.connectTimeout));

      return _handleResponse(response);
    } on SocketException {
      throw const NetworkException(message: AppConstants.networkError);
    } on http.ClientException {
      throw const NetworkException(message: AppConstants.networkError);
    } catch (e) {
      throw NetworkException(message: 'Unexpected error: $e');
    }
  }

  /// Выполняет PUT запрос
  Future<Map<String, dynamic>> put(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    try {
      final uri = Uri.parse('${AppConstants.apiBaseUrl}/$endpoint');

      final response = await _client
          .put(
            uri,
            body: body != null ? json.encode(body) : null,
            headers: _buildHeaders(headers, 'application/json'),
          )
          .timeout(Duration(milliseconds: AppConstants.connectTimeout));

      return _handleResponse(response);
    } on SocketException {
      throw const NetworkException(message: AppConstants.networkError);
    } on http.ClientException {
      throw const NetworkException(message: AppConstants.networkError);
    } catch (e) {
      throw NetworkException(message: 'Unexpected error: $e');
    }
  }

  /// Выполняет POST запрос с файлом (multipart/form-data)
  /// [endpoint] - конечная точка API (без базового URL)
  /// [filePath] - путь к файлу
  /// [fieldName] - имя поля для файла
  /// [fields] - дополнительные поля формы
  Future<Map<String, dynamic>> postMultipart(
    String endpoint,
    String filePath, {
    String fieldName = 'file',
    Map<String, String>? fields,
    List<int>? bytes,
    String? fileName,
  }) async {
    try {
      final uri = Uri.parse('${AppConstants.apiBaseUrl}/$endpoint');
      final request = http.MultipartRequest('POST', uri);

      // Добавление файла
      if (kIsWeb || bytes != null) {
        // На web работаем только с байтами, без File из dart:io
        final data = bytes ?? await File(filePath).readAsBytes();
        final multipartFile = http.MultipartFile.fromBytes(
          fieldName,
          data,
          filename: fileName ?? filePath.split('/').last,
        );
        request.files.add(multipartFile);
      } else {
        final file = File(filePath);
        if (!await file.exists()) {
          throw const NetworkException(message: 'File not found');
        }

        final stream = http.ByteStream(file.openRead());
        final length = await file.length();
        final multipartFile = http.MultipartFile(
          fieldName,
          stream,
          length,
          filename: filePath.split('/').last,
        );

        request.files.add(multipartFile);
      }

      // Добавление дополнительных полей
      if (fields != null) {
        request.fields.addAll(fields);
      }

      // Установка заголовков
      final headers = _buildHeaders(null, 'multipart/form-data');
      // Убираем заголовок авторизации для эндпоинта распознавания
      headers.remove('Authorization');
      request.headers.addAll(headers);

      // Debug logging
      print('DEBUG: Request URL: ${request.url}');
      print('DEBUG: Request method: ${request.method}');
      print('DEBUG: Request headers: ${request.headers}');
      print('DEBUG: Files count: ${request.files.length}');
      if (request.files.isNotEmpty) {
        print('DEBUG: File field name: ${request.files.first.field}');
        print('DEBUG: File name: ${request.files.first.filename}');
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      return _handleResponse(response);
    } on SocketException {
      throw const NetworkException(message: AppConstants.networkError);
    } on http.ClientException {
      throw const NetworkException(message: AppConstants.networkError);
    } catch (e) {
      throw NetworkException(message: 'Unexpected error: $e');
    }
  }

  /// Обрабатывает HTTP ответ
  /// Возвращает Map<String, dynamic> с данными или бросает исключение
  Map<String, dynamic> _handleResponse(http.Response response) {
    switch (response.statusCode) {
      case 200:
      case 201:
        try {
          return json.decode(response.body) as Map<String, dynamic>;
        } catch (e) {
          throw const ServerException(
            message: 'Invalid response format',
            code: 'INVALID_FORMAT',
          );
        }
      case 400:
        String message = 'Bad request';
        try {
          final body = json.decode(response.body);
          if (body is Map<String, dynamic>) {
            // FastAPI обычно кладёт текст в поле detail
            final detail = body['detail'];
            if (detail is String && detail.isNotEmpty) {
              message = detail;
            }
          }
        } catch (_) {
          // игнорируем ошибки парсинга, оставляем дефолтное сообщение
        }

        throw ServerException(
          message: message,
          statusCode: 400,
          code: 'BAD_REQUEST',
        );
      case 401:
        throw ServerException(
          message: 'Unauthorized',
          statusCode: 401,
          code: 'UNAUTHORIZED',
        );
      case 403:
        throw ServerException(
          message: 'Forbidden',
          statusCode: 403,
          code: 'FORBIDDEN',
        );
      case 404:
        String message = 'Not found';
        try {
          final body = json.decode(response.body);
          if (body is Map<String, dynamic>) {
            final detail = body['detail'];
            if (detail is String && detail.isNotEmpty) {
              message = detail;
            }
          }
        } catch (_) {}

        throw ServerException(
          message: message,
          statusCode: 404,
          code: 'NOT_FOUND',
        );
      case 500:
        throw const ServerException(
          message: 'Internal server error',
          statusCode: 500,
          code: 'INTERNAL_ERROR',
        );
      default:
        throw ServerException(
          message: 'Request failed with status: ${response.statusCode}',
          statusCode: response.statusCode,
          code: 'REQUEST_FAILED',
        );
    }
  }

  /// Строит заголовки для запроса
  /// [additionalHeaders] - дополнительные заголовки
  /// [contentType] - тип контента
  Map<String, String> _buildHeaders(
    Map<String, String>? additionalHeaders,
    String? contentType,
  ) {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (contentType != null) 'Content-Type': contentType,
      if (_authToken != null) 'Authorization': 'Bearer $_authToken',
    };

    if (additionalHeaders != null) {
      headers.addAll(additionalHeaders);
    }

    return headers;
  }

  /// Закрывает HTTP клиент
  void dispose() {
    _client.close();
  }
}
