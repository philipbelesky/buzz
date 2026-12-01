// FORK: fork-only test (see FORK.md).
import 'package:buzz/features/activity/activity_provider.dart';
import 'package:buzz/features/activity/feed_item.dart';
import 'package:buzz/features/channels/channel.dart';
import 'package:buzz/features/channels/channel_mutes/channel_mutes_provider.dart';
import 'package:buzz/features/channels/channel_mutes/channel_mutes_storage.dart';
import 'package:buzz/features/channels/channels_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

FeedItem _mention(String id, String channelId) => FeedItem(
  id: id,
  kind: 9,
  pubkey: 'other_pk',
  content: 'hi',
  createdAt: 1_700_000_000,
  channelId: channelId,
  channelName: channelId,
  tags: [
    ['p', 'me_pk'],
    ['h', channelId],
  ],
  category: 'mention',
);

class _Feed extends ActivityNotifier {
  @override
  Future<HomeFeedResponse> build() async => HomeFeedResponse(
    mentions: [_mention('in-muted', 'muted'), _mention('in-open', 'open')],
    needsAction: const [],
    activity: const [],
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
  test('Activity leaves out muted channels', () async {
    final container = ProviderContainer(
      overrides: [
        activityProvider.overrideWith(_Feed.new),
        channelsProvider.overrideWith(_NoChannels.new),
        channelMutesProvider.overrideWith(_Mutes.new),
        observedActivityItemsProvider.overrideWithValue([
          _mention('observed-in-muted', 'muted'),
          _mention('observed-in-open', 'open'),
        ]),
      ],
    );
    addTearDown(container.dispose);
    await container.read(channelsProvider.future);
    await container.read(activityProvider.future);

    expect(
      container.read(inboxItemsProvider).expand((row) => row.groupItems),
      everyElement(
        isA<FeedItem>().having((e) => e.channelId, 'channelId', 'open'),
      ),
    );
    expect(
      container
          .read(inboxItemsProvider)
          .expand((row) => row.groupItems)
          .map((e) => e.id),
      containsAll(['in-open', 'observed-in-open']),
    );
    expect(
      container
          .read(observedInboxItemsProvider)
          .expand((row) => row.groupItems)
          .map((e) => e.id),
      ['observed-in-open'],
    );
  });
}
