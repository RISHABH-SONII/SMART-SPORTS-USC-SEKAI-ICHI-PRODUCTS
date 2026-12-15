import 'dart:async';
import 'package:meta/meta.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';

import '../models/booking_checkout_details_response_model.dart';
import '../models/booking_model.dart';
import '../models/calendar_response_model.dart';
import '../models/full_slots_response_model.dart';
import '../models/player_list_response_model.dart';
import '../models/schedule_response_model.dart';
import '../repository/booking_repository.dart';

/// Booking repository provider
final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  return BookingRepository();
});

/// Bookings list provider - Fetches all bookings
final bookingsProvider =
    FutureProvider.family<List<BookingModel>, Map<String, String>?>((
      ref,
      filters,
    ) async {
      final repository = ref.watch(bookingRepositoryProvider);
      return await repository.getBookings(filters: filters);
    });

/// Booking details provider - Fetches single booking by ID
final bookingDetailsProvider = FutureProvider.family<BookingModel, String>((
  ref,
  bookingId,
) async {
  final repository = ref.watch(bookingRepositoryProvider);
  return await repository.getBookingDetails(bookingId);
});

/// Single booking checkout/details provider - Calls GET /api/bookings/{id}?show_more_details=1
final bookingCheckoutDetailsProvider = FutureProvider.autoDispose
    .family<BookingCheckoutDetailsResponse, String>((ref, bookingId) async {
      final repository = ref.watch(bookingRepositoryProvider);
      return await repository.getBookingCheckoutDetailsResponse(
        bookingId,
        showMoreDetails: true,
      );
    });

/// Booking history provider
final bookingHistoryProvider =
    FutureProvider.family<List<BookingModel>, Map<String, String>?>((
      ref,
      filters,
    ) async {
      final repository = ref.watch(bookingRepositoryProvider);
      return await repository.getBookingHistory(filters: filters);
    });

/// New Slots provider - Fetches slots with advanced filters
final newSlotsProvider = FutureProvider.autoDispose
    .family<
      ScheduleResponseModel,
      ({
        int sportId,
        int branchId,
        String? date,
        int isMultipleRepeatedSlot,
        String? days,
        String? startDate,
        String? endDate,
        String? startTime,
        String? endTime,
        String? type,
        String? monthType,
        String? fixedDates,
        Map<String, List<String>>? fixedWeeks,
      })
    >((ref, params) async {
      // Cache the API response for 5 minutes to prevent redundant shimmer loading
      final link = ref.keepAlive();
      final timer = Timer(const Duration(minutes: 5), () {
        link.close();
      });
      ref.onDispose(() => timer.cancel());

      final repository = ref.watch(bookingRepositoryProvider);
      final signInResponse = ref.watch(signInResponseProvider);
      final response = await repository.getSlotsNew(
        sportId: params.sportId,
        branchId: params.branchId,
        date: params.date,
        isMultipleRepeatedSlot: params.isMultipleRepeatedSlot,
        days: params.days?.split(','),
        startDate: params.startDate,
        endDate: params.endDate,
        startTime: params.startTime,
        endTime: params.endTime,
        type: params.type,
        monthType: params.monthType,
        fixedDates: params.fixedDates?.split(','),
        fixedWeeks: params.fixedWeeks,
      );

      final hasSpecialDiscounts =
          signInResponse?.isServiceAccessible('special_discounts') ?? false;

      if (!hasSpecialDiscounts) {
        return _stripDiscountsFromSchedule(response);
      }
      return response;
    });

/// Calendar data provider - Fetches calendar availability for single slot bookings
final calendarDataProvider = FutureProvider.autoDispose
    .family<
      CalendarResponseModel,
      ({
        int sportId,
        int branchId,
        String? date,
        String? action,
        int? pageMonth,
      })
    >((ref, params) async {
      final link = ref.keepAlive();
      final timer = Timer(const Duration(minutes: 5), () {
        link.close();
      });
      ref.onDispose(() => timer.cancel());

      final repository = ref.read(bookingRepositoryProvider);
      return await repository.getCalendarData(
        sportId: params.sportId,
        branchId: params.branchId,
        date: params.date,
        action: params.action,
        pageMonth: params.pageMonth,
      );
    });

/// Booking Players provider - Fetches players for a specific booking slot
final bookingPlayersProvider = FutureProvider.autoDispose
    .family<
      PlayerListResponseModel,
      ({int branchId, int sportId, String date, String slotsKey})
    >((ref, params) async {
      final repository = ref.watch(bookingRepositoryProvider);
      return await repository.getBookingPlayers(
        branchId: params.branchId,
        sportId: params.sportId,
        date: params.date,
        slots: params.slotsKey.isEmpty ? [] : params.slotsKey.split(','),
      );
    });

