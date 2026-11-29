import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:read_buddy_app/core/network/api_constants.dart';
import 'package:read_buddy_app/features/donate/data/models/donation_stats_model.dart';
import 'package:read_buddy_app/features/donate/data/models/book_donation_request_model.dart';
import 'package:read_buddy_app/features/donate/data/models/digital_donation_request.dart';

abstract class DonateRemoteDataSource {
  Future<DonationStatsModel> getDonationStats();
  Future<void> createBookDonation(BookDonationRequestModel request);

  /// Donate a digital book (ebook files and/or links + optional cover).
  /// Web parity: POST /v1/donations/createDigitalDonation.
  Future<void> createDigitalDonation({
    required String bookName,
    String? author,
    String? category,
    String? description,
    String? language,
    List<String> ebookLinks = const [],
    List<String> ebookFilePaths = const [],
    String? coverImagePath,
  });

  /// Donate several physical books in one submission.
  /// Web parity: POST /v1/donations/createMultiBookDonation.
  Future<void> createMultiBookDonation({
    required List<MultiBookEntry> books,
    required String fulfillmentType,
    Map<String, dynamic>? pickup,
    Map<String, dynamic>? dropoff,
    List<String> bookImagePaths = const [],
  });
  Future<void> uploadReceipt(String donationId, FormData formData);
  Future<Map<String, dynamic>> initiateMoneyDonation(
    int amount, {
    String currency = 'INR',
  });
  Future<Map<String, dynamic>> verifyMoneyDonation({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required int amount,
  });
}

class DonateRemoteDataSourceImpl implements DonateRemoteDataSource {
  final Dio dio;

  DonateRemoteDataSourceImpl({required this.dio});

  // GET /api/v1/donations/my-impact
  @override
  Future<DonationStatsModel> getDonationStats() async {
    try {
      final response = await dio.get(ApiConstants.myImpact);
      if (response.statusCode == 200) {
        // Handle cases where data might be directly in response or under a key
        return DonationStatsModel.fromJson(response.data);
      }
      throw Exception(response.data?['message'] ?? 'Failed to load stats');
    } catch (e) {
      throw Exception('Error fetching donation stats: $e');
    }
  }

