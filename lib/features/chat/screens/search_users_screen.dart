import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/auth/models/auth_models.dart';
import 'package:hashchat_supabase/features/chat/screens/chat_detail_screen.dart';

class SearchUsersScreen extends StatefulWidget {
  const SearchUsersScreen({super.key});

  @override
  State<SearchUsersScreen> createState() => _SearchUsersScreenState();
}

class _SearchUsersScreenState extends State<SearchUsersScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  List<PeerUser> _results = [];
  bool _loading = false;
  bool _loadedOnce = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String q) {
    _debounce?.cancel();
    final clean = q.trim().replaceFirst(RegExp(r'^@+'), '');
    if (clean.isEmpty) {
      setState(() {
        _results = [];
        _loading = false;
        _loadedOnce = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () => _runSearch(q));
  }

  Future<void> _runSearch(String q) async {
    final clean = q.trim().replaceFirst(RegExp(r'^@+'), '');
    if (clean.isEmpty) {
      setState(() {
        _results = [];
        _loading = false;
        _loadedOnce = false;
      });
      return;
    }
    setState(() => _loading = true);
    try {
      final list = await AppScope.of(context).chatService.searchUsers(q);
      if (!mounted) return;
      setState(() {
        _results = list;
        _loadedOnce = true;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _openingChat = false;

  Future<void> _openChat(PeerUser peer) async {
    if (_openingChat) return;
    setState(() => _openingChat = true);
    try {
      final deps = AppScope.of(context);
      final conv = await deps.chatService.startDirectChat(peer);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(
            conversationId: conv.id,
            initialPeer: peer,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _openingChat = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open chat: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasQuery =
        _searchCtrl.text.trim().replaceFirst(RegExp(r'^@+'), '').isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _searchCtrl,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _onQueryChanged,
          onSubmitted: _runSearch,
          decoration: const InputDecoration(
            hintText: 'Enter exact @handle...',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
          ),
        ),
        actions: [
          if (_searchCtrl.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                _searchCtrl.clear();
                _onQueryChanged('');
              },
            ),
        ],
      ),
      body: FuturisticAmbientBackground(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.purpleBright),
              )
            : _results.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: LuxuryCard(
                        gilded: true,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const LuxuryIconBadge(
                              icon: Icons.alternate_email_rounded,
                              gold: true,
                              size: 52,
                              iconSize: 24,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              hasQuery && _loadedOnce
                                  ? 'No user found with that exact @handle.\nCheck spelling, letters, and numbers.'
                                  : 'Enter an exact @handle to search.\nFor privacy, only exact @handle matches appear here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    itemCount: _results.length,
                    itemBuilder: (_, i) {
                      final u = _results[i];
                      return LuxuryCard(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          onTap: () => _openChat(u),
                          leading: UserAvatar(
                            displayName: u.displayName,
                            colorHex: u.avatarColor,
                            showOnlineDot: true,
                            isOnline: u.isOnline,
                          ),
                          title: Text(
                            u.displayName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '@${u.handle}${u.about.isNotEmpty ? ' · ${u.about}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const LuxuryIconBadge(
                            icon: Icons.chat_bubble_outline_rounded,
                            gold: true,
                            size: 36,
                            iconSize: 18,
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
