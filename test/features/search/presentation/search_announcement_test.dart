import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/features/search/presentation/widgets/search_announcement.dart';

void main() {
  test('searchResultsAnnouncement stays quiet until a search runs', () {
    expect(
      searchResultsAnnouncement(
        isIdle: true,
        isLoading: false,
        isError: false,
        resultCount: 0,
      ),
      isEmpty,
    );
    expect(
      searchResultsAnnouncement(
        isIdle: false,
        isLoading: true,
        isError: false,
        resultCount: 0,
      ),
      'Searching',
    );
    expect(
      searchResultsAnnouncement(
        isIdle: false,
        isLoading: false,
        isError: false,
        resultCount: 0,
      ),
      'No items found',
    );
    expect(
      searchResultsAnnouncement(
        isIdle: false,
        isLoading: false,
        isError: false,
        resultCount: 3,
      ),
      '3 results found',
    );
  });
}
