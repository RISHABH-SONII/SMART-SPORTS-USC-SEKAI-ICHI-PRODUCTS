import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../core/constants/api_endpoints.dart';
import '../../core/network/network_client.dart';
import '../../core/services/storage_service.dart';

class ReservationTimerItem {
  final Map<String, dynamic> payload;
  final Timer timer;
  final DateTime startTime;

  ReservationTimerItem({
    required this.payload,
    required this.timer,
    required this.startTime,
  });
}

class ReservationTimerManager {
  // Singleton instance
  static final ReservationTimerManager _instance = ReservationTimerManager._internal();

  factory ReservationTimerManager() => _instance;

  ReservationTimerManager._internal();

  final List<ReservationTimerItem> _activeReservations = [];
  final List<Map<String, dynamic>> _completedReservations = [];
  static const String _pendingReservationsStorageKey = 'pending_active_slot_reservations';

  /// Marks a reservation as completed/paid so that it won't be deleted when popped/released.
  void markAsCompleted(Map<String, dynamic> payload) {
    debugPrint('=== [ReservationTimerManager] Marking reservation as completed ===');
    _completedReservations.add(payload);
    cancelReservation(payload);
    _clearPersistedReservation(payload);
  }

  /// Registers a new slot reservation and starts its timer (defaults to 5 minutes).
  void registerReservation(
    Map<String, dynamic> payload, [
    Duration duration = const Duration(minutes: 5),
  ]) {
    debugPrint('=== [ReservationTimerManager] Registering slot reservation ===');
    debugPrint('Payload: $payload');

    final startTime = DateTime.now();
    final timer = Timer(duration, () {
      _handleTimerExpiry(payload);
    });

    final item = ReservationTimerItem(
      payload: payload,
      timer: timer,
      startTime: startTime,
    );

    _activeReservations.add(item);
    debugPrint(
      '=== [ReservationTimerManager] Timer started for reservation. Active timers count: ${_activeReservations.length} ===',
    );
    _persistActiveReservations();
  }

  /// Cancels the timer for a specific reservation that has been paid/completed.
  void cancelReservation(Map<String, dynamic> paidPayload) {
    debugPrint(
      '=== [ReservationTimerManager] Attempting to cancel timer for paid reservation ===',
    );

    int foundIndex = -1;
    for (int i = 0; i < _activeReservations.length; i++) {
      if (_isPayloadMatch(_activeReservations[i].payload, paidPayload)) {
        foundIndex = i;
        break;
      }
    }

    if (foundIndex != -1) {
      final item = _activeReservations.removeAt(foundIndex);
      item.timer.cancel();
      debugPrint(
        '=== [ReservationTimerManager] Canceled timer for matching reservation. Remaining: ${_activeReservations.length} ===',
      );
      _persistActiveReservations();
    } else {
      debugPrint(
        '=== [ReservationTimerManager] Warning: No matching reservation found for paid payload. ===',
      );
    }
  }

  /// Manually cancels the reservation timer and immediately releases the slots on the backend.
  /// Pass [id] as 0 (default) when deleting reserved slots on back navigation / cancellation,
  /// or pass the created booking's ID when deleting reserved slots after booking creation.
  Future<void> releaseReservation(
    Map<String, dynamic> payload, {
    dynamic id = 0,
    bool force = false,
  }) async {
    final targetId = id?.toString() ?? '0';

    // Only skip completed reservations when releasing temporary slots (id == 0) unless force is true
    if (targetId == '0' && !force) {
      bool isCompleted = false;
      for (final completed in _completedReservations) {
        if (_isPayloadMatch(completed, payload)) {
          isCompleted = true;
          break;
        }
      }
      if (isCompleted) {
        debugPrint(
          '=== [ReservationTimerManager] Skipping manual release: Reservation is completed/paid. ===',
        );
        return;
      }
    }

    debugPrint(
      '=== [ReservationTimerManager] Manually releasing reservation slots with ID: $targetId ===',
    );

    int foundIndex = -1;
    for (int i = 0; i < _activeReservations.length; i++) {
      if (_isPayloadMatch(_activeReservations[i].payload, payload)) {
        foundIndex = i;
        break;
      }
    }

    if (foundIndex != -1) {
      final item = _activeReservations.removeAt(foundIndex);
      item.timer.cancel();
      debugPrint(
        '=== [ReservationTimerManager] Canceled timer for manual release. Remaining: ${_activeReservations.length} ===',
      );
    } else {
      debugPrint(
        '=== [ReservationTimerManager] Warning: No active reservation found for release payload. Continuing to hit delete API anyway. ===',
      );
    }

    await _clearPersistedReservation(payload);

    try {
      final consolidatedPayload = _consolidateSelectedSlots(payload);
      final cleanPayload = stripUiOnlyKeys(consolidatedPayload);
      final client = NetworkClient();
      debugPrint(
        '=== [ReservationTimerManager] Calling Delete Reserve Slots API with ID: $targetId ===',
      );
      final response = await client.post<Map<String, dynamic>>(
        ApiEndpoints.getDeleteReservedSlotsUrl(targetId),
        body: cleanPayload,
      );

      if (response.success) {
        debugPrint(
          '=== [ReservationTimerManager] Slots released successfully via Delete API (ID: $targetId) ===',
        );
      } else {
        debugPrint(
          '=== [ReservationTimerManager] Failed to release slots (ID: $targetId): ${response.message} ===',
        );
      }
    } catch (e) {
      debugPrint(
        '=== [ReservationTimerManager] Exception while calling Delete Reserve Slots API: $e ===',
      );
    }
  }

