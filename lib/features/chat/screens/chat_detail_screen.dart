import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/services/luxury_ai_helper.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/auth/models/auth_models.dart';
import 'package:hashchat_supabase/features/calls/screens/call_screen.dart';
import 'package:hashchat_supabase/features/chat/models/message_model.dart';
import 'package:hashchat_supabase/features/chat/screens/contact_info_screen.dart';
import 'package:hashchat_supabase/features/chat/screens/media_preview_screen.dart';
import 'package:hashchat_supabase/features/chat/screens/media_viewer_screen.dart';
import 'package:hashchat_supabase/features/chat/widgets/chat_input_bar.dart';
import 'package:hashchat_supabase/features/chat/widgets/emoji_sticker_picker.dart';
import 'package:hashchat_supabase/features/chat/widgets/message_actions_sheet.dart';
import 'package:hashchat_supabase/features/chat/widgets/message_bubble.dart';
import 'package:hashchat_supabase/features/chat/widgets/reply_preview_banner.dart';
import 'package:hashchat_supabase/features/chat/widgets/typing_indicator.dart';

class ChatDetailScreen extends StatefulWidget {
  const ChatDetailScreen({
    super.key,
    required this.conversationId,
    required this.initialPeer,
    this.initialSearchMode = false,
  });

  final String conversationId;
  final PeerUser initialPeer;
  final bool initialSearchMode;

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final _inputCtrl = TextEditingController();
  final _inputFocus = FocusNode();
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  final _picker = ImagePicker();

  bool _hasText = false;
  bool _searching = false;
  bool _showEmojiStickerPicker = false;
  int _pickerInitialTab = 0;
  bool _sendingMedia = false;
  bool _silentMode = false;
  bool _showScrollDown = false;
  String _translateLang = 'Off';
  final Set<String> _selectedMsgIds = {};
  String _searchQuery = '';
  MessageModel? _replyTo;
  MessageModel? _editingMsg;
  Timer? _typingStopTimer;
  int _lastMsgCount = 0;