  // POST /api/v1/donations/createBookDonation
  @override
  Future<void> createBookDonation(BookDonationRequestModel request) async {
    try {
      final data = await request.toMap();
      final formData = FormData.fromMap(data);

      if (kDebugMode) {
        print(
          '🌐 [DonateRemoteDataSource] Sending POST to: ${ApiConstants.createBookDonation}',
        );
        print('📦 [DonateRemoteDataSource] Payload Data: $data');
      }

      final response = await dio.post(
        ApiConstants.createBookDonation,
        data: formData,
      );

      if (kDebugMode) {
        print(
          '📡 [DonateRemoteDataSource] Response Status: ${response.statusCode}',
        );
        print('📡 [DonateRemoteDataSource] Response Data: ${response.data}');
      }

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(
          response.data['error'] ??
              response.data['message'] ??
              'Failed to create donation',
        );
      }
    } catch (e) {
      if (kDebugMode) print('🔥 [DonateRemoteDataSource] Error: $e');
      throw Exception('Error creating donation: $e');
    }
  }

  // POST /api/v1/donations/createDigitalDonation
  @override
  Future<void> createDigitalDonation({
    required String bookName,
    String? author,
    String? category,
    String? description,
    String? language,
    List<String> ebookLinks = const [],
    List<String> ebookFilePaths = const [],
    String? coverImagePath,
  }) async {
    try {
      final fields = buildDigitalDonationFields(
        bookName: bookName,
        author: author,
        category: category,
        description: description,
        language: language,
        ebookLinks: ebookLinks,
      );
      final formData = FormData.fromMap(fields);
      for (final path in ebookFilePaths) {
        formData.files.add(
          MapEntry('ebookFiles', await MultipartFile.fromFile(path)),
        );
      }
      if (coverImagePath != null && coverImagePath.isNotEmpty) {
        formData.files.add(
          MapEntry('coverImage', await MultipartFile.fromFile(coverImagePath)),
        );
      }

      final response = await dio.post(
        ApiConstants.createDigitalDonation,
        data: formData,
      );
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(
          response.data is Map
              ? (response.data['error'] ?? response.data['message'])
              : 'Failed to create digital donation',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('🔥 [DonateRemoteDataSource] Digital donation error: $e');
      }
      throw Exception('Error creating digital donation: $e');
    }
  }

  // POST /api/v1/donations/createMultiBookDonation
  @override
  Future<void> createMultiBookDonation({
    required List<MultiBookEntry> books,
    required String fulfillmentType,
    Map<String, dynamic>? pickup,
    Map<String, dynamic>? dropoff,
    List<String> bookImagePaths = const [],
  }) async {
    try {
      final fields = buildMultiBookDonationFields(
        books: books,
        fulfillmentType: fulfillmentType,
        pickup: pickup,
        dropoff: dropoff,
      );
      final formData = FormData.fromMap(fields);
      for (final path in bookImagePaths) {
        formData.files.add(
          MapEntry('bookImages', await MultipartFile.fromFile(path)),
        );
      }

      final response = await dio.post(
        ApiConstants.createMultiBookDonation,
        data: formData,
      );
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(
          response.data is Map
              ? (response.data['error'] ?? response.data['message'])
              : 'Failed to create multi-book donation',
        );
      }
    } catch (e) {
      throw Exception('Error creating multi-book donation: $e');
    }
  }

  // POST /api/v1/donations/:id/uploadReceipt
  @override
  Future<void> uploadReceipt(String donationId, FormData formData) async {
    try {
      final response = await dio.post(
        ApiConstants.uploadDonationReceipt(donationId),
        data: formData,
      );
      if (response.statusCode != 200 || response.data['success'] != true) {
        throw Exception(response.data['error'] ?? 'Failed to upload receipt');
      }
    } catch (e) {
      throw Exception('Error uploading receipt: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> initiateMoneyDonation(
    int amount, {
    String currency = 'INR',
  }) async {
    try {
      final response = await dio.post(
        ApiConstants.donateMoneyInitiate,
        data: {
          'amount': amount,
          'currency': currency,
        },
      );
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(
          response.data?['error'] ??
              response.data?['message'] ??
              'Failed to initiate donation',
        );
      }
      final raw = response.data;
      if (raw is Map) {
        final Map map = raw['data'] is Map ? raw['data'] as Map : raw;
        return Map<String, dynamic>.from(map);
      }
      throw Exception('Unexpected response from payment server');
    } on DioException catch (e) {
      if (e.response == null) rethrow;
      final serverMsg = e.response?.data is Map
          ? (e.response!.data['error'] ?? e.response!.data['message'])
              as String?
          : null;
      throw Exception(serverMsg ?? 'Failed to initiate donation');
    }
  }

  @override
  Future<Map<String, dynamic>> verifyMoneyDonation({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required int amount,
  }) async {
    try {
      final response = await dio.post(
        ApiConstants.donateMoneyVerify,
        data: {
          'razorpay_order_id': razorpayOrderId,
          'razorpay_payment_id': razorpayPaymentId,
          'razorpay_signature': razorpaySignature,
          'amount': amount,
        },
      );
      if (response.statusCode != 200) {
        throw Exception(
          response.data?['error'] ??
              response.data?['message'] ??
              'Payment verification failed',
        );
      }
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      if (e.response == null) rethrow;
      final serverMsg = e.response?.data is Map
          ? (e.response!.data['error'] ?? e.response!.data['message'])
              as String?
          : null;
      throw Exception(serverMsg ?? 'Payment verification failed');
    }
  }
}