  /// Persists active reservations to local storage so they survive unexpected app termination or crash.
  Future<void> _persistActiveReservations() async {
    try {
      final storage = StorageService();
      if (_activeReservations.isEmpty) {
        await storage.remove(_pendingReservationsStorageKey);
        return;
      }
      final list = _activeReservations.map((item) {
        return {
          'payload': item.payload,
          'start_time': item.startTime.toIso8601String(),
        };
      }).toList();
      await storage.saveString(_pendingReservationsStorageKey, jsonEncode(list));
      debugPrint(
        '=== [ReservationTimerManager] Persisted ${list.length} active reservation(s) to storage ===',
      );
    } catch (e) {
      debugPrint('=== [ReservationTimerManager] Error persisting reservations: $e ===');
    }
  }

  /// Removes a matching reservation from persistent local storage.
  Future<void> _clearPersistedReservation(Map<String, dynamic> payload) async {
    try {
      final storage = StorageService();
      final raw = await storage.getString(_pendingReservationsStorageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          final updated = decoded.where((item) {
            if (item is Map && item['payload'] is Map) {
              return !_isPayloadMatch(
                Map<String, dynamic>.from(item['payload']),
                payload,
              );
            }
            return false;
          }).toList();
          if (updated.isEmpty) {
            await storage.remove(_pendingReservationsStorageKey);
          } else {
            await storage.saveString(
              _pendingReservationsStorageKey,
              jsonEncode(updated),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('=== [ReservationTimerManager] Error clearing persisted reservation: $e ===');
    }
  }

  /// Checks persistent storage for any reservations that were left uncompleted
  /// because the app crashed, was killed by user, or accidentally closed before payment,
  /// and immediately triggers the Delete Reserve Slots API by passing ID 0 to free the reserved slots.
  Future<void> checkAndReleasePendingReservations() async {
    try {
      final storage = StorageService();
      final raw = await storage.getString(_pendingReservationsStorageKey);
      if (raw == null || raw.trim().isEmpty) {
        return;
      }

      debugPrint(
        '=== [ReservationTimerManager] Found pending uncompleted reservation(s) from previous app crash/kill ===',
      );
      final decoded = jsonDecode(raw);
      // Immediately clear storage to avoid duplicate release calls
      await storage.remove(_pendingReservationsStorageKey);

      if (decoded is List && decoded.isNotEmpty) {
        for (final item in decoded) {
          if (item is Map && item['payload'] is Map) {
            final payload = Map<String, dynamic>.from(item['payload']);
            debugPrint(
              '=== [ReservationTimerManager] Triggering Delete Reserve Slots API with ID: 0 to free slots ===',
            );
            await releaseReservation(payload, id: 0, force: true);
          }
        }
      }
    } catch (e) {
      debugPrint(
        '=== [ReservationTimerManager] Error checking/releasing pending reservations: $e ===',
      );
    }
  }

  /// Called when the app is terminating / detached (e.g. user swiped app away / killed app).
  /// Immediately fires the Delete Reserve Slots API with ID 0 for all active reservations.
  Future<void> releaseAllOnAppTermination() async {
    if (_activeReservations.isEmpty) return;
    debugPrint(
      '=== [ReservationTimerManager] App detached/killed. Calling Delete Reserve Slots API with ID: 0 ===',
    );
    final activeCopy = List<ReservationTimerItem>.from(_activeReservations);
    for (final item in activeCopy) {
      try {
        await releaseReservation(item.payload, id: 0, force: true);
      } catch (e) {
        debugPrint(
          '=== [ReservationTimerManager] Error releasing slots on app termination: $e ===',
        );
      }
    }
  }

  /// Checks if any active reservation timers expired while the app was suspended or backgrounded.
  Future<void> checkExpiredActiveReservations() async {
    final now = DateTime.now();
    final expiredItems = <ReservationTimerItem>[];
    for (final item in _activeReservations) {
      if (now.difference(item.startTime) >= const Duration(minutes: 5)) {
        expiredItems.add(item);
      }
    }
    for (final item in expiredItems) {
      debugPrint(
        '=== [ReservationTimerManager] Reservation expired while in background. Triggering delete with ID: 0 ===',
      );
      await _handleTimerExpiry(item.payload);
    }
  }

  /// Checks if a reservation matching the paid payload is still active (not expired).
  bool isReservationActive(Map<String, dynamic> paidPayload) {
    for (final reservation in _activeReservations) {
      if (_isPayloadMatch(reservation.payload, paidPayload)) {
        return true;
      }
    }
    return false;
  }

  /// Cancels all active timers and clears the reservation stack/list.
  void cancelAll() {
    debugPrint(
      '=== [ReservationTimerManager] Canceling all active reservation timers ===',
    );
    for (final item in _activeReservations) {
      item.timer.cancel();
    }
    _activeReservations.clear();
    _completedReservations.clear();
    StorageService().remove(_pendingReservationsStorageKey);
    debugPrint('=== [ReservationTimerManager] All timers cleared. ===');
  }

  /// Internal helper to check if a reservation payload matches the paid payload.
  bool _isPayloadMatch(Map<String, dynamic> reservation, Map<String, dynamic> paid) {
    try {
      // 1. Basic user_id, branch_id, sport_id check (normalized as strings)
      final rUserId = reservation['user_id']?.toString();
      final pUserId = paid['user_id']?.toString();
      if (rUserId != pUserId) {
        debugPrint('=== [ReservationTimerManager] Payload match failed: user_id mismatch ($rUserId vs $pUserId) ===');
        return false;
      }

      final rBranchId = reservation['branch_id']?.toString();
      final pBranchId = paid['branch_id']?.toString();
      if (rBranchId != pBranchId) {
        debugPrint('=== [ReservationTimerManager] Payload match failed: branch_id mismatch ($rBranchId vs $pBranchId) ===');
        return false;
      }

      final rSportId = reservation['sport_id']?.toString();
      final pSportId = paid['sport_id']?.toString();
      if (rSportId != pSportId) {
        debugPrint('=== [ReservationTimerManager] Payload match failed: sport_id mismatch ($rSportId vs $pSportId) ===');
        return false;
      }

      // 2. Court IDs check
      final rCourts = _extractCourtIds(reservation);
      final pCourts = _extractCourtIds(paid);
      if (rCourts.isNotEmpty && pCourts.isNotEmpty) {
        if (rCourts.length != pCourts.length) {
          debugPrint('=== [ReservationTimerManager] Payload match failed: court count mismatch (${rCourts.length} vs ${pCourts.length}) ===');
          return false;
        }
        if (!rCourts.every((id) => pCourts.contains(id))) {
          debugPrint('=== [ReservationTimerManager] Payload match failed: court IDs mismatch ($rCourts vs $pCourts) ===');
          return false;
        }
      }

      // 3. Date check
      final rDates = _extractDates(reservation);
      final pDates = _extractDates(paid);
      if (rDates.isNotEmpty && pDates.isNotEmpty) {
        final overlap = rDates.intersection(pDates);
        if (overlap.isEmpty) {
          debugPrint('=== [ReservationTimerManager] Payload match failed: dates mismatch ($rDates vs $pDates) ===');
          return false;
        }
      }

      // 4. Time check (compared if both specify slot times)
      final rTimes = _extractSlotTimes(reservation);
      final pTimes = _extractSlotTimes(paid);
      if (rTimes.isNotEmpty && pTimes.isNotEmpty) {
        if (rTimes.length != pTimes.length) {
          debugPrint('=== [ReservationTimerManager] Payload match failed: times count mismatch (${rTimes.length} vs ${pTimes.length}) ===');
          return false;
        }
        if (!rTimes.every((t) => pTimes.contains(t))) {
          debugPrint('=== [ReservationTimerManager] Payload match failed: times mismatch ($rTimes vs $pTimes) ===');
          return false;
        }
      }

      debugPrint('=== [ReservationTimerManager] Payload match SUCCESS! ===');
      return true;
    } catch (e) {
      debugPrint('=== [ReservationTimerManager] Error comparing payloads: $e ===');
      return false;
    }
  }

  Set<String> _extractCourtIds(Map<String, dynamic> payload) {
    final courtIds = <String>{};
    final slots = payload['selected_slotes'];
    final List<dynamic> slotList = [];
    if (slots is List) {
      slotList.addAll(slots);
    } else if (slots is Map) {
      if (slots['available'] is List) {
        slotList.addAll(slots['available'] as List);
      }
      if (slots['waiting'] is List) {
        slotList.addAll(slots['waiting'] as List);
      }
    }
    final waiting = payload['waiting_slotes'];
    if (waiting is List) {
      slotList.addAll(waiting);
    }
    for (final slot in slotList) {
      if (slot is Map && slot['court_id'] != null) {
        courtIds.add(slot['court_id'].toString());
      }
    }
    return courtIds;
  }

  Set<String> _extractDates(Map<String, dynamic> payload) {
    final dates = <String>{};
    void addIfValid(dynamic val) {
      if (val != null) {
        final s = val.toString().trim();
        if (s.isNotEmpty && s != 'null' && s != 'undefined') {
          dates.add(_normalizeDateStr(s));
        }
      }
    }
    for (final key in ['date', 'slot_date', 'start_date', 'end_date']) {
      addIfValid(payload[key]);
    }
    final dateRanges = payload['date_ranges'];
    if (dateRanges is List) {
      for (final range in dateRanges) {
        if (range is Map) {
          addIfValid(range['start_date']);
          addIfValid(range['end_date']);
        }
      }
    }
    final slots = payload['selected_slotes'];
    final List<dynamic> slotList = [];
    if (slots is List) {
      slotList.addAll(slots);
    } else if (slots is Map) {
      if (slots['available'] is List) {
        slotList.addAll(slots['available'] as List);
      }
      if (slots['waiting'] is List) {
        slotList.addAll(slots['waiting'] as List);
      }
    }
    final waiting = payload['waiting_slotes'];
    if (waiting is List) {
      slotList.addAll(waiting);
    }
    for (final slot in slotList) {
      if (slot is Map) {
        addIfValid(slot['slot_date']);
      }
    }
    return dates;
  }

  String _normalizeDateStr(String dateStr) {
    final trimmed = dateStr.trim();
    try {
      final dt = DateTime.parse(trimmed);
      return DateFormat('yyyy-MM-dd').format(dt);
    } catch (_) {}
    try {
      final format = DateFormat('yyyy-MM');
      final dt = format.parse(trimmed);
      return DateFormat('yyyy-MM').format(dt);
    } catch (_) {}
    try {
      final format = DateFormat('MMMM, yyyy');
      final dt = format.parse(trimmed);
      return DateFormat('yyyy-MM').format(dt);
    } catch (_) {}
    return trimmed;
  }

  Set<String> _extractSlotTimes(Map<String, dynamic> payload) {
    final times = <String>{};
    final slots = payload['selected_slotes'];
    final List<dynamic> slotList = [];
    if (slots is List) {
      slotList.addAll(slots);
    } else if (slots is Map) {
      if (slots['available'] is List) {
        slotList.addAll(slots['available'] as List);
      }
      if (slots['waiting'] is List) {
        slotList.addAll(slots['waiting'] as List);
      }
    }
    final waiting = payload['waiting_slotes'];
    if (waiting is List) {
      slotList.addAll(waiting);
    }
    for (final slot in slotList) {
      if (slot is Map) {
        final slotTimeVal = slot['slot_time'];
        if (slotTimeVal is List) {
          for (final t in slotTimeVal) {
            if (t is Map && t['slot_time'] != null) {
              times.add(_normalizeTimeStr(t['slot_time'].toString()));
            } else if (t != null) {
              times.add(_normalizeTimeStr(t.toString()));
            }
          }
        } else if (slotTimeVal != null) {
          times.add(_normalizeTimeStr(slotTimeVal.toString()));
        }
      }
    }
    return times;
  }

  /// Normalizes time strings to a standard HH:mm:ss format (or range) to handle different representations.
  String _normalizeTimeStr(String time) {
    final clean = time.trim();
    if (clean.contains('-')) {
      final parts = clean.split('-');
      return parts.map(_normalizeSingleTime).join('-');
    }
    return _normalizeSingleTime(clean);
  }

  String _normalizeSingleTime(String time) {
    final cleaned = time.trim();
    // Try parsing 12-hour format first, e.g. "09:00 AM" or "9:00 AM"
    try {
      final format = DateFormat('h:mm a');
      final parsed = format.parse(cleaned);
      return DateFormat('HH:mm:ss').format(parsed);
    } catch (_) {}
    try {
      final format = DateFormat('hh:mm a');
      final parsed = format.parse(cleaned);
      return DateFormat('HH:mm:ss').format(parsed);
    } catch (_) {}

    // Check if it's already HH:mm:ss
    if (RegExp(r'^\d{2}:\d{2}:\d{2}$').hasMatch(cleaned)) {
      return cleaned;
    }
    // Check if it's HH:mm
    if (RegExp(r'^\d{2}:\d{2}$').hasMatch(cleaned)) {
      return '$cleaned:00';
    }

    // Fallback: split by colon
    if (cleaned.contains(':')) {
      final parts = cleaned.split(':');
      if (parts.isNotEmpty) {
        final hour = parts[0].padLeft(2, '0');
        final minute = parts.length > 1 ? parts[1].padLeft(2, '0') : '00';
        final second = parts.length > 2 ? parts[2].padLeft(2, '0') : '00';
        return '$hour:$minute:$second';
      }
    } else {
      final digits = cleaned.replaceAll(RegExp(r'\D'), '');
      if (digits.length == 3 || digits.length == 4) {
        final padded = digits.padLeft(4, '0');
        final hour = padded.substring(0, 2);
        final minute = padded.substring(2, 4);
        return '$hour:$minute:00';
      }
      if (digits.isNotEmpty) {
        final hour = digits.padLeft(2, '0');
        return '$hour:00:00';
      }
    }
    return cleaned;
  }


  Map<String, dynamic> _consolidateSelectedSlots(Map<String, dynamic> payload) {
    final cleanPayload = Map<String, dynamic>.from(payload);
    final rawSlots = cleanPayload['selected_slotes'];
    if (rawSlots is List) {
      final Map<String, Map<String, dynamic>> consolidated = {};
      for (final item in rawSlots) {
        if (item is Map) {
          final courtId = int.tryParse(item['court_id']?.toString() ?? '0') ?? 0;
          final slotDate = item['slot_date']?.toString() ?? '';
          final isWaitingVal = item['isWaiting'] ?? item['is_waiting'] ?? false;
          final key = '${courtId}_${slotDate}_$isWaitingVal';
          if (courtId > 0) {
            if (!consolidated.containsKey(key)) {
              consolidated[key] = Map<String, dynamic>.from(item);
            } else {
              final existing = consolidated[key]!;
              final existingNoSlots = int.tryParse(existing['no_slots']?.toString() ?? '0') ?? 0;
              final itemNoSlots = int.tryParse(item['no_slots']?.toString() ?? '0') ?? 0;
              existing['no_slots'] = existingNoSlots + itemNoSlots;

              final existingTotalAmt = int.tryParse(existing['total_amt']?.toString() ?? '0') ?? 0;
              final itemTotalAmt = int.tryParse(item['total_amt']?.toString() ?? '0') ?? 0;
              existing['total_amt'] = existingTotalAmt + itemTotalAmt;

              final existingDiscountAmt = double.tryParse(existing['discount_amt']?.toString() ?? '0.0') ?? 0.0;
              final itemDiscountAmt = double.tryParse(item['discount_amt']?.toString() ?? '0.0') ?? 0.0;
              existing['discount_amt'] = existingDiscountAmt + itemDiscountAmt;
            }
          }
        }
      }
      if (consolidated.isNotEmpty) {
        cleanPayload['selected_slotes'] = consolidated.values.map((item) {
          final copy = Map<String, dynamic>.from(item);
          return copy;
        }).toList();
      }
    }
    return cleanPayload;
  }

  /// Strips internal UI-only metadata keys before sending to backend APIs.
  Map<String, dynamic> stripUiOnlyKeys(Map<String, dynamic> payload) {
    final cleanPayload = Map<String, dynamic>.from(payload);

    // ── Strip internal/UI-only top-level keys ──────────────────────────────
    cleanPayload.remove('_requestDatesStr');
    cleanPayload.remove('_requestWeeksStr');
    cleanPayload.remove('_requestMonthsStr');

    final String? slotType = payload['slot_type']?.toString();
    final bool isFullSlotPayload =
        slotType == 'full_day' ||
        slotType == 'full_week' ||
        slotType == 'full_month';

    // ── Helper: strip internal keys from a single slot-item ───────────────
    Map<String, dynamic> cleanSlotItem(Map<String, dynamic> item) {
      final copy = Map<String, dynamic>.from(item);
      if (isFullSlotPayload) {
        final allowedKeys = {
          'court_id',
          'is_privilege',
          'per_slot_amt',
          'no_guest_inviting',
        };
        copy.removeWhere((key, value) => !allowedKeys.contains(key));
      } else {
        copy.remove('court_no'); // UI display key, not needed by API
        copy.remove('isWaiting'); // Flutter-side flag, redundant in payload
        copy.remove('is_waiting'); // same
      }
      return copy;
    }

    final rawSlots = cleanPayload['selected_slotes'];

    if (rawSlots is List) {
      cleanPayload['selected_slotes'] = rawSlots
          .whereType<Map>()
          .map((item) => cleanSlotItem(Map<String, dynamic>.from(item)))
          .toList();
    } else if (rawSlots is Map) {
      final available = rawSlots['available'];
      final waiting = rawSlots['waiting'];
      cleanPayload['selected_slotes'] = {
        'available': (available is List)
            ? available
                  .whereType<Map>()
                  .map((item) => cleanSlotItem(Map<String, dynamic>.from(item)))
                  .toList()
            : <Map<String, dynamic>>[],
        'waiting': (waiting is List)
            ? waiting
                  .whereType<Map>()
                  .map((item) => cleanSlotItem(Map<String, dynamic>.from(item)))
                  .toList()
            : <Map<String, dynamic>>[],
      };
    }

    final rawWaiting = cleanPayload['waiting_slotes'];
    if (rawWaiting is List) {
      cleanPayload['waiting_slotes'] = rawWaiting
          .whereType<Map>()
          .map((item) => cleanSlotItem(Map<String, dynamic>.from(item)))
          .toList();
    }

    return cleanPayload;
  }

  /// Internal handler called when a reservation timer expires.
  Future<void> _handleTimerExpiry(Map<String, dynamic> expiredPayload) async {
    debugPrint(
      '=== [ReservationTimerManager] 5 minutes elapsed for a reservation. Initiating delete/release request... ===',
    );

    // Remove the item from active reservations using robust value-based matching
    _activeReservations.removeWhere((item) => _isPayloadMatch(item.payload, expiredPayload));
    await _clearPersistedReservation(expiredPayload);

    try {
      final consolidatedPayload = _consolidateSelectedSlots(expiredPayload);
      final cleanPayload = stripUiOnlyKeys(consolidatedPayload);
      final client = NetworkClient();
      debugPrint(
        '=== [ReservationTimerManager] Calling Delete Reserve Slots API on timer expiry with ID: 0 ===',
      );
      final response = await client.post<Map<String, dynamic>>(
        ApiEndpoints.getDeleteReservedSlotsUrl('0'),
        body: cleanPayload,
      );

      if (response.success) {
        debugPrint(
          '=== [ReservationTimerManager] Slots released successfully via Delete API ===',
        );
      } else {
        debugPrint(
          '=== [ReservationTimerManager] Failed to release slots: ${response.message} ===',
        );
      }
    } catch (e) {
      debugPrint(
        '=== [ReservationTimerManager] Exception while calling Delete Reserve Slots API: $e ===',
      );
    }
  }

  /// Gets the count of active reservation timers (for debugging/testing).
  int get activeTimersCount => _activeReservations.length;
}
