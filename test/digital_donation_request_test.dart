import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:read_buddy_app/features/donate/data/models/digital_donation_request.dart';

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
        pickup: const {'name': 'Ada', 'mobile': '9999999999'},
        dropoff: const {'libraryId': 'should-not-send'},
      );
      expect(pickup['fulfillmentType'], 'PICKUP');
      expect(pickup.containsKey('pickup'), isTrue);
      expect(pickup.containsKey('dropoff'), isFalse);
      final books = jsonDecode(pickup['books'] as String) as List;
      expect(books.single['bookName'], 'Dune');
      expect(books.single['author'], 'Herbert');

      final dropoff = buildMultiBookDonationFields(
        books: const [MultiBookEntry(bookName: 'Dune')],
        fulfillmentType: 'DROP_OFF',
        pickup: const {'name': 'ignored'},
        dropoff: const {'libraryId': 'lib1'},
      );
      expect(dropoff.containsKey('pickup'), isFalse);
      expect(jsonDecode(dropoff['dropoff'] as String)['libraryId'], 'lib1');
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
}
