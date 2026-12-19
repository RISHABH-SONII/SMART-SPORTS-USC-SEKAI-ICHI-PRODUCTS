import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/auth/models/sign_in_response.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/courts/add_court_schedule/widgets/coaches_section.dart';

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
      MockHttpClientRequest();
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => MockHttpClientRequest();
  @override
  Future<HttpClientRequest> post(String host, int port, String path) async =>
      MockHttpClientRequest();
  @override
  Future<HttpClientRequest> postUrl(Uri url) async => MockHttpClientRequest();
  @override
  Future<HttpClientRequest> put(String host, int port, String path) async =>
      MockHttpClientRequest();
  @override
  Future<HttpClientRequest> putUrl(Uri url) async => MockHttpClientRequest();
  @override
  Future<HttpClientRequest> delete(String host, int port, String path) async =>
      MockHttpClientRequest();
  @override
  Future<HttpClientRequest> deleteUrl(Uri url) async => MockHttpClientRequest();
  @override
  Future<HttpClientRequest> head(String host, int port, String path) async =>
      MockHttpClientRequest();
  @override
  Future<HttpClientRequest> headUrl(Uri url) async => MockHttpClientRequest();
  @override
  Future<HttpClientRequest> patch(String host, int port, String path) async =>
      MockHttpClientRequest();
  @override
  Future<HttpClientRequest> patchUrl(Uri url) async => MockHttpClientRequest();
  @override
  Future<HttpClientRequest> open(
    String method,
    String host,
    int port,
    String path,
  ) async => MockHttpClientRequest();
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      MockHttpClientRequest();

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
  Future<HttpClientResponse> get done => Future.value(MockHttpClientResponse());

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
  Future<HttpClientResponse> close() async => MockHttpClientResponse();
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
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  int get statusCode => 200;
  @override
  String get reasonPhrase => 'OK';
  @override
  int get contentLength => kTransparentImage.length;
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
    return Stream<List<int>>.fromIterable([kTransparentImage]).listen(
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

final kTransparentImage = Uint8List.fromList([
  0x47,
  0x49,
  0x46,
  0x38,
  0x39,
  0x61,
  0x01,
  0x00,
  0x01,
  0x00,
  0x80,
  0x00,
  0x00,
  0x00,
  0x00,
  0x00,
  0xFF,
  0xFF,
  0xFF,
  0x21,
  0xF9,
  0x04,
  0x01,
  0x00,
  0x00,
  0x00,
  0x00,
  0x2C,
  0x00,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x01,
  0x00,
  0x00,
  0x02,
  0x02,
  0x44,
  0x01,
  0x00,
  0x3B,
]);

void main() {
  setUpAll(() {
    HttpOverrides.global = MockHttpOverrides();
  });

  SignInUser createDummyUser({required String role}) {
    return SignInUser(
      id: 1,
      firstname: 'Jane',
      lastname: 'Doe',
      email: 'jane@example.com',
      userRole: role,
      isActive: 1,
      isDeleted: 0,
      createdAt: DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    );
  }

  group('CoachesSection Gating Tests', () {
    testWidgets(
      'Case 1: Approved subscription -> Shows ratings/reviews, no upgrade button',
      (WidgetTester tester) async {
        final approvedResponse = SignInResponse(
          accessToken: 'token',
          tokenType: 'Bearer',
          user: createDummyUser(role: 'club'),
          activeMembershipPlan: ActiveMembershipPlan(
            subscribedMembershipPlans: [
              SignInSubscriptionDetail(
                id: 1,
                membershipNameSlug: 'club_coach_ratings',
                itemSubscriptionStatus: 'approved',
              ),
            ],
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              signInResponseProvider.overrideWithValue(approvedResponse),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: CoachesSection(
                    coaches: const [
                      {'coach_id': 1, 'name': 'Riya Mehra', 'is_block': false},
                    ],
                    onChanged: () {},
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // 1. Should show ratings/reviews
        expect(find.text('4.8'), findsOneWidget);
        expect(find.text('36 Reviews'), findsOneWidget);

        // 2. Should NOT show upgrade button in header
        expect(
          find.text('Upgrade To Unlock Coach Ratings And Reviews'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Case 2: Active trial + free plan details -> Shows ratings/reviews, shows upgrade button',
      (WidgetTester tester) async {
        final activeTrialResponse = SignInResponse(
          accessToken: 'token',
          tokenType: 'Bearer',
          user: createDummyUser(role: 'club'),
          freeTrial: FreeTrial(
            isActive: true,
            remainingDays: 10,
            endDate: DateTime.now()
                .add(const Duration(days: 10))
                .toIso8601String(),
            hasUsedTrial: false,
          ),
          membershipPlanDetailsAsPerUserRole: [
            MembershipPlanDetails(
              id: 1,
              nameSlug: 'club_coach_ratings',
              serviceType: 'free',
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              signInResponseProvider.overrideWithValue(activeTrialResponse),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: CoachesSection(
                    coaches: const [
                      {'coach_id': 1, 'name': 'Riya Mehra', 'is_block': false},
                    ],
                    onChanged: () {},
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // 1. Should show ratings/reviews
        expect(find.text('4.8'), findsOneWidget);
        expect(find.text('36 Reviews'), findsOneWidget);

        // 2. Should show upgrade button in header
        expect(
          find.text('Upgrade To Unlock Coach Ratings And Reviews'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Case 3: Expired trial + free plan details -> Hides ratings/reviews (shows upgrade text), no upgrade button in header',
      (WidgetTester tester) async {
        final expiredTrialResponse = SignInResponse(
          accessToken: 'token',
          tokenType: 'Bearer',
          user: createDummyUser(role: 'club'),
          freeTrial: FreeTrial(
            isActive: false,
            remainingDays: 0,
            endDate: DateTime.now()
                .subtract(const Duration(days: 1))
                .toIso8601String(),
            hasUsedTrial: true,
          ),
          membershipPlanDetailsAsPerUserRole: [
            MembershipPlanDetails(
              id: 1,
              nameSlug: 'club_coach_ratings',
              serviceType: 'free',
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              signInResponseProvider.overrideWithValue(expiredTrialResponse),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: CoachesSection(
                    coaches: const [
                      {'coach_id': 1, 'name': 'Riya Mehra', 'is_block': false},
                    ],
                    onChanged: () {},
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // 1. Should NOT show ratings/reviews
        expect(find.text('4.8'), findsNothing);
        expect(find.text('36 Reviews'), findsNothing);
        expect(find.text('Upgrade to view ratings & reviews'), findsOneWidget);

        // 2. Should NOT show upgrade button in header
        expect(
          find.text('Upgrade To Unlock Coach Ratings And Reviews'),
          findsNothing,
        );
      },
    );
  });
}
