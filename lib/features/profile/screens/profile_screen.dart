import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/avatar_color_selector.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/profile/screens/profile_qr_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _aboutCtrl;
  final _picker = ImagePicker();
  late String _colorHex;
  String? _avatarB64;
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _aboutCtrl = TextEditingController();
    _colorHex = AppColors.avatarPaletteHex.first;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = AppScope.of(context).authService.currentUser;
    if (user != null && !_seeded) {
      _seeded = true;
      _nameCtrl.text = user.displayName;
      _aboutCtrl.text = user.about;
      _colorHex = AppColors.extractHex(user.avatarColor);
      _avatarB64 = AppColors.extractBase64(user.avatarColor);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _aboutCtrl.dispose();
    super.dispose();
  }

  String get _combinedAvatarSpec =>
      (_avatarB64 != null && _avatarB64!.isNotEmpty)
          ? '$_colorHex|B64:$_avatarB64'
          : _colorHex;

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 58,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() => _avatarB64 = base64Encode(bytes));
      await _save();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not pick photo: $e')),
      );
    }
  }

  Future<void> _showPhotoOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: LuxuryCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ListTile(
                  title: Text(
                    'Profile Photo (DP)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                ListTile(
                  leading: const LuxuryIconBadge(
                    icon: Icons.camera_alt_rounded,
                    gold: true,
                  ),
                  title: const Text('Take Photo with Camera'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickPhoto(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const LuxuryIconBadge(
                    icon: Icons.photo_library_rounded,
                  ),
                  title: const Text('Choose from Gallery'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickPhoto(ImageSource.gallery);
                  },
                ),
                if (_avatarB64 != null && _avatarB64!.isNotEmpty)
                  ListTile(
                    leading: const LuxuryIconBadge(
                      icon: Icons.delete_outline_rounded,
                      danger: true,
                    ),
                    title: const Text('Remove Profile Photo'),
                    onTap: () async {
                      Navigator.of(ctx).pop();
                      setState(() => _avatarB64 = null);
                      await _save();
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    final ok = await AppScope.of(context).profileService.updateProfile(
          displayName: _nameCtrl.text,
          about: _aboutCtrl.text,
          avatarColor: _combinedAvatarSpec,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Profile updated' : 'Failed to update profile'),
        backgroundColor: ok ? AppColors.purplePrimary : AppColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final user = deps.authService.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: FuturisticAmbientBackground(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            LuxuryCard(
              gilded: true,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _showPhotoOptions,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        UserAvatar(
                          displayName: _nameCtrl.text.isEmpty
                              ? (user?.displayName ?? 'U')
                              : _nameCtrl.text,
                          colorHex: _combinedAvatarSpec,
                          radius: 50,
                          isOnline: true,
                          gildedRing: true,
                        ),
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: AppColors.heroGradient,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isDark
                                    ? AppColors.darkCard
                                    : AppColors.lightCard,
                                width: 2.2,
                              ),
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              size: 16,
                              color: AppColors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '@${user?.handle ?? ''}',
                    style: TextStyle(
                      color: isDark
                          ? AppColors.purpleSoft
                          : AppColors.purplePrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: () => _pickPhoto(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Camera'),
                      ),
                      const SizedBox(width: 6),
                      TextButton.icon(
                        onPressed: () => _pickPhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Gallery'),
                      ),
                      if (_avatarB64 != null && _avatarB64!.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        TextButton.icon(
                          onPressed: () async {
                            setState(() => _avatarB64 = null);
                            await _save();
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: const Text('Remove'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (user != null) ...[
              const SizedBox(height: 14),
              LuxuryCard(
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  leading: const LuxuryIconBadge(
                    icon: Icons.qr_code_2_rounded,
                    gold: true,
                    size: 44,
                    iconSize: 22,
                  ),
                  title: const Text(
                    'My Profile QR Code',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('@${user.handle}'),
                  trailing: IconButton(
                    tooltip: 'Copy @handle',
                    icon: const Icon(Icons.copy_rounded, size: 19),
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(text: '@${user.handle}'),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('@handle copied')),
                      );
                    },
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProfileQrScreen()),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            LuxuryCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LuxurySectionLabel(
                    'Signature Crest',
                    padding: EdgeInsets.only(bottom: 10),
                  ),
                  AvatarColorSelector(
                    selectedHex: _colorHex,
                    onSelected: (hex) => setState(() => _colorHex = hex),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _nameCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Display Name',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _aboutCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'About',
                      prefixIcon: Icon(Icons.info_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 22),
                  AnimatedBuilder(
                    animation: deps.profileService,
                    builder: (_, _) => LuxuryButton(
                      label: 'Save Profile',
                      icon: Icons.check_rounded,
                      gold: true,
                      loading: deps.profileService.isSaving,
                      onPressed: deps.profileService.isSaving ? null : _save,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