  @override
  void initState() {
    super.initState();
    _searching = widget.initialSearchMode;
    _inputFocus.addListener(() {
      if (_inputFocus.hasFocus && _showEmojiStickerPicker) {
        setState(() => _showEmojiStickerPicker = false);
      }
    });
    _scrollCtrl.addListener(() {
      final farFromBottom = _scrollCtrl.hasClients && _scrollCtrl.offset > 220;
      if (farFromBottom != _showScrollDown && mounted) {
        setState(() => _showScrollDown = farFromBottom);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final deps = AppScope.of(context);
      deps.chatService.setActiveConversation(widget.conversationId);
      deps.chatService.loadMessages(widget.conversationId);
      final draft = deps.chatService.draftFor(widget.conversationId);
      if (draft.isNotEmpty && mounted) {
        _inputCtrl.text = draft;
        setState(() => _hasText = true);
      }
    });
  }

  @override
  void dispose() {
    _typingStopTimer?.cancel();
    _inputCtrl.dispose();
    _inputFocus.dispose();
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onInputChanged(String val) {
    final nonEmpty = val.trim().isNotEmpty;
    if (nonEmpty != _hasText) setState(() => _hasText = nonEmpty);
    final deps = AppScope.of(context);
    deps.chatService.saveDraft(widget.conversationId, val);
    final peer =
        deps.chatService.peerForConversation(widget.conversationId) ??
            widget.initialPeer;
    if (nonEmpty) {
      deps.chatService.sendTyping(widget.conversationId, peer.id, true);
      _typingStopTimer?.cancel();
      _typingStopTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) {
          deps.chatService.sendTyping(widget.conversationId, peer.id, false);
        }
      });
    } else {
      deps.chatService.sendTyping(widget.conversationId, peer.id, false);
    }
  }

  Future<void> _send() async {
    final deps = AppScope.of(context);
    final peer =
        deps.chatService.peerForConversation(widget.conversationId) ??
            widget.initialPeer;
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;

    _inputCtrl.clear();
    setState(() => _hasText = false);
    unawaited(
      deps.chatService.sendTyping(widget.conversationId, peer.id, false),
    );

    if (_editingMsg != null) {
      final target = _editingMsg!;
      setState(() => _editingMsg = null);
      try {
        await deps.chatService.editMessage(widget.conversationId, target, text);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Edit failed: $e')),
          );
        }
      }
      return;
    }

    final replyId = _replyTo?.id;
    final silent = _silentMode;
    setState(() {
      _replyTo = null;
      _silentMode = false;
    });
    try {
      if (silent) {
        await deps.chatService.sendFeatureMessage(
          convId: widget.conversationId,
          peer: peer,
          kind: MessageKind.text,
          text: text,
          isSilent: true,
          replyToId: replyId,
        );
      } else {
        await deps.chatService.sendMessage(
          convId: widget.conversationId,
          peer: peer,
          text: text,
          replyToId: replyId,
        );
      }
      deps.chatService.saveDraft(widget.conversationId, '');
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send message: $e')),
        );
      }
    }
  }

  String _dateLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('dd MMM yyyy').format(dt);
  }

  Future<void> _sendSticker(HashChatSticker sticker) async {
    final deps = AppScope.of(context);
    final peer =
        deps.chatService.peerForConversation(widget.conversationId) ??
            widget.initialPeer;
    final replyId = _replyTo?.id;
    setState(() => _replyTo = null);
    await deps.chatService.sendRichMessage(
      convId: widget.conversationId,
      peer: peer,
      kind: MessageKind.sticker,
      stickerId: sticker.id,
      text: sticker.label,
      replyToId: replyId,
    );
    _scrollToBottom();
  }

  Future<void> _pickAndSendMedia({
    required ImageSource source,
    required bool isVideo,
  }) async {
    final s = AppScope.of(context).settingsService.settings;
    if (!isVideo && !s.allowPhotoSharing) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo sharing is currently disabled by Admin'),
        ),
      );
      return;
    }
    if (isVideo && !s.allowVideoSharing) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Video sharing is currently disabled by Admin'),
        ),
      );
      return;
    }
    if (kIsWeb) {
      if (isVideo) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Use Video Note in attachments for Web video preview.'),
          ),
        );
        return;
      }
      try {
        final picked = await _picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 70,
          maxWidth: 1080,
        );
        if (picked == null || !mounted) return;
        setState(() => _sendingMedia = true);
        final bytes = await picked.readAsBytes();
        if (!mounted) return;
        final deps = AppScope.of(context);
        final peer =
            deps.chatService.peerForConversation(widget.conversationId) ??
                widget.initialPeer;
        final replyId = _replyTo?.id;
        setState(() => _replyTo = null);
        final uploaded = await deps.mediaService.uploadBytes(
          bytes: bytes,
          folder: 'chat_media/${widget.conversationId}',
          ext: 'jpg',
          contentType: 'image/jpeg',
        );
        await deps.chatService.sendRichMessage(
          convId: widget.conversationId,
          peer: peer,
          kind: MessageKind.image,
          text: '',
          mediaUrl: uploaded.signedUrl,
          storagePath: uploaded.storagePath,
          inlineBase64: uploaded.inlineBase64,
          viewOnce: false,
          replyToId: replyId,
        );
        _scrollToBottom();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not pick photo: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _sendingMedia = false);
      }
      return;
    }
    try {
      final XFile? picked = isVideo
          ? await _picker.pickVideo(
              source: source,
              maxDuration: const Duration(seconds: 45),
            )
          : await _picker.pickImage(
              source: source,
              imageQuality: 68,
              maxWidth: 1080,
            );
      if (picked == null || !mounted) return;

      final file = File(picked.path);
      final previewRes = await Navigator.of(context).push<MediaPreviewResult>(
        MaterialPageRoute(
          builder: (_) => MediaPreviewScreen(file: file, isVideo: isVideo),
        ),
      );
      if (previewRes == null || !mounted) return;

      setState(() => _sendingMedia = true);
      final deps = AppScope.of(context);
      final peer =
          deps.chatService.peerForConversation(widget.conversationId) ??
              widget.initialPeer;
      final cacheKey = DateTime.now().microsecondsSinceEpoch.toString();

      final uploaded = await deps.mediaService.uploadFile(
        file: file,
        conversationId: widget.conversationId,
        ext: isVideo ? 'mp4' : 'jpg',
        contentType: isVideo ? 'video/mp4' : 'image/jpeg',
        cacheKey: cacheKey,
      );

      final replyId = _replyTo?.id;
      setState(() => _replyTo = null);
      await deps.chatService.sendRichMessage(
        convId: widget.conversationId,
        peer: peer,
        kind: isVideo ? MessageKind.video : MessageKind.image,
        text: previewRes.caption,
        mediaUrl: uploaded.signedUrl,
        storagePath: uploaded.storagePath,
        inlineBase64: uploaded.inlineBase64,
        viewOnce: isVideo ? previewRes.viewOnce : true,
        replyToId: replyId,
      );
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingMedia = false);
    }
  }

  Future<void> _sendVoiceNote(File file, int durationSec) async {
    setState(() => _sendingMedia = true);
    try {
      final deps = AppScope.of(context);
      final peer =
          deps.chatService.peerForConversation(widget.conversationId) ??
              widget.initialPeer;
      final uploaded = await deps.mediaService.uploadFile(
        file: file,
        conversationId: widget.conversationId,
        ext: 'm4a',
        contentType: 'audio/mp4',
      );
      final replyId = _replyTo?.id;
      setState(() => _replyTo = null);
      await deps.chatService.sendRichMessage(
        convId: widget.conversationId,
        peer: peer,
        kind: MessageKind.voice,
        mediaUrl: uploaded.signedUrl,
        storagePath: uploaded.storagePath,
        inlineBase64: uploaded.inlineBase64,
        durationSeconds: durationSec,
        replyToId: replyId,
      );
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Voice note failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingMedia = false);
    }
  }

  Future<void> _showAttachmentsSheet() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark ? AppColors.black : AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Wrap(
            alignment: WrapAlignment.spaceEvenly,
            runSpacing: 14,
            children: [
              _AttachAction(
                icon: Icons.photo_library_rounded,
                label: 'Photo',
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndSendMedia(
                    source: ImageSource.gallery,
                    isVideo: false,
                  );
                },
              ),
              _AttachAction(
                icon: Icons.camera_alt_rounded,
                label: 'Camera',
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndSendMedia(
                    source: ImageSource.camera,
                    isVideo: false,
                  );
                },
              ),
              _AttachAction(
                icon: Icons.video_library_rounded,
                label: 'Video',
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndSendMedia(
                    source: ImageSource.gallery,
                    isVideo: true,
                  );
                },
              ),
              _AttachAction(
                icon: Icons.videocam_rounded,
                label: 'Record Video',
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndSendMedia(
                    source: ImageSource.camera,
                    isVideo: true,
                  );
                },
              ),
              _AttachAction(
                icon: Icons.sticky_note_2_rounded,
                label: 'Stickers',
                onTap: () {
                  Navigator.pop(ctx);
                  FocusScope.of(context).unfocus();
                  setState(() {
                    _pickerInitialTab = 1;
                    _showEmojiStickerPicker = true;
                  });
                },
              ),
              _AttachAction(
                icon: Icons.poll_rounded,
                label: 'Poll',
                onTap: () {
                  Navigator.pop(ctx);
                  _openPollCreator();
                },
              ),
              _AttachAction(
                icon: Icons.description_rounded,
                label: 'Document',
                onTap: () {
                  Navigator.pop(ctx);
                  _openDocumentCreator();
                },
              ),
              _AttachAction(
                icon: Icons.location_on_rounded,
                label: 'Location',
                onTap: () {
                  Navigator.pop(ctx);
                  _sendLocation(live: false);
                },
              ),
              _AttachAction(
                icon: Icons.share_location_rounded,
                label: 'Live Loc',
                onTap: () {
                  Navigator.pop(ctx);
                  _sendLocation(live: true);
                },
              ),
              _AttachAction(
                icon: Icons.contact_page_rounded,
                label: 'Contact',
                onTap: () {
                  Navigator.pop(ctx);
                  _openContactShareSheet();
                },
              ),
              _AttachAction(
                icon: Icons.motion_photos_on_rounded,
                label: 'Video Note',
                onTap: () {
                  Navigator.pop(ctx);
                  _sendVideoNote();
                },
              ),
              _AttachAction(
                icon: Icons.schedule_send_rounded,
                label: 'Schedule',
                onTap: () {
                  Navigator.pop(ctx);
                  _openScheduleDialog();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openPollCreator() async {
    final qCtrl = TextEditingController();
    final o1Ctrl = TextEditingController();
    final o2Ctrl = TextEditingController();
    final o3Ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Poll'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: qCtrl,
                decoration: const InputDecoration(labelText: 'Question'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: o1Ctrl,
                decoration: const InputDecoration(labelText: 'Option 1'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: o2Ctrl,
                decoration: const InputDecoration(labelText: 'Option 2'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: o3Ctrl,
                decoration:
                    const InputDecoration(labelText: 'Option 3 (optional)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send Poll'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      final q = qCtrl.text.trim();
      final opts = [o1Ctrl.text.trim(), o2Ctrl.text.trim(), o3Ctrl.text.trim()]
          .where((e) => e.isNotEmpty)
          .toList();
      if (q.isEmpty || opts.length < 2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a question and at least 2 options')),
        );
      } else {
        final deps = AppScope.of(context);
        final peer =
            deps.chatService.peerForConversation(widget.conversationId) ??
                widget.initialPeer;
        await deps.chatService.sendFeatureMessage(
          convId: widget.conversationId,
          peer: peer,
          kind: MessageKind.poll,
          text: q,
          metadata: {'question': q, 'options': opts, 'votes': <String, int>{}},
        );
        _scrollToBottom();
      }
    }
    qCtrl.dispose();
    o1Ctrl.dispose();
    o2Ctrl.dispose();
    o3Ctrl.dispose();
  }

  Future<void> _openDocumentCreator() async {
    try {
      final files = await FilePicker.pickFiles();
      if (files.isEmpty || !mounted) return;
      final picked = files.first;
      final name = picked.name;
      final ext = (picked.extension ?? (name.contains('.') ? name.split('.').last : 'FILE')).toUpperCase();
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      final sizeKb = bytes.length / 1024;
      final fileSize = sizeKb >= 1024
          ? '${(sizeKb / 1024).toStringAsFixed(1)} MB'
          : '${sizeKb.toStringAsFixed(0)} KB';

      setState(() => _sendingMedia = true);
      final deps = AppScope.of(context);
      final peer =
          deps.chatService.peerForConversation(widget.conversationId) ??
              widget.initialPeer;
      String? mediaUrl;
      String? storagePath;
      if (bytes.isNotEmpty) {
        try {
          final uploaded = await deps.mediaService.uploadBytes(
            bytes: bytes,
            folder: 'chat_media/${widget.conversationId}',
            ext: ext.toLowerCase(),
            contentType: 'application/octet-stream',
          );
          mediaUrl = uploaded.signedUrl;
          storagePath = uploaded.storagePath;
        } catch (_) {}
      }

      await deps.chatService.sendFeatureMessage(
        convId: widget.conversationId,
        peer: peer,
        kind: MessageKind.document,
        text: name,
        metadata: {
          'fileName': name,
          'fileSize': fileSize,
          'ext': ext,
          'url': ?mediaUrl,
          'storagePath': ?storagePath,
        },
      );
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick file: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingMedia = false);
    }
  }

  Future<void> _sendLocation({required bool live}) async {
    final locCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(live ? 'Share Live Location' : 'Share Location'),
        content: TextField(
          controller: locCtrl,
          decoration: const InputDecoration(
            labelText: 'Location name or address',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Share'),
          ),
        ],
      ),
    );
    if (ok == true && locCtrl.text.trim().isNotEmpty && mounted) {
      final deps = AppScope.of(context);
      final peer = deps.chatService.peerForConversation(widget.conversationId) ??
          widget.initialPeer;
      await deps.chatService.sendFeatureMessage(
        convId: widget.conversationId,
        peer: peer,
        kind: MessageKind.location,
        text: locCtrl.text.trim(),
        metadata: {'live': live, 'coords': ''},
      );
      _scrollToBottom();
    }
    locCtrl.dispose();
  }

  Future<void> _openContactShareSheet() async {
    final deps = AppScope.of(context);
    final peers = deps.chatService.conversations.map((c) => c.peer).toList();
    if (peers.isEmpty) return;
    final chosen = await showModalBottomSheet<PeerUser>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(12),
          children: [
            const LuxurySectionLabel('Share Contact Card'),
            for (final p in peers)
              ListTile(
                leading: UserAvatar(
                  displayName: p.displayName,
                  colorHex: p.avatarColor,
                  radius: 20,
                ),
                title: Text(p.displayName),
                subtitle: Text('@${p.handle}'),
                onTap: () => Navigator.pop(ctx, p),
              ),
          ],
        ),
      ),
    );
    if (chosen != null && mounted) {
      final peer =
          deps.chatService.peerForConversation(widget.conversationId) ??
              widget.initialPeer;
      await deps.chatService.sendFeatureMessage(
        convId: widget.conversationId,
        peer: peer,
        kind: MessageKind.contact,
        text: chosen.displayName,
        metadata: {
          'contactName': chosen.displayName,
          'contactHandle': chosen.handle,
        },
      );
      _scrollToBottom();
    }
  }

  Future<void> _sendVideoNote() async {
    final deps = AppScope.of(context);
    final peer = deps.chatService.peerForConversation(widget.conversationId) ??
        widget.initialPeer;
    await deps.chatService.sendFeatureMessage(
      convId: widget.conversationId,
      peer: peer,
      kind: MessageKind.videoNote,
      text: 'Video note',
      durationSeconds: 14,
    );
    _scrollToBottom();
  }

  Future<void> _openScheduleDialog() async {
    final msgCtrl = TextEditingController(text: _inputCtrl.text.trim());
    var minsAhead = 30;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Schedule Message'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: msgCtrl,
                decoration: const InputDecoration(labelText: 'Message text'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [15, 30, 60, 120].map((m) {
                  return ChoiceChip(
                    label: Text('In ${m}m'),
                    selected: minsAhead == m,
                    onSelected: (_) => setLocal(() => minsAhead = m),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Schedule'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && msgCtrl.text.trim().isNotEmpty && mounted) {
      final deps = AppScope.of(context);
      final peer =
          deps.chatService.peerForConversation(widget.conversationId) ??
              widget.initialPeer;
      _inputCtrl.clear();
      setState(() => _hasText = false);
      await deps.chatService.sendFeatureMessage(
        convId: widget.conversationId,
        peer: peer,
        kind: MessageKind.text,
        text: msgCtrl.text.trim(),
        scheduledFor: DateTime.now().add(Duration(minutes: minsAhead)),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Scheduled for $minsAhead minutes from now')),
        );
      }
    }
    msgCtrl.dispose();
  }

  Future<void> _openForwardSheet(List<MessageModel> msgs) async {
    final deps = AppScope.of(context);
    final convs = deps.chatService.conversations;
    final target = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(12),
          children: [
            LuxurySectionLabel('Forward ${msgs.length} Message(s) To'),
            for (final c in convs)
              ListTile(
                leading: UserAvatar(
                  displayName: c.peer.displayName,
                  colorHex: c.peer.avatarColor,
                  radius: 20,
                ),
                title: Text(c.peer.displayName),
                subtitle: Text('@${c.peer.handle}'),
                onTap: () => Navigator.pop(ctx, c.id),
              ),
          ],
        ),
      ),
    );
    if (target != null && mounted) {
      final targetConv = convs.firstWhere((c) => c.id == target);
      await deps.chatService.forwardMessages(
        messages: msgs,
        targetConvId: targetConv.id,
        targetPeer: targetConv.peer,
      );
      setState(() => _selectedMsgIds.clear());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Forwarded to ${targetConv.peer.displayName}')),
        );
      }
    }
  }

  Future<void> _openAiToolsSheet(
    List<MessageModel> allMsgs,
    String peerName,
  ) async {
    final summary = LuxuryAiHelper.summarizeConversation(allMsgs, peerName);
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const LuxurySectionLabel(
                'AI Chat Summary',
                padding: EdgeInsets.only(bottom: 10),
              ),
              LuxuryCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: summary
                      .map(
                        (line) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text('• $line', style: const TextStyle(fontSize: 13)),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 14),
              const LuxurySectionLabel(
                'Live In-Chat Auto-Translate',
                padding: EdgeInsets.only(bottom: 8),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: LuxuryAiHelper.supportedLanguages.map((lang) {
                  return ChoiceChip(
                    label: Text(lang),
                    selected: _translateLang == lang,
                    onSelected: (_) {
                      setState(() => _translateLang = lang);
                      Navigator.pop(ctx);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _startCall(PeerUser peer, {required bool isVideo}) async {
    final deps = AppScope.of(context);
    if (!deps.settingsService.settings.allowCalling) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Calling service is currently unavailable by Admin'),
        ),
      );
      return;
    }
    final started = await deps.callService.startCall(
      peer: peer,
      conversationId: widget.conversationId,
      isVideo: isVideo,
    );
    if (!mounted) return;
    if (started) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const CallScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            deps.callService.lastError ?? 'Could not start call',
          ),
        ),
      );
    }
  }

  Future<void> _confirmDeleteMessage(MessageModel msg) async {
    final deps = AppScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete message?'),
        content: const Text(
          'Are you sure you want to delete this message for everyone?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.purplePrimary,
              foregroundColor: AppColors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await deps.chatService.deleteForEveryone(widget.conversationId, msg);
    }
  }

  void _openMediaMessage(MessageModel msg) {
    final deps = AppScope.of(context);
    final meId = deps.authService.currentUser?.id ?? '';
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MediaViewerScreen(
          message: msg,
          onViewedConsume: (msg.viewOnce && msg.senderId != meId)
              ? () => deps.chatService
                  .consumeViewOnceMessage(widget.conversationId, msg)
              : null,
        ),
      ),
    );
  }

  void _togglePicker() {
    if (_showEmojiStickerPicker) {
      setState(() => _showEmojiStickerPicker = false);
      _inputFocus.requestFocus();
    } else {
      _inputFocus.unfocus();
      setState(() {
        _pickerInitialTab = 0;
        _showEmojiStickerPicker = true;
      });
    }
  }

  void _insertEmoji(String emoji) {
    final text = _inputCtrl.text;
    final sel = _inputCtrl.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    final updated = text.replaceRange(start, end, emoji);
    _inputCtrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
    _onInputChanged(updated);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          0.0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _statusSubtitle(PeerUser peer, bool isTyping) {
    if (isTyping) return 'typing...';
    if (peer.isOnline) return 'online';
    if (peer.lastSeenAt != null) {
      return 'last seen ${DateFormat('HH:mm').format(peer.lastSeenAt!)}';
    }
    return '@${peer.handle}';
  }

  Color _wallpaperColor(bool isDark, String style) {
    if (style == 'royal') {
      return AppColors.purplePrimary.withValues(alpha: isDark ? 0.24 : 0.10);
    }
    if (style == 'obsidian') {
      return isDark
          ? AppColors.black
          : AppColors.black.withValues(alpha: 0.04);
    }
    return isDark ? AppColors.darkChatWallpaper : AppColors.lightChatWallpaper;
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final meId = deps.authService.currentUser?.id ?? '';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: !_showEmojiStickerPicker,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _showEmojiStickerPicker) {
          setState(() => _showEmojiStickerPicker = false);
          return;
        }
        deps.chatService.setActiveConversation(null);
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([deps.chatService, deps.settingsService]),
        builder: (context, _) {
          final peer =
              deps.chatService.peerForConversation(widget.conversationId) ??
                  widget.initialPeer;
          final shownName = deps.settingsService.displayNameFor(peer);
          final isTyping = deps.chatService.isPeerTyping(widget.conversationId);
          final allMsgs = deps.chatService.messagesFor(widget.conversationId);
          final msgById = {for (final m in allMsgs) m.id: m};
          final pinned = allMsgs.where((m) => m.pinned).toList();
          final isBlocked = deps.settingsService.isBlocked(peer.id);
          final isMuted =
              deps.settingsService.isConversationMuted(widget.conversationId);
          final settings = deps.settingsService.settings;

          final displayed = _searchQuery.isEmpty
              ? allMsgs
              : allMsgs
                  .where(
                    (m) => m.listPreviewText
                        .toLowerCase()
                        .contains(_searchQuery.toLowerCase()),
                  )
                  .toList();

          if (displayed.length > _lastMsgCount) {
            _lastMsgCount = displayed.length;
            _scrollToBottom();
          }

          final inSelection = _selectedMsgIds.isNotEmpty;
          return Scaffold(
            backgroundColor: _wallpaperColor(isDark, settings.wallpaperStyle),
            appBar: inSelection
                ? AppBar(
                    leading: IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => setState(() => _selectedMsgIds.clear()),
                    ),
                    title: Text('${_selectedMsgIds.length} selected'),
                    actions: [
                      IconButton(
                        tooltip: 'Forward',
                        icon: const Icon(Icons.shortcut_rounded),
                        onPressed: () {
                          final picked = allMsgs
                              .where((m) => _selectedMsgIds.contains(m.id))
                              .toList();
                          _openForwardSheet(picked);
                        },
                      ),
                      IconButton(
                        tooltip: 'Star',
                        icon: const Icon(Icons.star_rounded),
                        onPressed: () async {
                          final picked = allMsgs
                              .where((m) => _selectedMsgIds.contains(m.id))
                              .toList();
                          for (final m in picked) {
                            await deps.chatService
                                .toggleStar(widget.conversationId, m);
                          }
                          if (mounted) setState(() => _selectedMsgIds.clear());
                        },
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () async {
                          final picked = allMsgs
                              .where((m) => _selectedMsgIds.contains(m.id))
                              .toList();
                          await deps.chatService.deleteMultipleMessages(
                            widget.conversationId,
                            picked,
                          );
                          if (mounted) setState(() => _selectedMsgIds.clear());
                        },
                      ),
                    ],
                  )
                : AppBar(
              titleSpacing: 0,
              title: _searching
                  ? TextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      onChanged: (v) => setState(() => _searchQuery = v.trim()),
                      decoration: const InputDecoration(
                        hintText: 'Search in chat...',
                        border: InputBorder.none,
                        filled: false,
                      ),
                    )
                  : InkWell(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ContactInfoScreen(
                              peer: peer,
                              conversationId: widget.conversationId,
                            ),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          UserAvatar(
                            displayName: shownName,
                            colorHex: peer.avatarColor,
                            radius: 19,
                            showOnlineDot: true,
                            isOnline: peer.isOnline,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        shownName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    const Icon(
                                      Icons.verified_rounded,
                                      size: 15,
                                      color: AppColors.cyberCyan,
                                    ),
                                  ],
                                ),
                                Text(
                                  _statusSubtitle(peer, isTyping),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isTyping || peer.isOnline
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: isTyping
                                        ? AppColors.cyberCyan
                                        : (peer.isOnline
                                            ? AppColors.onlineDot
                                            : (isDark
                                                ? AppColors.darkTextSecondary
                                                : AppColors.lightTextSecondary)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
              actions: [
                if (!_searching) ...[
                  IconButton(
                    tooltip: 'AI Summary & Translate',
                    onPressed: () => _openAiToolsSheet(allMsgs, shownName),
                    icon: Icon(
                      Icons.auto_awesome_rounded,
                      color: _translateLang != 'Off'
                          ? AppColors.purpleBright
                          : null,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Voice call',
                    onPressed: isBlocked
                        ? null
                        : () => _startCall(peer, isVideo: false),
                    icon: const Icon(Icons.call_rounded),
                  ),
                  IconButton(
                    tooltip: 'Video call',
                    onPressed: isBlocked
                        ? null
                        : () => _startCall(peer, isVideo: true),
                    icon: const Icon(Icons.videocam_rounded),
                  ),
                ],
                IconButton(
                  tooltip: _searching ? 'Close search' : 'Search in chat',
                  icon: Icon(
                    _searching ? Icons.close_rounded : Icons.search_rounded,
                  ),
                  onPressed: () {
                    setState(() {
                      _searching = !_searching;
                      if (!_searching) {
                        _searchQuery = '';
                        _searchCtrl.clear();
                      }
                    });
                  },
                ),
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'info') {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ContactInfoScreen(
                            peer: peer,
                            conversationId: widget.conversationId,
                          ),
                        ),
                      );
                    } else if (val == 'mute') {
                      deps.settingsService
                          .toggleConversationMute(widget.conversationId);
                    } else if (val == 'export') {
                      final text = deps.chatService
                          .exportConversationText(widget.conversationId);
                      Clipboard.setData(ClipboardData(text: text));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Chat backup exported to clipboard'),
                        ),
                      );
                    } else if (val == 'report') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Reported @${peer.handle} for review'),
                        ),
                      );
                    } else if (val == 'block') {
                      deps.settingsService.toggleBlock(meId, peer, !isBlocked);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                        value: 'info', child: Text('View contact')),
                    const PopupMenuItem(
                        value: 'export', child: Text('Export chat backup')),
                    const PopupMenuItem(
                        value: 'report', child: Text('Report spam')),
                    PopupMenuItem(
                      value: 'mute',
                      child: Text(isMuted
                          ? 'Unmute notifications'
                          : 'Mute notifications'),
                    ),
                    PopupMenuItem(
                      value: 'block',
                      child: Text(isBlocked ? 'Unblock user' : 'Block user'),
                    ),
                  ],
                ),
              ],
            ),
            body: FuturisticAmbientBackground(
              baseColor: _wallpaperColor(isDark, settings.wallpaperStyle),
              intensity: 0.7,
              child: Column(
                children: [
                if (pinned.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
                    color: isDark ? AppColors.darkCard : AppColors.purpleTintLight,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.push_pin_rounded,
                          size: 16,
                          color: AppColors.purplePrimary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            pinned.last.listPreviewText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: AppColors.purplePrimary,
                          ),
                          onPressed: () {
                            deps.chatService.togglePin(
                              widget.conversationId,
                              pinned.last,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Message unpinned')),
                            );
                          },
                          child: const Text('Unpin'),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: displayed.isEmpty
                      ? Center(
                          child: Text(
                            'Say hello to @${peer.handle}!',
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollCtrl,
                          reverse: true,
                          padding: const EdgeInsets.only(top: 10, bottom: 8),
                          itemCount: displayed.length + (isTyping ? 1 : 0),
                          itemBuilder: (_, idx) {
                            if (isTyping && idx == 0) {
                              return const TypingIndicatorBubble();
                            }
                            final revOffset = idx - (isTyping ? 1 : 0);
                            final msgIdx = displayed.length - 1 - revOffset;
                            final msg = displayed[msgIdx];
                            final prevMsg =
                                msgIdx > 0 ? displayed[msgIdx - 1] : null;
                            final showDateHeader = prevMsg == null ||
                                prevMsg.createdAt.year != msg.createdAt.year ||
                                prevMsg.createdAt.month != msg.createdAt.month ||
                                prevMsg.createdAt.day != msg.createdAt.day;
                            final isMine = msg.senderId == meId;
                            final bubble = MessageBubble(
                              message: msg,
                              isMine: isMine,
                              peerName: shownName,
                              fontScale: deps.themeController.messageFontScale,
                              replyToMessage: msg.replyToId != null
                                  ? msgById[msg.replyToId!]
                                  : null,
                              selectionMode: inSelection,
                              isSelected: _selectedMsgIds.contains(msg.id),
                              translatedText: _translateLang != 'Off' &&
                                      msg.kind == MessageKind.text
                                  ? LuxuryAiHelper.translateInline(
                                      msg.text,
                                      _translateLang,
                                    )
                                  : null,
                              onTap: () {
                                setState(() {
                                  if (_selectedMsgIds.contains(msg.id)) {
                                    _selectedMsgIds.remove(msg.id);
                                  } else {
                                    _selectedMsgIds.add(msg.id);
                                  }
                                });
                              },
                              onVotePoll: (optIdx) => deps.chatService
                                  .votePoll(widget.conversationId, msg, optIdx),
                              onTranscribeVoice: () {
                                final tr = LuxuryAiHelper.transcribeVoiceNote(
                                  msg.durationSeconds,
                                );
                                deps.chatService.transcribeVoiceNote(
                                  widget.conversationId,
                                  msg,
                                  tr,
                                );
                              },
                              onOpenMedia: () => _openMediaMessage(msg),
                              onSwipeReply: () {
                                setState(() {
                                  _editingMsg = null;
                                  _replyTo = msg;
                                });
                              },
                              onLongPress: () {
                                showMessageActionsSheet(
                                  context,
                                  message: msg,
                                  isMine: isMine,
                                  onReact: (emoji) => deps.chatService
                                      .toggleReaction(
                                          widget.conversationId, msg, emoji),
                                  onReply: () => setState(() {
                                    _editingMsg = null;
                                    _replyTo = msg;
                                  }),
                                  onForward: () => _openForwardSheet([msg]),
                                  onSelect: () => setState(
                                    () => _selectedMsgIds.add(msg.id),
                                  ),
                                  onStar: () => deps.chatService
                                      .toggleStar(widget.conversationId, msg),
                                  onPin: () => deps.chatService
                                      .togglePin(widget.conversationId, msg),
                                  onEdit: isMine &&
                                          msg.kind == MessageKind.text
                                      ? () {
                                          setState(() {
                                            _replyTo = null;
                                            _editingMsg = msg;
                                            _inputCtrl.text = msg.text;
                                            _hasText = true;
                                          });
                                        }
                                      : null,
                                  onDeleteForEveryone: isMine
                                      ? () => _confirmDeleteMessage(msg)
                                      : null,
                                );
                              },
                            );
                            final firstUnreadIdx = displayed.indexWhere(
                              (m) => m.recipientId == meId && m.readAt == null,
                            );
                            final showUnreadBanner =
                                firstUnreadIdx != -1 && msgIdx == firstUnreadIdx;
                            final unreadRemaining = showUnreadBanner
                                ? displayed
                                    .skip(firstUnreadIdx)
                                    .where((m) =>
                                        m.recipientId == meId && m.readAt == null)
                                    .length
                                : 0;
                            if (!showDateHeader && !showUnreadBanner) {
                              return bubble;
                            }
                            return Column(
                              children: [
                                if (showDateHeader)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.darkCard
                                            : AppColors.white
                                                .withValues(alpha: 0.9),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        _dateLabel(msg.createdAt),
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? AppColors.darkTextSecondary
                                              : AppColors.lightTextSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                if (showUnreadBanner)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.purplePrimary
                                            .withValues(alpha: 0.14),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        '$unreadRemaining Unread Message${unreadRemaining == 1 ? '' : 's'}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? AppColors.purpleSoft
                                              : AppColors.purplePrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                bubble,
                              ],
                            );
                          },
                        ),
                ),
                if (_showScrollDown)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 14, bottom: 6),
                      child: Material(
                        color: isDark ? AppColors.darkCard : AppColors.white,
                        shape: const CircleBorder(),
                        elevation: 6,
                        child: IconButton(
                          tooltip: 'Scroll to latest',
                          onPressed: _scrollToBottom,
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: isDark
                                ? AppColors.white
                                : AppColors.purplePrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (_replyTo != null)
                  ReplyPreviewBanner(
                    senderLabel:
                        _replyTo!.senderId == meId ? 'You' : shownName,
                    previewText: _replyTo!.listPreviewText,
                    onCancel: () => setState(() => _replyTo = null),
                  ),
                if (_editingMsg != null)
                  ReplyPreviewBanner(
                    senderLabel: 'Editing message',
                    previewText: _editingMsg!.text,
                    isEditing: true,
                    onCancel: () {
                      _inputCtrl.clear();
                      setState(() {
                        _editingMsg = null;
                        _hasText = false;
                      });
                    },
                  ),
                SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!isBlocked)
                        SizedBox(
                          height: 34,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: FilterChip(
                                  label: Text(
                                    _silentMode ? 'Silent ON' : 'Silent',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  selected: _silentMode,
                                  onSelected: (v) =>
                                      setState(() => _silentMode = v),
                                ),
                              ),
                              if (_hasText)
                                for (final tone in const [
                                  'Executive',
                                  'Warm',
                                  'Concise',
                                ])
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ActionChip(
                                      label: Text(
                                        '✨ $tone',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      onPressed: () {
                                        final rewritten =
                                            LuxuryAiHelper.rewriteTone(
                                          _inputCtrl.text,
                                          tone,
                                        );
                                        _inputCtrl.text = rewritten;
                                        _onInputChanged(rewritten);
                                      },
                                    ),
                                  )
                              else
                                for (final reply
                                    in LuxuryAiHelper.smartRepliesFor(
                                  displayed.isNotEmpty ? displayed.last : null,
                                ))
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ActionChip(
                                      label: Text(
                                        reply,
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      onPressed: () {
                                        _inputCtrl.text = reply;
                                        _onInputChanged(reply);
                                        _send();
                                      },
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ChatInputBar(
                        controller: _inputCtrl,
                        focusNode: _inputFocus,
                        hasText: _hasText,
                        showPicker: _showEmojiStickerPicker,
                        onTogglePicker: _togglePicker,
                        onChanged: _onInputChanged,
                        onSend: _send,
                        onOpenAttachments: _showAttachmentsSheet,
                        onOpenCamera: () => _pickAndSendMedia(
                          source: ImageSource.camera,
                          isVideo: false,
                        ),
                        onVoiceRecorded: _sendVoiceNote,
                        onWebVoiceRecorded: (durationSec) async {
                          final replyId = _replyTo?.id;
                          setState(() => _replyTo = null);
                          await deps.chatService.sendFeatureMessage(
                            convId: widget.conversationId,
                            peer: peer,
                            kind: MessageKind.voice,
                            text: 'Voice note',
                            durationSeconds: durationSec,
                            replyToId: replyId,
                          );
                          _scrollToBottom();
                        },
                        enterIsSend: settings.enterIsSend,
                        isBlocked: isBlocked,
                        isSendingMedia: _sendingMedia,
                      ),
                      if (_showEmojiStickerPicker)
                        EmojiStickerPicker(
                          initialTab: _pickerInitialTab,
                          onEmojiSelected: _insertEmoji,
                          onStickerSelected: _sendSticker,
                        ),
                    ],
                  ),
                ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AttachAction extends StatelessWidget {
  const _AttachAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: SizedBox(
        width: 82,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: AppColors.purplePrimary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: AppColors.white, size: 26),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.white : AppColors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
