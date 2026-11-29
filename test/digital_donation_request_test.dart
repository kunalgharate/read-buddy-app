import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:read_buddy_app/features/donate/data/models/book_donation_request_model.dart';
import 'package:read_buddy_app/features/donate/data/models/donation_stats_model.dart';
import 'package:read_buddy_app/features/donate/data/models/digital_donation_request.dart';
import 'package:read_buddy_app/features/donate/domain/entities/book_donation_request.dart';

void main() {
  group('buildDigitalDonationFields', () {
    test('sends bookDetails as JSON and drops blank links', () {
      final fields = buildDigitalDonationFields(
        bookName: 'Clean Code',
        author: 'Robert Martin',
        category: 'Engineering',
        description: '',
        language: 'English',
        ebookLinks: [' https://cdn.example/book.pdf ', ''],
      );

      final details = jsonDecode(fields['bookDetails'] as String) as Map;
      expect(details['bookName'], 'Clean Code');
      expect(details['author'], 'Robert Martin');
      expect(details['category'], 'Engineering');
      expect(details.containsKey('description'), isFalse);
      expect(details['language'], 'English');

      final links = jsonDecode(fields['ebookLinks'] as String) as List;
      expect(links, [' https://cdn.example/book.pdf ']);
    });

    test('omits ebookLinks when none are provided', () {
      final fields = buildDigitalDonationFields(bookName: 'Notes');
      expect(fields.containsKey('ebookLinks'), isFalse);
      expect(jsonDecode(fields['bookDetails'] as String)['bookName'], 'Notes');
    });
  });

  group('buildMultiBookDonationFields', () {
    test('includes only the details that match the fulfillment type', () {
      final pickup = buildMultiBookDonationFields(
        books: const [
          MultiBookEntry(
              bookName: 'Dune', author: 'Herbert', condition: 'Good'),
        ],
        fulfillmentType: 'PICKUP',
        pickup: const {
          'name': 'Ada',
          'mobile': '9999999999',
          'preferredPickupDate': '2026-11-30',
        },
        dropoff: const {'libraryId': 'should-not-send'},
      );
      expect(pickup['fulfillmentType'], 'PICKUP');
      expect(pickup.containsKey('pickup'), isTrue);
      expect(pickup.containsKey('dropoff'), isFalse);
      final pickupDetails = jsonDecode(pickup['pickup'] as String) as Map;
      expect(pickupDetails['preferredPickupDate'], '2026-11-30');
      expect(pickupDetails.containsKey('preferredDate'), isFalse);
      final books = jsonDecode(pickup['books'] as String) as List;
      expect(books.single['bookName'], 'Dune');
      expect(books.single['author'], 'Herbert');

      final dropoff = buildMultiBookDonationFields(
        books: const [MultiBookEntry(bookName: 'Dune')],
        fulfillmentType: 'DROP_OFF',
        pickup: const {'name': 'ignored'},
        dropoff: const {
          'libraryId': 'lib1',
          'preferredDropDate': '2026-12-01',
        },
      );
      expect(dropoff.containsKey('pickup'), isFalse);
      final dropoffDetails = jsonDecode(dropoff['dropoff'] as String) as Map;
      expect(dropoffDetails['libraryId'], 'lib1');
      expect(dropoffDetails['preferredDropDate'], '2026-12-01');
    });

    test('still accepts the legacy DROPOFF spelling', () {
      final fields = buildMultiBookDonationFields(
        books: const [MultiBookEntry(bookName: 'Dune')],
        fulfillmentType: 'DROPOFF',
        dropoff: const {'libraryId': 'lib2'},
      );
      expect(jsonDecode(fields['dropoff'] as String)['libraryId'], 'lib2');
    });
  });

  group('BookDonationRequestModel.toMap', () {
    test('uses the donation API date keys for pickup and drop-off', () async {
      final pickup = await BookDonationRequestModel(
        fulfillmentType: 'PICKUP',
        bookDetails: const BookDetails(bookName: 'Dune'),
        pickupDetails: const PickupDetails(
          address: '12 Main Street',
          pincode: '400001',
          mobile: '9999999999',
          preferredDate: '2026-11-30',
        ),
      ).toMap();
      final pickupDetails = pickup['pickup'] as Map<String, dynamic>;
      expect(pickupDetails['preferredPickupDate'], '2026-11-30');
      expect(pickupDetails.containsKey('preferredDate'), isFalse);

      final dropoff = await BookDonationRequestModel(
        fulfillmentType: 'DROP_OFF',
        bookDetails: const BookDetails(bookName: 'Dune'),
        dropoffDetails: const DropoffDetails(
          libraryId: 'library-1',
          preferredDate: '2026-12-01',
        ),
      ).toMap();
      final dropoffDetails = dropoff['dropoff'] as Map<String, dynamic>;
      expect(dropoffDetails['preferredDropDate'], '2026-12-01');
    });
  });

  test('DonationStatsModel retains pickup and drop-off details', () {
    final stats = DonationStatsModel.fromJson({
      'impact': {'booksDonated': '01', 'studentsHelped': '02'},
      'bookStatusList': [
        {
          'id': 'pickup-1',
          'title': 'Pickup book',
          'format': 'physical',
          'status': 'donation_created',
          'pickupDetails': {'address': '12 Main Street'},
        },
        {
          'id': 'dropoff-1',
          'title': 'Drop-off book',
          'format': 'physical',
          'status': 'donation_created',
          'dropDetails': {'preferredDate': '2026-12-01'},
        },
      ],
    });

    expect(stats.bookStatusList[0].pickupDetails?['address'], '12 Main Street');
    expect(
      stats.bookStatusList[1].dropDetails?['preferredDate'],
      '2026-12-01',
    );
  });
}
