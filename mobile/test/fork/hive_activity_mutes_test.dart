// FORK: fork-only test (see FORK.md).
import 'package:buzz/features/activity/activity_provider.dart';
import 'package:buzz/features/activity/feed_item.dart';
import 'package:buzz/features/activity/inbox_item.dart';
import 'package:buzz/features/channels/channel.dart';
import 'package:buzz/features/channels/channel_mutes/channel_mutes_provider.dart';
import 'package:buzz/features/channels/channel_mutes/channel_mutes_storage.dart';
import 'package:buzz/features/channels/channels_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

FeedItem _item(String id, String channelId, {bool mention = false}) => FeedItem(
  id: id,
  kind: 9,
  pubkey: 'other_pk',
  content: 'hi',
  createdAt: 1_700_000_000,
  channelId: channelId,
  channelName: channelId,
  tags: [
    if (mention) ['p', 'me_pk'],
    ['h', channelId],
    ['e', 'root', '', 'root'],
  ],
  category: mention ? 'mention' : 'activity',
);

Iterable<String> _ids(List<InboxItem> rows) =>
    rows.expand((row) => row.groupItems).map((e) => e.id);

class _Feed extends ActivityNotifier {
  @override
  Future<HomeFeedResponse> build() async => HomeFeedResponse(
    mentions: [_item('mention-in-muted', 'muted', mention: true)],
    needsAction: const [],
    activity: [_item('in-muted', 'muted'), _item('in-open', 'open')],
    agentActivity: const [],
  );
}

class _NoChannels extends ChannelsNotifier {
  @override
  bool get hasLoaded => true;

  @override
  Future<List<Channel>> build() async => const [];
}

class _Mutes extends ChannelMutesNotifier {
  @override
  ChannelMutesState build() => const ChannelMutesState(
    isReady: true,
    store: ChannelMuteStore(
      channels: {
        'muted': ChannelMuteEntry(muted: true, updatedAt: 2),
        'open': ChannelMuteEntry(muted: false, updatedAt: 1),
      },
    ),
  );
}

void main() {
  test('Activity leaves out muted channels but keeps mentions', () async {
    final container = ProviderContainer(
      overrides: [
        activityProvider.overrideWith(_Feed.new),
        channelsProvider.overrideWith(_NoChannels.new),
        channelMutesProvider.overrideWith(_Mutes.new),
        observedActivityItemsProvider.overrideWithValue([
          _item('observed-in-muted', 'muted'),
          _item('observed-in-open', 'open'),
        ]),
      ],
    );
    addTearDown(container.dispose);
    await container.read(channelsProvider.future);
    await container.read(activityProvider.future);

    expect(
      _ids(container.read(inboxItemsProvider)),
      unorderedEquals(['mention-in-muted', 'in-open', 'observed-in-open']),
    );
    expect(_ids(container.read(observedInboxItemsProvider)), [
      'observed-in-open',
    ]);
  });
}
