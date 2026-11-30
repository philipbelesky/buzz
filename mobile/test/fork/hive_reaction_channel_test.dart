// FORK: fork-only test (see FORK.md).
import 'package:buzz/features/channels/timeline_message.dart';
import 'package:flutter_test/flutter_test.dart';

TimelineMessage _message(List<List<String>> tags) => TimelineMessage(
  id: 'message',
  pubkey: 'author',
  createdAt: 1,
  content: '',
  tags: tags,
);

void main() {
  test('a message with one channel tag gives its channel', () {
    expect(
      _message([
        ['h', 'channel-1'],
        ['p', 'someone'],
      ]).hiveChannelId,
      'channel-1',
    );
  });

  test('a message with no channel tag gives none', () {
    expect(
      _message([
        ['p', 'someone'],
      ]).hiveChannelId,
      isNull,
    );
  });

  test('a message with several channel tags gives none', () {
    expect(
      _message([
        ['h', 'channel-1'],
        ['h', 'channel-2'],
      ]).hiveChannelId,
      isNull,
    );
  });

  test('an empty channel tag gives none', () {
    expect(
      _message([
        ['h', ''],
      ]).hiveChannelId,
      isNull,
    );
  });
}
