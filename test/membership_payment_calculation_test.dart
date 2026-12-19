import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/auth/models/sign_in_response.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/auth/screens/membership_plans/common_membership_plan.dart';
import 'package:smart_sports/auth/screens/payment/payment_method_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return MockHttpClient();
  }
}

class MockHttpClient implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  bool autoUncompress = true;
  @override
  Duration? connectionTimeout;
  @override
  Duration idleTimeout = const Duration(seconds: 15);
  @override
  int? maxConnectionsPerHost;
  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> get(String host, int port, String path) async =>
      MockHttpClientRequest(url: path);
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => MockHttpClientRequest(url: url.toString());
  @override
  Future<HttpClientRequest> post(String host, int port, String path) async =>
      MockHttpClientRequest(url: path);
  @override
  Future<HttpClientRequest> postUrl(Uri url) async => MockHttpClientRequest(url: url.toString());
  @override
  Future<HttpClientRequest> put(String host, int port, String path) async =>
      MockHttpClientRequest(url: path);
  @override
  Future<HttpClientRequest> putUrl(Uri url) async => MockHttpClientRequest(url: url.toString());
  @override
  Future<HttpClientRequest> delete(String host, int port, String path) async =>
      MockHttpClientRequest(url: path);
  @override
  Future<HttpClientRequest> deleteUrl(Uri url) async => MockHttpClientRequest(url: url.toString());
  @override
  Future<HttpClientRequest> head(String host, int port, String path) async =>
      MockHttpClientRequest(url: path);
  @override
  Future<HttpClientRequest> headUrl(Uri url) async => MockHttpClientRequest(url: url.toString());
  @override
  Future<HttpClientRequest> patch(String host, int port, String path) async =>
      MockHttpClientRequest(url: path);
  @override
  Future<HttpClientRequest> patchUrl(Uri url) async => MockHttpClientRequest(url: url.toString());
  @override
  Future<HttpClientRequest> open(
    String method,
    String host,
    int port,
    String path,
  ) async => MockHttpClientRequest(url: path);
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      MockHttpClientRequest(url: url.toString());

  @override
  void addCredentials(
    Uri url,
    String realm,
    HttpClientCredentials credentials,
  ) {}
  @override
  void addProxyCredentials(
    String host,
    int port,
    String realm,
    HttpClientCredentials credentials,
  ) {}
  @override
  set findProxy(String Function(Uri url)? f) {}
  @override
  set authenticate(
    Future<bool> Function(Uri url, String scheme, String? realm)? f,
  ) {}
  @override
  set authenticateProxy(
    Future<bool> Function(String host, int port, String scheme, String? realm)?
    f,
  ) {}
  @override
  set badCertificateCallback(
    bool Function(X509Certificate cert, String host, int port)? callback,
  ) {}
  @override
  void close({bool force = false}) {}
}

class MockHttpClientRequest implements HttpClientRequest {
  final String url;
  MockHttpClientRequest({required this.url});

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Encoding encoding = utf8;
  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 5;
  @override
  bool persistentConnection = true;

  @override
  HttpHeaders get headers => MockHttpHeaders();

  @override
  Future<HttpClientResponse> get done => Future.value(MockHttpClientResponse(url: url));

  @override
  void add(List<int> data) {}
  @override
  void write(Object? obj) {}
  @override
  void writeAll(Iterable objects, [String separator = ""]) {}
  @override
  void writeCharCode(int charCode) {}
  @override
  void writeln([Object? obj = ""]) {}
  @override
  Future addStream(Stream<List<int>> stream) async {}
  @override
  Future<HttpClientResponse> close() async => MockHttpClientResponse(url: url);
  @override
  void abort([Object? exception, StackTrace? stackTrace]) {}
  @override
  HttpConnectionInfo? get connectionInfo => null;
  @override
  List<Cookie> get cookies => [];
  @override
  String get method => 'GET';
  @override
  Uri get uri => Uri.parse('http://localhost');
  @override
  bool get bufferOutput => true;
  @override
  set bufferOutput(bool value) {}
}

class MockHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  final String url;
  MockHttpClientResponse({required this.url});

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  int get statusCode => 200;
  @override
  String get reasonPhrase => 'OK';
  
  String get _responseBody {
    if (url.contains('paid-services-list')) {
      return jsonEncode({
        "success": true,
        "message": "Success",
        "data": [
          {
            "id": 101,
            "user_role": "merchandizer",
            "icon_name": "multiple_users",
            "name": "Multiple Users Service",
            "name_slug": "multiple_users",
            "sequence_no": 1,
            "service_type": "paid",
            "description_1": "Allows adding additional users",
            "description_2": "USD 50 per user",
            "amount": "50.00",
            "is_active": 1,
            "is_deleted": 0,
            "created_at": "2026-08-30T00:00:00Z",
            "updated_at": "2026-08-30T00:00:00Z"
          },
          {
            "id": 102,
            "user_role": "merchandizer",
            "icon_name": "branches",
            "name": "Multiple Branches Service",
            "name_slug": "branches",
            "sequence_no": 2,
            "service_type": "paid",
            "description_1": "Allows adding multiple branches",
            "description_2": "USD 50 per branch",
            "amount": "50.00",
            "is_active": 1,
            "is_deleted": 0,
            "created_at": "2026-08-30T00:00:00Z",
            "updated_at": "2026-08-30T00:00:00Z"
          }
        ]
      });
    } else if (url.contains('profile/branches')) {
      return jsonEncode({
        "success": true,
        "message": "Success",
        "branches": [
          {
            "id": 201,
            "name": "Central Branch",
            "merchandizer_branch_name": "Central Branch"
          },
          {
            "id": 202,
            "name": "North Branch",
            "merchandizer_branch_name": "North Branch"
          }
        ]
      });
    } else if (url.contains('signup-getAllClubList')) {
      return jsonEncode({
        "success": true,
        "message": "Success",
        "data": [
          {
            "id": 301,
            "club_name": "Club Alpha",
            "is_active": 1,
            "is_deleted": 0
          }
        ]
      });
    } else if (url.contains('signup-chooseMembershipType')) {
      return jsonEncode({
        "success": true,
        "message": "Membership type updated"
      });
    } else if (url.contains('site-setting')) {
      return jsonEncode({
        "success": true,
        "message": "Site settings",
        "data": {
          "currency": "USD",
          "currency_symbol": "\$",
          "tax": 10.0,
          "discount": 20.0,
          "referral_discount": 130.0,
          "stripe_status": 1,
          "paypal_status": 1
        }
      });
    } else if (url.contains('save-optional-paid-services')) {
      return jsonEncode({
        "success": true,
        "message": "Services saved successfully",
        "data": {
          "subscription_id": "sub_test123"
        }
      });
    }
    return jsonEncode({"success": true, "message": "Default mock response"});
  }

  @override
  int get contentLength => utf8.encode(_responseBody).length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  HttpHeaders get headers => MockHttpHeaders();

  @override
  List<Cookie> get cookies => [];

  @override
  bool get isRedirect => false;

  @override
  Future<HttpClientResponse> redirect([
    String? method,
    Uri? url,
    bool? followRedirects,
  ]) async => this;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    final bytes = utf8.encode(_responseBody);
    return Stream<List<int>>.fromIterable([bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  Future<Socket> detachSocket() async => throw UnimplementedError();

  @override
  bool get persistentConnection => true;
}

class MockHttpHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  List<String>? operator [](String name) => [];
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void remove(String name, Object value) {}
  @override
  void removeAll(String name) {}
  @override
  void forEach(void Function(String name, List<String> values) f) {}
  @override
  void noFolding(String name) {}
  @override
  set date(DateTime? _date) {}
  @override
  DateTime? get date => null;
  @override
  set expires(DateTime? _expires) {}
  @override
  DateTime? get expires => null;
  @override
  set ifModifiedSince(DateTime? _ifModifiedSince) {}
  @override
  DateTime? get ifModifiedSince => null;
  @override
  set host(String? _host) {}
  @override
  String? get host => null;
  @override
  set port(int? _port) {}
  @override
  int? get port => null;
  @override
  set contentType(ContentType? _contentType) {}
  @override
  ContentType? get contentType => null;
  @override
  set contentLength(int _contentLength) {}
  @override
  int get contentLength => 0;
  @override
  set chunkedTransferEncoding(bool _chunkedTransferEncoding) {}
  @override
  bool get chunkedTransferEncoding => false;
  @override
  set persistentConnection(bool _persistentConnection) {}
  @override
  bool get persistentConnection => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
    HttpOverrides.global = MockHttpOverrides();
  });

  Widget createWidgetUnderTest() {
    return const ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: CommonMembershipPlan(
            role: 'merchandiser',
          ),
        ),
      ),
    );
  }

  group('Membership Payment Calculation Widget Tests', () {
    testWidgets(
      'Verify price calculation updates dynamically with selection and user count inputs',
      (WidgetTester tester) async {
        // 1. Pump the widget
        await tester.pumpWidget(createWidgetUnderTest());
        
        // Pump frames for async data fetching (_fetchPaidServices, _fetchClubs, _updateMembershipType) to finish
        for (int i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.pumpAndSettle();

        // 2. Privilege Membership is selected by default for all roles
        final privilegeBtnFinder = find.text('PRIVILEGE MEMBERSHIP');
        expect(privilegeBtnFinder, findsOneWidget);

        // 3. Verify paid services list is visible
        expect(find.text('Multiple Users Service'), findsOneWidget);
        expect(find.text('Multiple Branches Service'), findsOneWidget);

        // Verify total pricing container shows up
        expect(find.text('NET TOTAL AMOUNT TO PAY:'), findsOneWidget);
        expect(find.text('TOTAL AMOUNT INCLUDING TAX:'), findsOneWidget);

        // 4. Verify initial calculations (0 services selected)
        // Note: net total should be 0, discount 20, referral 130.
        // grand total should be (0 - 150).clamp(0) = 0.
        // final amount should be 0.
        expect(find.text('USD 0'), findsNWidgets(4)); // NET TOTAL, GRAND TOTAL, TAX, TOTAL INCLUDING TAX

        // 5. Select "Multiple Users Service"
        final userCheckbox = find.byType(Checkbox).first;
        await tester.tap(userCheckbox);
        await tester.pumpAndSettle();

        // Now, 1 "Multiple Users Service" is selected (cost is $50).
        // net total = 50.
        // discount = 20, referral = 130 (total discount 150).
        // grand total = (50 - 150).clamp(0) = 0.
        // final amount should still be 0.
        expect(find.text('USD 50'), findsOneWidget); // NET TOTAL
        expect(find.text('USD 0'), findsNWidgets(3)); // GRAND TOTAL, TAX, TOTAL INCLUDING TAX

        // 6. Enter user count = 5 in the text input field
        final textField = find.byType(TextField);
        expect(textField, findsOneWidget);
        await tester.enterText(textField, '5');
        await tester.pumpAndSettle();

        // Now, 5 user count is selected. Cost = 50 * 5 = 250.
        // net total = 250.
        // discount = 20, referral = 130 (total discount 150).
        // grand total = 250 - 150 = 100.
        // tax = 100 * 0.10 = 10.
        // final amount = 100 + 10 = 110.
        expect(find.text('USD 250'), findsOneWidget); // NET TOTAL
        expect(find.text('USD 100'), findsOneWidget); // GRAND TOTAL
        expect(find.text('USD 10'), findsOneWidget); // TAX
        expect(find.text('USD 110'), findsOneWidget); // TOTAL INCLUDING TAX

        // 7. Verify navigation and amount passed on Submit
        final submitButton = find.text('Submit');
        await tester.tap(submitButton);
        await tester.pumpAndSettle();

        // Check if PaymentMethodPage is pushed to stack with the correct amount (110.0)
        final paymentPageFinder = find.byType(PaymentMethodPage);
        expect(paymentPageFinder, findsOneWidget);

        final PaymentMethodPage paymentPage = tester.widget(paymentPageFinder);
        expect(paymentPage.amount, equals(110.0));
      },
    );
  });
}
