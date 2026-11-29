import 'package:equatable/equatable.dart';

class BookRequestEntity extends Equatable {
  final String id;
  final String? userId;
  final String status;
  final String fulfillmentMethod;
  final String paymentStatus;
  final String requestDate;
  final String? libraryId;
  final String? libraryName;
  final String? dueDate;
  final String? returnDate;
  final String? returnMethod;
  final String? returnBranchId;
  final String? returnBranchName;
  final String? returnScheduledDate;
  final String? returnScheduledSlot;
  final String? returnPaymentStatus;
  final String? returnCondition;
  final String? bookId;
  final String? bookTitle;
  final String? bookAuthor;
  final String? bookCoverUrl;
  final String? bookFormat;
  final String? donorName;
  final String? userName;
  final String? bookCondition;
  final String? deliveryAddress;
  final String? deliveryName;
  final String? deliveryPhone;
  final String? deliveryPincode;
  final String? deliveryPreferredDate;
  final String? deliveryPreferredTime;
  final String? userEmail;
  final String? pickupUserName;
  final String? pickupPhone;
  final String? pickupAddress;
  final String? pickupDate;
  final String? pickupTime;
  final String? returnPickupAddress;
  final String? rejectionReason;

  /// Due-date extension workflow (web parity): `PENDING` when the user has
  /// requested an extension that awaits an admin decision, otherwise
  /// `APPROVED` / `REJECTED` or null when no extension was requested.
  final String? extensionStatus;
  final String? extensionDate;

  const BookRequestEntity({
    required this.id,
    this.userId,
    required this.status,
    required this.fulfillmentMethod,
    required this.paymentStatus,
    required this.requestDate,
    this.libraryId,
    this.libraryName,
    this.dueDate,
    this.returnDate,
    this.returnMethod,
    this.returnBranchId,
    this.returnBranchName,
    this.returnScheduledDate,
    this.returnScheduledSlot,
    this.returnPaymentStatus,
    this.returnCondition,
    this.bookId,
    this.bookTitle,
    this.bookAuthor,
    this.bookCoverUrl,
    this.bookFormat,
    this.donorName,
    this.userName,
    this.bookCondition,
    this.deliveryAddress,
    this.deliveryName,
    this.deliveryPhone,
    this.deliveryPincode,
    this.deliveryPreferredDate,
    this.deliveryPreferredTime,
    this.userEmail,
    this.pickupUserName,
    this.pickupPhone,
    this.pickupAddress,
    this.pickupDate,
    this.pickupTime,
    this.returnPickupAddress,
    this.rejectionReason,
    this.extensionStatus,
    this.extensionDate,
  });

  @override
  List<Object?> get props => [
        id,
        userId,
        status,
        fulfillmentMethod,
        paymentStatus,
        requestDate,
        libraryId,
        libraryName,
        dueDate,
        returnDate,
        returnMethod,
        returnBranchId,
        returnBranchName,
        returnScheduledDate,
        returnScheduledSlot,
        returnPaymentStatus,
        returnCondition,
        bookId,
        bookTitle,
        bookAuthor,
        bookCoverUrl,
        bookFormat,
        donorName,
        bookCondition,
        userName,
        deliveryAddress,
        deliveryName,
        deliveryPhone,
        deliveryPincode,
        deliveryPreferredDate,
        deliveryPreferredTime,
        userEmail,
        pickupUserName,
        pickupPhone,
        pickupAddress,
        pickupDate,
        pickupTime,
        returnPickupAddress,
        rejectionReason,
        extensionStatus,
        extensionDate,
      ];
}