/// Full slots data provider - Fetches full slot data for a court on a date
final fullSlotsDataProvider = FutureProvider.autoDispose
    .family<
      FullSlotsResponseModel,
      ({
        int sportId,
        int branchId,
        String? dates,
        String? weeks,
        String? months,
      })
    >((ref, params) async {
      final link = ref.keepAlive();
      final timer = Timer(const Duration(minutes: 5), () {
        link.close();
      });
      ref.onDispose(() => timer.cancel());

      final repository = ref.read(bookingRepositoryProvider);
      final signInResponse = ref.watch(signInResponseProvider);
      print(
        '=== fullSlotsDataProvider CALLED with params: sportId=${params.sportId}, branchId=${params.branchId}, dates=${params.dates}, weeks=${params.weeks}, months=${params.months} ===',
      );
      final response = await repository.getFullSlotsData(
        sportId: params.sportId,
        branchId: params.branchId,
        dates: params.dates?.split(',').where((s) => s.isNotEmpty).toList(),
        weeks: params.weeks
            ?.split(',')
            .where((s) => s.isNotEmpty)
            .map(int.parse)
            .toList(),
        months: params.months?.split(',').where((s) => s.isNotEmpty).toList(),
      );

      final hasSpecialDiscounts =
          signInResponse?.isServiceAccessible('special_discounts') ?? false;

      if (!hasSpecialDiscounts) {
        return _stripDiscountsFromFullSlots(response);
      }
      return response;
    });

ScheduleResponseModel _stripDiscountsFromSchedule(
  ScheduleResponseModel response,
) {
  final schedules = response.schedules?.map((schedule) {
    final courts = schedule.courts?.map((court) {
      final generalSlots = court.generalSlots?.map((slot) {
        return BookingSlotModel(
          slot: slot.slot,
          status: slot.status,
          price: slot.price,
          discount: 0,
          originalDiscount: slot.discount,
          discountedPrice: slot.price,
          coaches: slot.coaches,
        );
      }).toList();

      final privilegeSlots = court.privilegeSlots?.map((slot) {
        return BookingSlotModel(
          slot: slot.slot,
          status: slot.status,
          price: slot.price,
          discount: 0,
          originalDiscount: slot.discount,
          discountedPrice: slot.price,
          coaches: slot.coaches,
        );
      }).toList();

      return CourtModel(
        id: court.id,
        userId: court.userId,
        scheduleId: court.scheduleId,
        courtNo: court.courtNo,
        isRepeatScheduleForOtherCourts: court.isRepeatScheduleForOtherCourts,
        isScheduleSame: court.isScheduleSame,
        courtName: court.courtName,
        courtImg: court.courtImg,
        sportsType: court.sportsType,
        discount: 0,
        breakAfterEachBooking: court.breakAfterEachBooking,
        maxPlayers: court.maxPlayers,
        maxTeams: court.maxTeams,
        scheduleStatus: court.scheduleStatus,
        fromDatetime: court.fromDatetime,
        toDatetime: court.toDatetime,
        shutdownFromDatetime: court.shutdownFromDatetime,
        shutdownToDatetime: court.shutdownToDatetime,
        note: court.note,
        courtEndDate: court.courtEndDate,
        isActivated: court.isActivated,
        isDeleted: court.isDeleted,
        createdAt: court.createdAt,
        updatedAt: court.updatedAt,
        generalSlots: generalSlots,
        privilegeSlots: privilegeSlots,
        slots: court.slots,
      );
    }).toList();

    return ScheduleModel(
      id: schedule.id,
      userId: schedule.userId,
      role: schedule.role,
      branchId: schedule.branchId,
      sportId: schedule.sportId,
      guestSeating: schedule.guestSeating,
      capacity: schedule.capacity,
      isActivated: schedule.isActivated,
      isDeleted: schedule.isDeleted,
      createdAt: schedule.createdAt,
      updatedAt: schedule.updatedAt,
      branch: schedule.branch,
      courts: courts,
    );
  }).toList();

  final general = response.general != null
      ? SlotGroupResponseModel(
          available: response.general?.available?.map((group) {
            return SlotGroupModel(
              startDate: group.startDate,
              endDate: group.endDate,
              slots: group.slots?.map((slot) {
                return SlotAmountApiModel(
                  courtId: slot.courtId,
                  noSlots: slot.noSlots,
                  perSlotAmt: slot.perSlotAmt,
                  totalAmt: slot.perSlotAmt != null && slot.noSlots != null
                      ? slot.perSlotAmt! * slot.noSlots!
                      : slot.totalAmt,
                );
              }).toList(),
            );
          }).toList(),
          waiting: response.general?.waiting?.map((group) {
            return SlotGroupModel(
              startDate: group.startDate,
              endDate: group.endDate,
              slots: group.slots?.map((slot) {
                return SlotAmountApiModel(
                  courtId: slot.courtId,
                  noSlots: slot.noSlots,
                  perSlotAmt: slot.perSlotAmt,
                  totalAmt: slot.perSlotAmt != null && slot.noSlots != null
                      ? slot.perSlotAmt! * slot.noSlots!
                      : slot.totalAmt,
                );
              }).toList(),
            );
          }).toList(),
        )
      : null;

  final privilege = response.privilege != null
      ? SlotGroupResponseModel(
          available: response.privilege?.available?.map((group) {
            return SlotGroupModel(
              startDate: group.startDate,
              endDate: group.endDate,
              slots: group.slots?.map((slot) {
                return SlotAmountApiModel(
                  courtId: slot.courtId,
                  noSlots: slot.noSlots,
                  perSlotAmt: slot.perSlotAmt,
                  totalAmt: slot.perSlotAmt != null && slot.noSlots != null
                      ? slot.perSlotAmt! * slot.noSlots!
                      : slot.totalAmt,
                );
              }).toList(),
            );
          }).toList(),
          waiting: response.privilege?.waiting?.map((group) {
            return SlotGroupModel(
              startDate: group.startDate,
              endDate: group.endDate,
              slots: group.slots?.map((slot) {
                return SlotAmountApiModel(
                  courtId: slot.courtId,
                  noSlots: slot.noSlots,
                  perSlotAmt: slot.perSlotAmt,
                  totalAmt: slot.perSlotAmt != null && slot.noSlots != null
                      ? slot.perSlotAmt! * slot.noSlots!
                      : slot.totalAmt,
                );
              }).toList(),
            );
          }).toList(),
        )
      : null;

  return ScheduleResponseModel(
    success: response.success,
    date: response.date,
    schedules: schedules,
    general: general,
    privilege: privilege,
    isMultipleRepeatedSlot: response.isMultipleRepeatedSlot,
  );
}

