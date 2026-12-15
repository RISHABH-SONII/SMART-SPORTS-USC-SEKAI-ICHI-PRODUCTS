import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../common/models/api_response.dart';
import '../config/api_config.dart';
import '../constants/api_endpoints.dart';
import '../exceptions/api_exception.dart';
import '../services/storage_service.dart';

/// Base network client with error handling, interceptors, and token management
/// Single source of truth for all HTTP requests
class NetworkClient {
  static final NetworkClient _instance = NetworkClient._internal();
  factory NetworkClient() => _instance;
  NetworkClient._internal();

  http.Client _client = http.Client();
  final StorageService _storageService = StorageService();

  /// Get authentication token from storage
  Future<String?> _getAuthToken() async {
    final token = await _storageService.getString('auth_token');
    return token ?? ApiConfig.authToken;
  }

  /// Save authentication token to storage
  Future<void> saveAuthToken(String token) async {
    await _storageService.saveString('auth_token', token);
    ApiConfig.authToken = token;
  }

  /// Clear authentication token
  Future<void> clearAuthToken() async {
    await _storageService.remove('auth_token');
    ApiConfig.authToken = null;
  }

  /// Build headers with authentication token
  Future<Map<String, String>> _buildHeaders({
    Map<String, String>? additionalHeaders,
    bool requiresAuth = true,
    bool isMultipart = false,
  }) async {
    final headers = <String, String>{
      if (!isMultipart) 'Content-Type': 'application/json',
      'Accept': 'application/json',
      ...?additionalHeaders,
    };

    if (requiresAuth) {
      final token = await _getAuthToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  /// Handle HTTP response and convert to ApiResponse
  Future<ApiResponse<T>> _handleResponse<T>(
    http.Response response,
    T Function(dynamic)? fromJson,
  ) async {
    try {
      dynamic responseData;
      dynamic parsedData;

      if (response.body.isEmpty) {
        responseData = {};
      } else if (response.body.length > 8000) {
        if (response.statusCode >= 200 &&
            response.statusCode < 300 &&
            fromJson != null) {
          // Success path: decode AND parse in the background isolate to prevent UI jank
          final bodyStr = response.body;
          final result = await Isolate.run(() {
            final decoded = json.decode(bodyStr);
            return {'responseData': decoded, 'parsedData': fromJson(decoded)};
          });
          responseData = result['responseData'];
          parsedData = result['parsedData'];
        } else {
          responseData = await Isolate.run(() => json.decode(response.body));
        }
      } else {
        responseData = json.decode(response.body);
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        parsedData ??= fromJson != null ? fromJson(responseData) : responseData;

        final message = responseData is Map<String, dynamic>
            ? responseData['message'] ?? 'Success'
            : 'Success';

        return ApiResponse<T>(
          success: true,
          message: message,
          data: parsedData as T,
          statusCode: response.statusCode,
        );
      } else {
        // Handle validation errors and API error payloads
        String errorMessage = 'Request failed';
        Map<String, dynamic>? errors;

        if (responseData is Map<String, dynamic>) {
          String? detailedError;
          if (responseData.containsKey('error') &&
              responseData['error'] != null &&
              responseData['error'].toString().trim().isNotEmpty) {
            detailedError = responseData['error'].toString().trim();
          } else if (responseData.containsKey('errors') &&
              responseData['errors'] is String &&
              (responseData['errors'] as String).trim().isNotEmpty) {
            detailedError = (responseData['errors'] as String).trim();
          }

          if (responseData.containsKey('message') &&
              responseData['message'] != null &&
              responseData['message'].toString().trim().isNotEmpty) {
            final msg = responseData['message'].toString().trim();
            if (detailedError != null &&
                detailedError.isNotEmpty &&
                msg != detailedError) {
              final lowerMsg = msg.toLowerCase();
              if (lowerMsg == 'failed to update.' ||
                  lowerMsg == 'request failed' ||
                  lowerMsg == 'error' ||
                  lowerMsg == 'validation failed' ||
                  lowerMsg == 'failed to save.') {
                errorMessage = detailedError;
              } else {
                errorMessage = '$msg: $detailedError';
              }
            } else {
              errorMessage = msg;
            }
          } else if (detailedError != null && detailedError.isNotEmpty) {
            errorMessage = detailedError;
          }

          // Parse validation/field errors (e.g. Laravel: {"errors": {"field": ["msg"]}} or {"field": ["msg"]})
          if (responseData.containsKey('errors') &&
              responseData['errors'] is Map<String, dynamic>) {
            errors = responseData['errors'] as Map<String, dynamic>;
          } else if (responseData.containsKey('email') &&
              responseData['email'] is List) {
            final emailErrors = responseData['email'] as List;
            if (emailErrors.isNotEmpty) {
              errorMessage = emailErrors.first.toString();
            }
            errors = responseData;
          } else if (responseData.isNotEmpty &&
              responseData.values.every((v) => v is List)) {
            // Laravel-style: body is directly {"field.key": ["msg"], ...} with no wrapper
            errors = responseData;
          }

          // If we have a generic message (like 'Validation failed', 'Request failed', etc.) but have field errors, extract the specific validation error message
          final lowerErr = errorMessage.toLowerCase().trim();
          final isGenericError = lowerErr == 'request failed' ||
              lowerErr == 'validation failed' ||
              lowerErr == 'failed to update.' ||
              lowerErr == 'failed to save.' ||
              lowerErr == 'error' ||
              lowerErr.isEmpty;

          if (isGenericError && errors != null && errors.isNotEmpty) {
            for (final entry in errors.entries) {
              final value = entry.value;
              if (value is List && value.isNotEmpty) {
                final first = value.first.toString().trim();
                if (first.isNotEmpty) {
                  errorMessage = first;
                  break;
                }
              } else if (value is String && value.trim().isNotEmpty) {
                errorMessage = value.trim();
                break;
              }
            }
          }
        }

        throw ApiException(
          message: _formatHumanReadableMessage(errorMessage),
          statusCode: response.statusCode,
          errors: errors,
        );
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        message: 'Parsing error: $e',
        statusCode: response.statusCode,
      );
    }
  }

  String _formatHumanReadableMessage(String rawMessage) {
    if (rawMessage.contains('Undefined variable \$addressData') ||
        rawMessage.contains('Undefined variable')) {
      return 'Server error: Address data configuration issue on server. Please try again.';
    }
    if (rawMessage.contains('Attempt to read property "user_id" on null') ||
        rawMessage.contains('user_id" on null')) {
      return 'Server error: User sign-up address record not found on server. Uncheck "same as sign up" to enter address.';
    }
    if (rawMessage.contains('Undefined array key')) {
      final startIndex = rawMessage.indexOf('Undefined array key');
      final substring = rawMessage.substring(startIndex);
      final doubleQuoteParts = substring.split('"');
      String? key;
      if (doubleQuoteParts.length >= 2) {
        key = doubleQuoteParts[1];
      } else {
        final singleQuoteParts = substring.split("'");
        if (singleQuoteParts.length >= 2) {
          key = singleQuoteParts[1];
        }
      }
      if (key != null && key.trim().isNotEmpty) {
        final readableName = key.trim().replaceAll('_', ' ');
        return 'Server error: Missing field "$readableName" in request. Please check form details and try again.';
      }
      return 'Server error: A required field was missing in the request payload.';
    }
    if (rawMessage.contains('Undefined index')) {
      return 'Server error: Missing required field in request. Please check form details and try again.';
    }
    if (rawMessage.contains('SQLSTATE') || rawMessage.contains('Database')) {
      return 'A server database error occurred. Please try again later.';
    }
    return rawMessage;
  }

  /// Auth status stream to notify app about force logout
  // Using broadcast stream so multiple listeners can subscribe (e.g. main app, view models)
  // Emits false when user should be logged out
  final _authStatusController = StreamController<bool>.broadcast();
  Stream<bool> get authStatusStream => _authStatusController.stream;

  // Refresh token lock
  bool _isRefreshing = false;

  bool _isTransientConnectionError(http.ClientException e) {
    final msg = e.message.toLowerCase();
    return msg.contains('connection reset by peer') ||
        msg.contains('connection closed before full header') ||
        msg.contains('broken pipe');
  }

  /// Internal method to execute HTTP requests with automatic token refresh
  Future<ApiResponse<T>> _performRequest<T>(
    Future<http.Response> Function() requestBuilder,
    T Function(dynamic)? fromJson,
  ) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await requestBuilder();

        // Check for 401 Unauthorized
        if (response.statusCode == 401) {
          // If we are already refreshing, we can't retry immediately without complex queuing.
          // For simplicity and safety, if a 401 happens while refreshing, we assume failure.
          // OR better: if we are not refreshing, try to refresh.

          if (!_isRefreshing) {
            _isRefreshing = true;
            try {
              final refreshed = await _refreshToken();
              _isRefreshing = false;

              if (refreshed) {
                // Retry original request
                final retryResponse = await requestBuilder();
                // If it fails again with 401, we give up and let _handleResponse throw
                return await _handleResponse<T>(retryResponse, fromJson);
              }
            } catch (e) {
              _isRefreshing = false;
              // Refresh failed - Force Logout
              await clearAuthToken();
              _authStatusController.add(false);
            }
          }

          // If we couldn't refresh or refresh failed, the original 401 response will be handled,
          // likely resulting in an error.
        }

        return await _handleResponse<T>(response, fromJson);
      } on ApiException {
        rethrow;
      } on SocketException {
        throw ApiException(
          message:
              'No internet connection. Please check your network and try again.',
          statusCode: 0,
        );
      } on TimeoutException {
        throw ApiException(
          message: 'The request timed out. Please try again.',
          statusCode: 0,
        );
      } on HandshakeException {
        throw ApiException(
          message:
              'A secure connection could not be established. Please try again.',
          statusCode: 0,
        );
      } on http.ClientException catch (e) {
        if (attempt == 0 && _isTransientConnectionError(e)) {
          // Discard stale keep-alive socket and retry once with a fresh client.
          _client = http.Client();
          continue;
        }
        throw ApiException(message: 'Request error: $e', statusCode: 0);
      } catch (e) {
        throw ApiException(message: 'Request error: $e', statusCode: 0);
      }
    }
    throw ApiException(message: 'Request failed. Please try again.', statusCode: 0);
  }

  /// Try to refresh the token
  Future<bool> _refreshToken() async {
    try {
      // Direct call to refresh endpoint to avoid circular dependencies with AuthRepository
      // and to avoid using _performRequest (recursion)

      // We essentially manually reconstruct a simplistic POST request
      final uri = Uri.parse(ApiEndpoints.getRefreshTokenUrl());

      // Refresh usually doesn't need the expired bearer token if it's a public endpoint,
      // OR it needs the expired token.
      // Based on AuthRepository.refreshToken calling with requiresAuth: false,
      // it seems to be public or cookie-based?
      // Wait, if it handles "current user", it typically needs a token.
      // If the API endpoint is unprotected, it can't identify the user unless
      // there is a separate "refresh_token" string sent in body.
      // But the current impl sends empty body {}.
      // Let's assume it MIGHT expect the expired token, so we'll try sending it if available.
      // If requiresAuth: false in Repo meant "don't fail if no token", then we are fine.

      final currentToken = await _getAuthToken();
      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (currentToken != null) 'Authorization': 'Bearer $currentToken',
      };

      if (ApiConfig.enableRequestLogging) {
        print('🔄 Refreshing Token...');
        _printCurlCommand(method: 'POST', uri: uri, headers: headers, body: {});
      }

      final response = await _client
          .post(uri, headers: headers, body: '{}')
          .timeout(ApiConfig.connectTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true && responseData['data'] != null) {
          final newToken = responseData['data']['token'];
          if (newToken != null && newToken.isNotEmpty) {
            await saveAuthToken(newToken);
            if (ApiConfig.enableRequestLogging) {
              print('✅ Token Refreshed Successfully');
            }
            return true;
          }
        }
      }

      if (ApiConfig.enableRequestLogging) {
        print('❌ Token Refresh Failed: ${response.statusCode}');
      }
      return false;
    } catch (e) {
      if (ApiConfig.enableRequestLogging) {
        print('❌ Token Refresh Error: $e');
      }
      return false;
    }
  }

  /// Generic GET request
  Future<ApiResponse<T>> get<T>(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
    T Function(dynamic)? fromJson,
    bool requiresAuth = true,
    Map<String, String>? headers,
  }) async {
    return _performRequest(() async {
      var uri = Uri.parse(endpoint);
      if (queryParameters != null && queryParameters.isNotEmpty) {
        final replacedUri = uri.replace(queryParameters: queryParameters);
        uri = Uri.parse(
          replacedUri.toString().replaceAll('%3A', ':').replaceAll('%3a', ':'),
        );
      }

      final requestHeaders = await _buildHeaders(
        additionalHeaders: headers,
        requiresAuth: requiresAuth,
      );

      if (ApiConfig.enableRequestLogging) {
        final displayUrl = uri.toString().replaceAll('%3A', ':').replaceAll('%3a', ':');
        print('🚀 GET $displayUrl');
        print('📤 Headers: $requestHeaders');
        _printCurlCommand(method: 'GET', uri: uri, headers: requestHeaders);
      }

      final response = await _client
          .get(uri, headers: requestHeaders)
          .timeout(ApiConfig.connectTimeout);

      if (ApiConfig.enableRequestLogging) {
        print('📥 Status: ${response.statusCode}');
        print('📥 Body: ${response.body}');
      }

      return response;
    }, fromJson);
  }

  /// Generic POST request
  Future<ApiResponse<T>> post<T>(
    String endpoint, {
    Map<String, dynamic>? body,
    T Function(dynamic)? fromJson,
    bool requiresAuth = true,
    Map<String, String>? headers,
  }) async {
    return _performRequest(() async {
      final uri = Uri.parse(endpoint);
      final requestHeaders = await _buildHeaders(
        additionalHeaders: headers,
        requiresAuth: requiresAuth,
      );

      if (ApiConfig.enableRequestLogging) {
        print('🚀 POST $uri');
        print('📤 Headers: $requestHeaders');
        if (body != null) {
          print('📤 Body: ${json.encode(body)}');
        }
        _printCurlCommand(
          method: 'POST',
          uri: uri,
          headers: requestHeaders,
          body: body,
        );
      }

      final response = await _client
          .post(
            uri,
            headers: requestHeaders,
            body: body != null ? json.encode(body) : null,
          )
          .timeout(ApiConfig.connectTimeout);

      if (ApiConfig.enableRequestLogging) {
        print('📥 Status: ${response.statusCode}');
        print('📥 Body: ${response.body}');
      }

      return response;
    }, fromJson);
  }

  /// Generic POST request to retrieve raw bytes (e.g. for downloading files)
  Future<List<int>> postForBytes(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    final uri = Uri.parse(endpoint);
    final requestHeaders = await _buildHeaders(requiresAuth: requiresAuth);

    if (ApiConfig.enableRequestLogging) {
      print('🚀 POST (Bytes) $uri');
      print('📤 Headers: $requestHeaders');
      if (body != null) {
        print('📤 Body: ${json.encode(body)}');
      }
    }

    final response = await _client
        .post(
          uri,
          headers: requestHeaders,
          body: body != null ? json.encode(body) : null,
        )
        .timeout(ApiConfig.connectTimeout);

    if (response.statusCode == 401 && requiresAuth && !_isRefreshing) {
      _isRefreshing = true;
      try {
        final refreshed = await _refreshToken();
        _isRefreshing = false;
        if (refreshed) {
          final retryHeaders = await _buildHeaders(requiresAuth: true);
          final retryResponse = await _client
              .post(
                uri,
                headers: retryHeaders,
                body: body != null ? json.encode(body) : null,
              )
              .timeout(ApiConfig.connectTimeout);
          if (retryResponse.statusCode >= 200 &&
              retryResponse.statusCode < 300) {
            if (ApiConfig.enableRequestLogging) {
              print('📥 Status: ${retryResponse.statusCode}');
              print('📥 Bytes received: ${retryResponse.bodyBytes.length}');
            }
            return retryResponse.bodyBytes;
          }
        }
      } catch (_) {
        _isRefreshing = false;
      }
    }

    if (ApiConfig.enableRequestLogging) {
      print('📥 Status: ${response.statusCode}');
      print('📥 Bytes received: ${response.bodyBytes.length}');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.bodyBytes;
    } else {
      if (ApiConfig.enableRequestLogging) {
        print('📥 Error Response Headers: ${response.headers}');
        try {
          print(
            '📥 Error Response Body: ${utf8.decode(response.bodyBytes, allowMalformed: true)}',
          );
        } catch (_) {}
      }
      throw ApiException(
        message: 'Failed to download document (Status: ${response.statusCode})',
        statusCode: response.statusCode,
      );
    }
  }

  /// Generic GET request to retrieve raw bytes (e.g. for downloading files)
  Future<List<int>> getForBytes(
    String endpoint, {
    bool requiresAuth = true,
  }) async {
    final uri = Uri.parse(endpoint);
    final requestHeaders = await _buildHeaders(requiresAuth: requiresAuth);

    if (ApiConfig.enableRequestLogging) {
      print('🚀 GET (Bytes) $uri');
      print('📤 Headers: $requestHeaders');
    }

    final response = await _client
        .get(uri, headers: requestHeaders)
        .timeout(ApiConfig.connectTimeout);

    if (response.statusCode == 401 && requiresAuth && !_isRefreshing) {
      _isRefreshing = true;
      try {
        final refreshed = await _refreshToken();
        _isRefreshing = false;
        if (refreshed) {
          final retryHeaders = await _buildHeaders(requiresAuth: true);
          final retryResponse = await _client
              .get(uri, headers: retryHeaders)
              .timeout(ApiConfig.connectTimeout);
          if (retryResponse.statusCode >= 200 &&
              retryResponse.statusCode < 300) {
            if (ApiConfig.enableRequestLogging) {
              print('📥 Status: ${retryResponse.statusCode}');
              print('📥 Bytes received: ${retryResponse.bodyBytes.length}');
            }
            return retryResponse.bodyBytes;
          }
        }
      } catch (_) {
        _isRefreshing = false;
      }
    }

    if (ApiConfig.enableRequestLogging) {
      print('📥 Status: ${response.statusCode}');
      print('📥 Bytes received: ${response.bodyBytes.length}');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.bodyBytes;
    } else {
      if (ApiConfig.enableRequestLogging) {
        print('📥 Error Response Headers: ${response.headers}');
        try {
          print(
            '📥 Error Response Body: ${utf8.decode(response.bodyBytes, allowMalformed: true)}',
          );
        } catch (_) {}
      }
      throw ApiException(
        message: 'Failed to download document (Status: ${response.statusCode})',
        statusCode: response.statusCode,
      );
    }
  }

  /// POST request with multipart/form-data support for file uploads
  ///
  /// [fields] - Map of form fields (String keys and values)
  /// [files] - Map of file fields where key is the field name and value is File object
  /// [fileFieldName] - Optional field name for single file upload (if files map is not used)
  /// [file] - Optional single File object (if fileFieldName is provided)
  Future<ApiResponse<T>> postMultipart<T>(
    String endpoint, {
    Map<String, String>? fields,
    Map<String, File>? files,
    String? fileFieldName,
    File? file,
    T Function(dynamic)? fromJson,
    bool requiresAuth = true,
    Map<String, String>? additionalHeaders,
  }) async {
    return _performRequest(() async {
      final uri = Uri.parse(endpoint);
      final request = http.MultipartRequest('POST', uri);

      // Build headers (without Content-Type, as multipart sets it automatically)
      final headers = await _buildHeaders(
        additionalHeaders: additionalHeaders,
        requiresAuth: requiresAuth,
        isMultipart: true,
      );
      request.headers.addAll(headers);

      // Add form fields
      if (fields != null) {
        request.fields.addAll(fields);
      }

      // Add files
      if (files != null) {
        for (final entry in files.entries) {
          final fileField = entry.key;
          final fileToUpload = entry.value;

          if (await fileToUpload.exists()) {
            final fileStream = http.ByteStream(fileToUpload.openRead());
            final fileLength = await fileToUpload.length();
            final fileName = fileToUpload.path.split('/').last;
            final contentType = _getContentType(fileName);

            final multipartFile = http.MultipartFile(
              fileField,
              fileStream,
              fileLength,
              filename: fileName,
              contentType: contentType,
            );
            request.files.add(multipartFile);
          }
        }
      }

      // Handle single file upload (legacy support)
      if (fileFieldName != null && file != null) {
        if (await file.exists()) {
          final fileStream = http.ByteStream(file.openRead());
          final fileLength = await file.length();
          final fileName = file.path.split('/').last;
          final contentType = _getContentType(fileName);

          final multipartFile = http.MultipartFile(
            fileFieldName,
            fileStream,
            fileLength,
            filename: fileName,
            contentType: contentType,
          );
          request.files.add(multipartFile);
        }
      }

      if (ApiConfig.enableRequestLogging) {
        print('🚀 POST (Multipart) $uri');
        print('📤 Headers: ${request.headers}');
        print('📤 Fields: ${request.fields}');
        print('📤 Files: ${request.files.map((f) => f.filename).join(", ")}');
        _printCurlCommand(
          method: 'POST',
          uri: uri,
          headers: request.headers,
          fields: request.fields,
          files: request.files,
        );
      }

      final streamedResponse = await _client
          .send(request)
          .timeout(ApiConfig.connectTimeout);

      final response = await http.Response.fromStream(streamedResponse);

      if (ApiConfig.enableRequestLogging) {
        print('📥 Status: ${response.statusCode}');
        print('📥 Body: ${response.body}');
      }

      return response;
    }, fromJson);
  }

  /// Get content type based on file extension
  MediaType _getContentType(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return MediaType('image', 'jpeg');
      case 'png':
        return MediaType('image', 'png');
      case 'gif':
        return MediaType('image', 'gif');
      case 'pdf':
        return MediaType('application', 'pdf');
      case 'webp':
        return MediaType('image', 'webp');
      case 'xlsx':
        return MediaType(
          'application',
          'vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        );

      case 'xls':
        return MediaType('application', 'vnd.ms-excel');
      default:
        return MediaType('application', 'octet-stream');
    }
  }

  /// Print a request as a cURL command for debugging (e.g. Postman)
  void _printCurlCommand({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    dynamic body,
    Map<String, String>? fields,
    List<http.MultipartFile>? files,
  }) {
    final curl = StringBuffer();
    final cleanUrl = uri.toString().replaceAll('%3A', ':').replaceAll('%3a', ':');
    curl.write("curl --location --request $method '$cleanUrl'");

    headers.forEach((key, value) {
      final escapedValue = value.replaceAll("'", "'\\''");
      curl.write(" \\\n  --header '$key: $escapedValue'");
    });

    if (method != 'GET' && method != 'DELETE') {
      if (fields != null || files != null) {
        if (fields != null) {
          fields.forEach((key, value) {
            final escapedValue = value.replaceAll("'", "'\\''");
            curl.write(" \\\n  --form '$key=\"$escapedValue\"'");
          });
        }
        if (files != null) {
          for (final file in files) {
            curl.write(
              " \\\n  --form '${file.field}=@\"/path/to/${file.filename}\"'",
            );
          }
        }
      } else if (body != null) {
        final String bodyString;
        if (body is Map || body is List) {
          bodyString = json.encode(body);
        } else {
          bodyString = body.toString();
        }
        final escapedBody = bodyString.replaceAll("'", "'\\''");
        curl.write(" \\\n  --data-raw '$escapedBody'");
      }
    } else if (body != null) {
      final String bodyString;
      if (body is Map || body is List) {
        bodyString = json.encode(body);
      } else {
        bodyString = body.toString();
      }
      final escapedBody = bodyString.replaceAll("'", "'\\''");
      curl.write(" \\\n  --data-raw '$escapedBody'");
    }
    print('\n📌 cURL COMMAND:');
    final curlString = curl.toString();
    const int chunkSize = 800;
    for (int i = 0; i < curlString.length; i += chunkSize) {
      final int end = (i + chunkSize < curlString.length)
          ? i + chunkSize
          : curlString.length;
      print(curlString.substring(i, end));
    }
    print('');
  }

  /// Generic PUT request
  Future<ApiResponse<T>> put<T>(
    String endpoint, {
    Map<String, dynamic>? body,
    T Function(dynamic)? fromJson,
    bool requiresAuth = true,
    Map<String, String>? headers,
  }) async {
    return _performRequest(() async {
      final uri = Uri.parse(endpoint);
      final requestHeaders = await _buildHeaders(
        additionalHeaders: headers,
        requiresAuth: requiresAuth,
      );

      if (ApiConfig.enableRequestLogging) {
        print('🚀 PUT $uri');
        print('📤 Headers: $requestHeaders');
        if (body != null) {
          print('📤 Body: ${json.encode(body)}');
        }
        _printCurlCommand(
          method: 'PUT',
          uri: uri,
          headers: requestHeaders,
          body: body,
        );
      }

      final response = await _client
          .put(
            uri,
            headers: requestHeaders,
            body: body != null ? json.encode(body) : null,
          )
          .timeout(ApiConfig.connectTimeout);

      if (ApiConfig.enableRequestLogging) {
        print('📥 Status: ${response.statusCode}');
        print('📥 Body: ${response.body}');
      }

      return response;
    }, fromJson);
  }

  /// Generic DELETE request
  Future<ApiResponse<T>> delete<T>(
    String endpoint, {
    Map<String, dynamic>? body,
    T Function(dynamic)? fromJson,
    bool requiresAuth = true,
    Map<String, String>? headers,
  }) async {
    return _performRequest(() async {
      final uri = Uri.parse(endpoint);
      final requestHeaders = await _buildHeaders(
        additionalHeaders: headers,
        requiresAuth: requiresAuth,
      );

      if (ApiConfig.enableRequestLogging) {
        print('🚀 DELETE $uri');
        print('📤 Headers: $requestHeaders');
        if (body != null) {
          print('📤 Body: ${json.encode(body)}');
        }
        _printCurlCommand(
          method: 'DELETE',
          uri: uri,
          headers: requestHeaders,
          body: body,
        );
      }

      final request = http.Request('DELETE', uri);
      request.headers.addAll(requestHeaders);

      if (body != null) {
        request.body = json.encode(body);
      }

      final streamedResponse = await _client
          .send(request)
          .timeout(ApiConfig.connectTimeout);

      final response = await http.Response.fromStream(streamedResponse);

      if (ApiConfig.enableRequestLogging) {
        print('📥 Status: ${response.statusCode}');
        print('📥 Body: ${response.body}');
      }

      return response;
    }, fromJson);
  }

  /// Dispose resources
  void dispose() {
    _client.close();
    _authStatusController.close();
  }
}
