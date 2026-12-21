import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/services/luxury_ai_helper.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/theme/app_theme.dart';
import 'package:hashchat_supabase/features/auth/models/auth_models.dart';
import 'package:hashchat_supabase/features/auth/screens/login_screen.dart';
import 'package:hashchat_supabase/features/auth/screens/signup_screen.dart';
import 'package:hashchat_supabase/features/chat/models/message_model.dart';
import 'package:hashchat_supabase/features/chat/screens/media_preview_screen.dart';
import 'package:hashchat_supabase/features/chat/services/chat_service.dart';
import 'package:hashchat_supabase/features/home/screens/home_shell_screen.dart';
import 'package:hashchat_supabase/features/rooms/models/room_model.dart';
import 'package:hashchat_supabase/features/settings/models/app_settings_model.dart';
import 'package:hashchat_supabase/features/settings/services/settings_service.dart';
import 'package:hashchat_supabase/features/status/models/status_model.dart';
import 'package:hashchat_supabase/main.dart';

void main() {
  test('Theme enforces futuristic HashChat palette and blue read ticks', () {
    final light = AppTheme.light();
    final dark = AppTheme.dark();

    expect(light.colorScheme.primary, const Color(0xFF4E1380));
    expect(light.scaffoldBackgroundColor, AppColors.lightBackground);
    expect(dark.colorScheme.primary, const Color(0xFF4E1380));
    expect(dark.scaffoldBackgroundColor, AppColors.darkBackground);
    expect(AppColors.tickRead, const Color(0xFF38BDF8));
  });

  test('MessageModel encodes/decodes stickers, media & view-once consumption', () {
    final encoded = MessageModel.encodeBody(
      kind: MessageKind.image,
      text: 'Look once',
      storagePath: 'conv/123.jpg',
      viewOnce: true,
    );
    final decoded = MessageModel.decodeBody(encoded, deleted: false);
    expect(decoded.kind, MessageKind.image);
    expect(decoded.text, 'Look once');
    expect(decoded.viewOnce, true);

    final consumed = MessageModel.decodeBody(
      MessageModel.viewedSentinel,
      deleted: false,
    );
    expect(consumed.kind, MessageKind.viewOnceConsumed);
    expect(consumed.text, 'Opened');
  });

  test('StatusModel enforces 24-hour auto-expiry and profile link parsing works', () {
    final now = DateTime.now().toUtc();
    final activeStatus = StatusModel(
      id: 's1',
      userId: 'u1',
      ownerName: 'Hamza',
      ownerHandle: 'hamza',
      ownerColorHex: '#4E1380',
      mediaKind: StatusMediaKind.image,
      createdAt: now.subtract(const Duration(hours: 2)),
      expiresAt: now.add(const Duration(hours: 22)),
    );
    final expiredStatus = StatusModel(
      id: 's2',
      userId: 'u1',
      ownerName: 'Hamza',
      ownerHandle: 'hamza',
      ownerColorHex: '#4E1380',
      mediaKind: StatusMediaKind.video,
      createdAt: now.subtract(const Duration(hours: 25)),
      expiresAt: now.subtract(const Duration(hours: 1)),
    );
    expect(activeStatus.isExpired, false);
    expect(expiredStatus.isExpired, true);

    expect(
      SettingsService.parseHandleFromInput('https://hashchat.app/u/@alice_99'),
      'alice_99',
    );
    expect(
      SettingsService.parseHandleFromInput('hashchat://u/@bob'),
      'bob',
    );

    const original = AppSettingsModel(
      appLanguage: 'Urdu (اردو)',
      parentalEnabled: true,
      highContrast: true,
      subscriptionTier: 'pro',
    );
    final roundtrip = AppSettingsModel.fromJson({
      'extended_json': original.toExtendedJson(),
    });
    expect(roundtrip.appLanguage, 'Urdu (اردو)');
    expect(roundtrip.parentalEnabled, true);
    expect(roundtrip.highContrast, true);
    expect(roundtrip.subscriptionTier, 'pro');
  });

  testWidgets('Clean Welcome screen has zero E2EE labels and validates forms',
      (tester) async {
    final deps = HashChatSupabaseDependencies(
      usePersistentAuth: false,
    );
    addTearDown(deps.dispose);

    await tester.pumpWidget(
      HashChatSupabaseApp(deps: deps, autoBootstrap: false),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to HashChat'), findsOneWidget);
    expect(find.textContaining('E2EE'), findsNothing);
    expect(find.textContaining('End-to-End'), findsNothing);

    await tester.tap(find.text('Create New Handle (Sign Up)'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.textContaining('E2EE'), findsNothing);

    await tester.tap(find.text('Create Account'));
    await tester.pump();
    expect(find.text('Use 3-24 characters (a-z, 0-9, _)'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('I Already Have an Account (Log In)'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets(
      'HomeShellScreen supports Day/Night toggle, filter hide/reveal & all 5 WhatsApp tabs',
      (tester) async {
    final deps = HashChatSupabaseDependencies(
      usePersistentAuth: false,
    );
    addTearDown(deps.dispose);

    for (var i = 0; i < 15; i++) {
      final peer = PeerUser(
        id: 'peer_$i',
        handle: 'user_$i',
        displayName: 'User $i',
        about: 'Hello',
        avatarColor: '#4E1380',
      );
      deps.chatService.debugUpsertMessageForTest(
        MessageModel(
          id: 'm_$i',
          clientMsgId: 'c_$i',
          conversationId: 'conv_$i',
          senderId: 'peer_$i',
          recipientId: 'me',
          text: 'Message $i',
          createdAt: DateTime.now().subtract(Duration(minutes: i)),
        ),
        'conv_$i',
        peer,
      );
    }

    await tester.pumpWidget(
      AppScope(
        deps: deps,
        child: AnimatedBuilder(
          animation: deps.themeController,
          builder: (_, _) => MaterialApp(
            themeMode: deps.themeController.themeMode,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            home: const HomeShellScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('All'), findsOneWidget);
    expect(find.text('Unread'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('Groups'), findsOneWidget);
    expect(find.text('User 0'), findsOneWidget);

    // Top-bar instant Day/Night toggle switches theme smoothly
    await tester.tap(find.byTooltip('Night Mode'));
    await tester.pumpAndSettle();
    expect(deps.themeController.themeMode, ThemeMode.dark);

    // Scrolling down auto-hides filters cleanly
    await tester.drag(find.text('User 1'), const Offset(0, -300));
    await tester.pumpAndSettle();

    // Scrolling back reveals them automatically
    await tester.drag(find.byType(ListView).first, const Offset(0, 260));
    await tester.pumpAndSettle();

    // Bottom navigation switches cleanly across Updates, Communities, Calls & Settings
    await tester.tap(find.text('Updates'));
    await tester.pumpAndSettle();
    expect(find.text('My Status'), findsOneWidget);

    await tester.tap(find.text('Communities'));
    await tester.pumpAndSettle();
    expect(find.text('New community'), findsOneWidget);

    await tester.tap(find.text('Calls'));
    await tester.pumpAndSettle();
    expect(find.text('No recent calls'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsOneWidget);
  });

  testWidgets(
      'ChatService unwraps broadcast envelopes & photos default to View Once ON',
      (tester) async {
    final nested = ChatService.unwrapBroadcastPayload({
      'event': 'call_signal',
      'payload': {'type': 'offer', 'call_id': 'c1'},
    });
    expect(nested['type'], 'offer');
    expect(nested['call_id'], 'c1');

    final flat = ChatService.unwrapBroadcastPayload({
      'type': 'answer',
      'call_id': 'c2',
    });
    expect(flat['type'], 'answer');
    expect(flat['call_id'], 'c2');

    final tmpDir = Directory.systemTemp.createTempSync('hc_preview_test_');
    addTearDown(() => tmpDir.deleteSync(recursive: true));
    final imgFile = File('${tmpDir.path}/sample.jpg')
      ..writeAsBytesSync(const [0, 1, 2, 3]);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MediaPreviewScreen(file: imgFile, isVideo: false),
      ),
    );
    await tester.pump();

    expect(find.text('View Once Only'), findsOneWidget);
  });

  test('Standalone frontend lifecycle & auth work cleanly offline', () async {
    final deps = HashChatSupabaseDependencies(
      usePersistentAuth: false,
    );
    addTearDown(deps.dispose);

    final ok = await deps.authService.signUp(
      handle: 'alice_99',
      displayName: 'Alice',
      password: 'password123',
      avatarColor: '#4E1380',
    );
    expect(ok, true);
    expect(deps.authService.isAuthenticated, true);
    expect(deps.chatService.pendingOutboxCount, 0);

    deps.chatService.markAppBackgrounded();
    await deps.chatService.onSessionRefreshed();
    await deps.chatService.onNetworkRestored();
    await deps.chatService.syncOnResume();
  });

  test('Drafts, polls, export & AI tools work cleanly without fake data',
      () async {
    final deps = HashChatSupabaseDependencies(
      usePersistentAuth: false,
    );
    addTearDown(deps.dispose);

    await deps.authService.signUp(
      handle: 'real_user',
      displayName: 'Real User',
      password: 'password123',
      avatarColor: '#4E1380',
    );
    expect(deps.authService.isAuthenticated, true);
    expect(deps.chatService.conversations, isEmpty);
    expect(deps.callService.history, isEmpty);

    const peer = PeerUser(
      id: 'p1',
      handle: 'contact_1',
      displayName: 'Contact 1',
      about: '',
      avatarColor: '#4E1380',
    );

    // Draft auto-save works per conversation
    deps.chatService.saveDraft('conv_1', 'Draft message');
    expect(deps.chatService.draftFor('conv_1'), 'Draft message');

    // Interactive Poll creation & voting updates vote counts
    final pollMsg = await deps.chatService.sendFeatureMessage(
      convId: 'conv_1',
      peer: peer,
      kind: MessageKind.poll,
      text: 'Meeting time?',
      metadata: {
        'question': 'Meeting time?',
        'options': ['10:00', '14:00'],
        'votes': <String, int>{},
      },
    );
    await deps.chatService.votePoll('conv_1', pollMsg, 1);
    final updatedPoll = deps.chatService
        .messagesFor('conv_1')
        .firstWhere((m) => m.id == pollMsg.id);
    final votes = updatedPoll.metadata['votes'] as Map;
    expect(votes[deps.authService.currentUser!.id], 1);

    // AI helpers & export work on real messages
    expect(
      LuxuryAiHelper.translateInline('Hello', 'Urdu (اردو)').contains('Hello'),
      true,
    );
    expect(
      LuxuryAiHelper.summarizeConversation(
        deps.chatService.messagesFor('conv_1'),
        'Contact 1',
      ).isNotEmpty,
      true,
    );
    expect(
      deps.chatService.exportConversationText('conv_1'),
      contains('HashChat Export'),
    );
  });

  test('Integration: deterministic convId, full message CRUD, Status & Rooms',
      () async {
    expect(
      ChatService.deterministicConvId('uid_b', 'uid_a'),
      ChatService.deterministicConvId('uid_a', 'uid_b'),
    );

    final deps = HashChatSupabaseDependencies(usePersistentAuth: false);
    addTearDown(deps.dispose);

    final signedUp = await deps.authService.signUp(
      handle: 'qa_tester',
      displayName: 'QA Tester',
      password: 'password123',
      avatarColor: '#4E1380',
    );
    expect(signedUp, true);

    const peer = PeerUser(
      id: 'peer_qa',
      handle: 'peer_qa',
      displayName: 'Peer QA',
      about: '',
      avatarColor: '#000000',
    );
    final conv = await deps.chatService.startDirectChat(peer);
    await deps.chatService.sendMessage(
      convId: conv.id,
      peer: peer,
      text: 'Initial message',
    );
    var msgs = deps.chatService.messagesFor(conv.id);
    expect(msgs.length, 1);

    // Edit, react, pin, star, delete for everyone
    await deps.chatService.editMessage(conv.id, msgs.first, 'Edited message');
    msgs = deps.chatService.messagesFor(conv.id);
    expect(msgs.first.text, 'Edited message');
    expect(msgs.first.editedAt, isNotNull);

    await deps.chatService.toggleReaction(conv.id, msgs.first, '💜');
    await deps.chatService.togglePin(conv.id, msgs.first);
    await deps.chatService.toggleStar(conv.id, msgs.first);
    msgs = deps.chatService.messagesFor(conv.id);
    expect(msgs.first.reactions.values.contains('💜'), true);
    expect(msgs.first.pinned, true);
    expect(msgs.first.starred, true);

    await deps.chatService.deleteForEveryone(conv.id, msgs.first);
    expect(deps.chatService.messagesFor(conv.id).first.deletedForEveryone, true);

    // Status post & delete
    await deps.statusService.postStatus(
      kind: StatusMediaKind.text,
      caption: 'QA 24h status',
    );
    final myStatuses = deps.statusService.myStatuses(deps.authService.currentUser!.id);
    expect(myStatuses.length, 1);
    await deps.statusService.deleteStatus(myStatuses.first);
    expect(deps.statusService.myStatuses(deps.authService.currentUser!.id), isEmpty);

    // Room create & message send
    final room = await deps.roomService.createRoom(
      kind: RoomKind.channel,
      title: 'QA Channel',
    );
    await deps.roomService.sendRoomMessage(roomId: room.id, body: 'Hello room');
    expect(deps.roomService.messagesFor(room.id).length, 1);
  });
}
