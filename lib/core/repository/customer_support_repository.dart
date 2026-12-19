import 'dart:io';

import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/exceptions/api_exception.dart';
import 'package:smart_sports/role_specific/for_all/customer_support/models/complaint_user_item.dart';

import '../../common/repository/base_repository.dart';
import '../constants/api_endpoints.dart';

/// Repository for handling Customer Support Ticket API calls
class CustomerSupportRepository extends BaseRepository {
  /// Get paginated list of support tickets
  Future<SupportTicketListData> getTickets({
    int page = 1,
    int perPage = 10,
    Map<String, dynamic>? filters,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'perPage': perPage.toString(),
    };

    if (filters != null) {
      filters.forEach((key, value) {
        if (value != null && key != 'perPage') {
          queryParams[key] = value.toString();
        }
      });
    }

    try {
      return await handleResponse(
        networkClient.get<SupportTicketListData>(
          ApiEndpoints.getComplaintsUrl(),
          queryParameters: queryParams,
          fromJson: (data) {
            if (data == null) {
              return SupportTicketListData(
                currentPage: 1,
                data: [],
                lastPage: 1,
                perPage: perPage,
                total: 0,
              );
            }
            if (data is List) {
              final tickets = data
                  .map((e) => SupportTicket.fromJson(e as Map<String, dynamic>))
                  .toList();
              return SupportTicketListData(
                currentPage: 1,
                data: tickets,
                lastPage: 1,
                perPage: perPage,
                total: tickets.length,
                from: tickets.isNotEmpty ? 1 : null,
                to: tickets.length,
              );
            }
            final json = data as Map<String, dynamic>;
            final rawData = json['data'];
            if (rawData == null) {
              return SupportTicketListData(
                currentPage: 1,
                data: [],
                lastPage: 1,
                perPage: perPage,
                total: 0,
              );
            }
            if (rawData is List) {
              final tickets = rawData
                  .map((e) => SupportTicket.fromJson(e as Map<String, dynamic>))
                  .toList();
              return SupportTicketListData(
                currentPage: 1,
                data: tickets,
                lastPage: 1,
                perPage: perPage,
                total: tickets.length,
                from: tickets.isNotEmpty ? 1 : null,
                to: tickets.length,
              );
            } else if (rawData is Map<String, dynamic>) {
              return SupportTicketListData.fromJson(rawData);
            } else {
              return SupportTicketListData(
                currentPage: 1,
                data: [],
                lastPage: 1,
                perPage: perPage,
                total: 0,
              );
            }
          },
        ),
      );
    } on ApiException catch (e) {
      final msg = e.message.toLowerCase();
      if (e.statusCode == 404 ||
          msg.contains('not found') ||
          msg.contains('no complaint') ||
          msg.contains('no record') ||
          msg.contains('empty')) {
        return SupportTicketListData(
          currentPage: 1,
          data: [],
          lastPage: 1,
          perPage: perPage,
          total: 0,
        );
      }
      rethrow;
    }
  }

  /// Create a support ticket complaint
  Future<void> createTicket({
    required String title,
    required String category,
    required String description,
    required String complaintAgainst,
    required String againstId,
    required String preferredResolution,
    required String urgencyLevel,
    File? attachment,
  }) async {
    final fields = {
      'title': title,
      'category': category,
      'complaint_against': complaintAgainst,
      'against_id': againstId,
      'description': description,
      'preferred_resolution': preferredResolution,
      'urgency_level': urgencyLevel,
    };

    if (attachment != null) {
      final response = await networkClient.postMultipart(
        ApiEndpoints.getRegisterComplaintUrl(),
        fields: fields,
        fileFieldName: 'evidence_file',
        file: attachment,
      );

      if (!response.success) {
        throw Exception(response.message);
      }
    } else {
      final response = await networkClient.post(
        ApiEndpoints.getRegisterComplaintUrl(),
        body: fields,
      );

      if (!response.success) {
        throw Exception(response.message);
      }
    }
  }

  /// Fetch conversation messages for a complaint ID
  Future<ConversationResponse> getConversation(int complaintId) async {
    return await handleResponse(
      networkClient.get<ConversationResponse>(
        ApiEndpoints.getConversationUrl(complaintId),
        fromJson: (data) => ConversationResponse.fromJson(data as Map<String, dynamic>),
      ),
    );
  }

  /// Send a message in a conversation for a complaint ID
  Future<void> sendMessage(int complaintId, String message) async {
    final response = await networkClient.post(
      ApiEndpoints.getSendMessageUrl(),
      body: {'complaint_id': complaintId, 'message': message},
    );

    if (!response.success) {
      throw Exception(response.message);
    }
  }

  /// Update support ticket complaint status
  /// API: /api/status/{complaintId}
  /// Body: {"status": "resolved" | "open"}
  Future<void> updateTicketStatus({
    required int complaintId,
    required String status,
  }) async {
    String statusLower = status.toLowerCase().trim();
    if (statusLower == 'closed') {
      statusLower = 'resolved';
    }

    final body = {
      'status': statusLower,
    };

    final url = ApiEndpoints.getComplaintStatusUrl(complaintId);

    try {
      final response = await networkClient.post(
        url,
        body: body,
      );
      if (response.success) {
        return;
      } else {
        throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
      }
    } catch (e) {
      // If POST failed, try PUT as fallback
      try {
        final putResp = await networkClient.put(
          url,
          body: body,
        );
        if (putResp.success) {
          return;
        }
      } catch (_) {}
      if (e is ApiException) rethrow;
      throw ApiException(message: e.toString(), statusCode: 0);
    }
  }

  /// Fetch users list for complaint target dropdown by role_name
  /// API: GET /api/complaint-users-list?role_name={roleName}
  Future<List<ComplaintUserItem>> getComplaintUsersList(String roleName) async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getComplaintUsersListUrl(roleName),
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (response.success && response.data != null) {
      final list = response.data!['data'] as List<dynamic>? ?? [];
      final Map<int, ComplaintUserItem> uniqueUsers = {};

      for (final item in list) {
        final parsed = ComplaintUserItem.fromJson(item as Map<String, dynamic>);
        if (!uniqueUsers.containsKey(parsed.id)) {
          uniqueUsers[parsed.id] = parsed;
        } else {
          // If user appears multiple times (e.g. merchandizer with multiple branches), merge branch names
          final existing = uniqueUsers[parsed.id]!;
          if (parsed.branchName != null && parsed.branchName!.trim().isNotEmpty) {
            final existingBranches = existing.branchName?.trim() ?? '';
            final newBranch = parsed.branchName!.trim();
            if (!existingBranches.toLowerCase().contains(newBranch.toLowerCase())) {
              final merged = existingBranches.isEmpty
                  ? newBranch
                  : '$existingBranches, $newBranch';
              uniqueUsers[parsed.id] = ComplaintUserItem(
                id: existing.id,
                userId: existing.userId,
                name: existing.name,
                email: existing.email,
                userRole: existing.userRole,
                clubName: existing.clubName,
                clubParentId: existing.clubParentId,
                branchName: merged,
              );
            }
          }
        }
      }
      return uniqueUsers.values.toList();
    }
    return [];
  }
}
