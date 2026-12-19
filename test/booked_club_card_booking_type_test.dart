import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/bookings/models/booking_model.dart';
import 'package:smart_sports/bookings/widgets/booked_club_card.dart';
import 'package:smart_sports/bookings/widgets/sub_widgets/archived_club_card.dart';
import 'package:smart_sports/bookings/widgets/selected_club_booking_card.dart';

class MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => MockHttpClient();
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
  Future<HttpClientRequest> get(String host, int port, String path) async => MockHttpClientRequest();
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => MockHttpClientRequest();
  @override
  Future<HttpClientRequest> postUrl(Uri url) async => MockHttpClientRequest();
  @override
  void close({bool force = false}) {}
}

class MockHttpClientRequest implements HttpClientRequest {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  HttpHeaders get headers => MockHttpHeaders();
  @override
  Future<HttpClientResponse> close() async => MockHttpClientResponse();
}

class MockHttpHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
}

class MockHttpClientResponse extends Stream<List<int>> implements HttpClientResponse {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  int get statusCode => 200;
  @override
  String get reasonPhrase => 'OK';
  @override
  int get contentLength => _transparentGif.length;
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
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_transparentGif]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

final _transparentGif = Uint8List.fromList([
  0x47, 0x49, 0x46, 0x38, 0x39, 0x61, 0x01, 0x00, 0x01, 0x00,
  0x80, 0x00, 0x00, 0x00, 0x00, 0x00, 0xFF, 0xFF, 0xFF, 0x21,
  0xF9, 0x04, 0x01, 0x00, 0x00, 0x00, 0x00, 0x2C, 0x00, 0x00,
  0x00, 0x00, 0x01, 0x00, 0x01, 0x00, 0x00, 0x02, 0x02, 0x44,
  0x01, 0x00, 0x3B,
]);

void main() {
  setUpAll(() {
    HttpOverrides.global = MockHttpOverrides();
  });
  Widget buildTestableWidget(Widget child) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (context, _) => MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: child),
        ),
      ),
    );
  }

  BookingModel createMockBooking({
    required int id,
    String? bookingType,
  }) {
    return BookingModel(
      bookingId: id,
      clubRating: 4.5,
      bookingAs: 'Owner',
      requestStatus: BookingRequestStatus.confirmed,
      bookingType: bookingType,
      cancelledAt: null,
      club: ClubInfo(
        id: 1,
        name: 'Montreal Club',
        rating: 4.5,
        ratingSummary: RatingSummary(averageRating: 4.5, totalReviews: 10),
        address: ClubAddress(
          line1: null,
          line2: null,
          city: 'Montreal',
          state: 'QC',
          zip: null,
        ),
      ),
      sportType: SportTypeInfo(id: 31, name: 'Football'),
      coachCount: 0,
      coaches: [],
      playerCount: 1,
      players: [PlayerInfo(name: 'Player 1')],
      reservedBy: ReservedByInfo(
        id: 10,
        name: 'John Doe',
        companyName: null,
        email: 'john@example.com',
      ),
      bookingSchedule: [
        BookingSchedule(
          slotId: 100,
          courtId: 200,
          courtNo: '1',
          slotDate: '2026-10-30',
          booked: SlotInfo(count: 2, slots: ['0700_0730', '0730_0800']),
          waiting: SlotInfo(count: 0, slots: []),
        ),
      ],
    );
  }
  SelectedClubCardData createMockClubData() {
    return const SelectedClubCardData(
      clubName: 'Montreal Club',
      location: 'Montreal, QC',
      isFavorite: false,
      branches: 1,
      courts: 2,
      discount: '10%',
      sportsNames: ['Football'],
    );
  }

  group('BookedClubCard Booking Type Display Tests', () {
    testWidgets('displays explicit bookingType formatted on BookedClubCard',
        (WidgetTester tester) async {
      final club = createMockClubData();
      final booking = createMockBooking(id: 422, bookingType: 'full_slot');

      await tester.pumpWidget(
        buildTestableWidget(
          BookedClubCard(
            club: club,
            booking: booking,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Booking Type'), findsNothing);
      expect(find.text('Booking Schedule'), findsOneWidget);
      expect(find.text('Full Slot'), findsOneWidget);
    });

    testWidgets('does not display booking type pill when bookingType is null',
        (WidgetTester tester) async {
      final club = createMockClubData();

      final booking = createMockBooking(id: 10, bookingType: null);
      await tester.pumpWidget(buildTestableWidget(BookedClubCard(club: club, booking: booking)));
      await tester.pumpAndSettle();

      expect(find.text('Booking Schedule'), findsOneWidget);
      expect(find.text('Full Slot'), findsNothing);
      expect(find.text('Individual Slot'), findsNothing);
      expect(find.text('Everyday'), findsNothing);
      expect(find.text('Everyweek'), findsNothing);
      expect(find.text('Everymonth'), findsNothing);
    });

    testWidgets('displays booking type pill when real API booking_type is present',
        (WidgetTester tester) async {
      final club = createMockClubData();

      // Test with everyday
      final booking1 = createMockBooking(id: 11, bookingType: 'everyday');
      await tester.pumpWidget(buildTestableWidget(BookedClubCard(club: club, booking: booking1)));
      await tester.pumpAndSettle();
      expect(find.text('Everyday'), findsOneWidget);

      // Test with single_slot
      final booking2 = createMockBooking(id: 12, bookingType: 'single_slot');
      await tester.pumpWidget(buildTestableWidget(BookedClubCard(club: club, booking: booking2)));
      await tester.pumpAndSettle();
      expect(find.text('Individual Slot'), findsOneWidget);
    });

    testWidgets('displays Booking Type pill on ArchivedClubCard in front of Booking Schedule',
        (WidgetTester tester) async {
      final clubData = createMockClubData();
      final booking = createMockBooking(id: 12, bookingType: 'everyday');

      await tester.pumpWidget(
        buildTestableWidget(
          ArchivedClubCard(
            club: clubData,
            booking: booking,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Booking Type'), findsNothing);
      expect(find.text('Booking Schedule'), findsOneWidget);
      expect(find.text('Everyday'), findsOneWidget);
    });
  });
}