@visibleForTesting
ScheduleResponseModel stripDiscountsFromScheduleForTesting(
  ScheduleResponseModel response,
) => _stripDiscountsFromSchedule(response);

FullSlotsResponseModel _stripDiscountsFromFullSlots(
  FullSlotsResponseModel response,
) {
  final fullSlots = response.fullSlots?.map((courtSlots) {
    List<FullSlotsCategoryModel>? mapCategoryList(
      List<FullSlotsCategoryModel>? list,
    ) {
      return list?.map((category) {
        final days = category.days?.map((d) {
          return FullSlotsCategoryModel(
            date: d.date,
            day: d.day,
            weekNo: d.weekNo,
            weekStart: d.weekStart,
            weekEnd: d.weekEnd,
            month: d.month,
            monthYear: d.monthYear,
            monthStart: d.monthStart,
            monthEnd: d.monthEnd,
            courtId: d.courtId,
            courtNo: d.courtNo,
            noOfSlots: d.noOfSlots,
            availableNoOfSlots: d.availableNoOfSlots,
            bookedNoOfSlots: d.bookedNoOfSlots,
            waitingNoOfSlots: d.waitingNoOfSlots,
            status: d.status,
            statusText: d.statusText,
            colorCode: d.colorCode,
            percentageAvailability: d.percentageAvailability,
            billingType: d.billingType,
            price: d.price,
            discount: 0,
            originalDiscount: d.discount,
            slots: d.slots,
            coaches: d.coaches,
            days: d.days,
          );
        }).toList();

        return FullSlotsCategoryModel(
          date: category.date,
          day: category.day,
          weekNo: category.weekNo,
          weekStart: category.weekStart,
          weekEnd: category.weekEnd,
          month: category.month,
          monthYear: category.monthYear,
          monthStart: category.monthStart,
          monthEnd: category.monthEnd,
          courtId: category.courtId,
          courtNo: category.courtNo,
          noOfSlots: category.noOfSlots,
          availableNoOfSlots: category.availableNoOfSlots,
          bookedNoOfSlots: category.bookedNoOfSlots,
          waitingNoOfSlots: category.waitingNoOfSlots,
          status: category.status,
          statusText: category.statusText,
          colorCode: category.colorCode,
          percentageAvailability: category.percentageAvailability,
          billingType: category.billingType,
          price: category.price,
          discount: 0,
          originalDiscount: category.discount,
          slots: category.slots,
          coaches: category.coaches,
          days: days,
        );
      }).toList();
    }

    return CourtFullSlotsModel(
      courtId: courtSlots.courtId,
      courtNo: courtSlots.courtNo,
      branchCurrency: courtSlots.branchCurrency,
      fullDay: mapCategoryList(courtSlots.fullDay),
      fullWeek: mapCategoryList(courtSlots.fullWeek),
      fullMonth: mapCategoryList(courtSlots.fullMonth),
    );
  }).toList();

  return FullSlotsResponseModel(
    success: response.success,
    fullSlots: fullSlots,
  );
}
