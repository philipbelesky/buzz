// FORK: fork-only test (see FORK.md).
import 'package:buzz/features/channels/channel.dart';
import 'package:buzz/features/channels/channel_sections/channel_sections_provider.dart';
import 'package:buzz/features/channels/channel_sections/workspace_layout.dart';
import 'package:buzz/features/channels/channels_page.dart';
import 'package:buzz/features/channels/channels_provider.dart';
import 'package:buzz/features/profile/profile_provider.dart';
import 'package:buzz/fork/hive_home.dart';
import 'package:buzz/shared/community/community_icon_provider.dart';
import 'package:buzz/shared/hosted/known_communities_provider.dart';
import 'package:buzz/shared/hosted/known_community_sync_provider.dart';
import 'package:buzz/shared/profile/user_profile.dart';
import 'package:buzz/shared/relay/relay.dart';
import 'package:buzz/shared/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

Channel _channel(String id, String name, {List<String> labels = const []}) =>
    Channel(
      id: id,
      name: name,
      channelType: 'stream',
      visibility: 'private',
      description: '',
      createdBy: 'aabb',
      createdAt: DateTime(2025),
      memberCount: 1,
      isMember: true,
      labels: labels,
    );

final _channels = [
  _channel('team', 'general'),
  _channel('filed-solo', 'Logo sketches', labels: ['buzz.solo']),
  _channel('loose-solo', 'Shopping list', labels: ['buzz.solo']),
];

class _Channels extends ChannelsNotifier {
  @override
  bool get hasLoaded => true;

  @override
  Future<List<Channel>> build() async => _channels;
}

class _Profile extends ProfileNotifier {
  @override
  Future<UserProfile?> build() async =>
      const UserProfile(pubkey: 'aabb', displayName: 'Test');
}

class _Presence extends PresenceNotifier {
  @override
  Future<String> build() async => 'online';
}

class _Lifecycle extends AppLifecycleNotifier {
  @override
  AppLifecycleState build() => AppLifecycleState.resumed;
}

void main() {
  testWidgets('Hive Channels lists Solo chats filed in a workspace', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileProvider.overrideWith(_Profile.new),
          presenceProvider.overrideWith(_Presence.new),
          knownCommunitiesProvider.overrideWith((ref) async => const []),
          knownCommunitySyncProvider.overrideWithValue(null),
          communityIconProvider.overrideWith((ref, relayUrl) async => null),
          appLifecycleProvider.overrideWith(_Lifecycle.new),
          savedPrefsProvider.overrideWithValue(prefs),
          channelsProvider.overrideWith(_Channels.new),
          sidebarLayoutProvider.overrideWithValue(
            WorkspaceLayout.project(
              const [
                WorkspaceSection(id: 'designs', name: 'Designs', order: 0),
              ],
              const {'filed-solo': 'designs'},
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: HiveInventoryScope(
            tab: HiveHomeTab.channels,
            child: ChannelsPage(
              settingsPageBuilder: (_) => const SizedBox(),
              communityInvitePageBuilder: (_) => const SizedBox(),
              communityAppearancePageBuilder: (_) => const SizedBox(),
              onSettingsTransitionProgress: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Designs'), findsOneWidget);
    expect(find.text('Logo sketches'), findsOneWidget);
    expect(find.text('general'), findsOneWidget);
    // Solo's own section stays hidden in Hive, so unfiled Solo chats do too.
    expect(find.text('Shopping list'), findsNothing);
  });
}
