import 'dart:convert';

class AppSettingsModel {
  const AppSettingsModel({
    this.lastSeenVisibility = 'everyone',
    this.aboutVisibility = 'everyone',
    this.readReceipts = true,
    this.themeMode = 'system',
    this.fontSize = 'medium',
    this.notificationsEnabled = true,
    this.wallpaperStyle = 'classic',
    this.enterIsSend = false,
    this.autoDownloadWifi = true,
    // Account sub-settings
    this.securityNotifications = true,
    this.twoStepPin = '',
    this.passkeyEnabled = false,
    // Privacy sub-settings
    this.profilePhotoVisibility = 'everyone',
    this.statusPrivacyMode = 'everyone',
    this.linksVisibility = 'everyone',
    this.defaultDisappearingSeconds = 0,
    this.groupsAddPermission = 'everyone',
    this.silenceUnknownCallers = false,
    this.appLockEnabled = false,
    this.appLockPin = '',
    // Appearance & Chat List sub-settings
    this.bubbleStyle = 'rounded',
    this.compactChatList = false,
    this.keepChatsArchived = true,
    this.customChatLists = const ['Work', 'Family', 'VIP'],
    // Notifications sub-settings
    this.conversationTones = true,
    this.vibrateEnabled = true,
    this.callRingtoneEnabled = true,
    this.messageTone = 'Default Alert',
    this.groupNotifications = true,
    this.groupTone = 'Default Alert',
    this.statusNotifications = true,
    this.reactionNotifications = true,
    this.highPriorityPreviews = true,
    // Storage & Data sub-settings
    this.useLessDataForCalls = false,
    this.mediaUploadQuality = 'standard',
    this.autoDownloadMobile = false,
    this.autoDownloadRoaming = false,
    this.proxyHost = '',
    // Accessibility sub-settings
    this.highContrast = false,
    this.reduceAnimations = false,
    this.largeTouchTargets = false,
    this.voiceCaptionsEnabled = true,
    // Languages sub-settings
    this.appLanguage = 'English',
    this.autoTranslateChats = false,
    // Parental Controls sub-settings
    this.parentalEnabled = false,
    this.parentalPin = '',
    this.restrictUnknownGroupInvites = false,
    this.restrictPublicChannels = false,
    this.safeMediaBlur = false,
    this.blockViewOnceForChild = false,
    this.dailyScreenLimitMinutes = 0,
    // Agents sub-settings
    this.aiAssistantEnabled = true,
    this.agentReplyTone = 'Helpful & Concise',
    this.autoSummarizeUnread = false,
    this.agentShareContext = false,
    // Subscriptions sub-settings
    this.subscriptionTier = 'free',
    this.creatorBadgeEnabled = false,
    // App Updates sub-settings (notification preference only; GitHub pipeline deferred)
    this.autoCheckUpdateNotifications = true,
    this.releaseChannel = 'stable',
    this.ringtoneName = 'Default HashChat Pulse',
    // Remote Admin Feature Flags & Update Info
    this.allowPhotoSharing = true,
    this.allowVideoSharing = true,
    this.allowDarkMode = true,
    this.allowStatuses = true,
    this.allowCalling = true,
    this.adminAnnouncement = '',
    this.latestAppVersion = '1.0.0',
    this.latestApkUrl = '',
    this.latestUpdateNotes = '',
  });

  final String lastSeenVisibility;
  final String aboutVisibility;
  final bool readReceipts;
  final String themeMode;
  final String fontSize;
  final bool notificationsEnabled;
  final String wallpaperStyle;
  final bool enterIsSend;
  final bool autoDownloadWifi;

  // Account
  final bool securityNotifications;
  final String twoStepPin;
  final bool passkeyEnabled;

  // Privacy
  final String profilePhotoVisibility;
  final String statusPrivacyMode;
  final String linksVisibility;
  final int defaultDisappearingSeconds;
  final String groupsAddPermission;
  final bool silenceUnknownCallers;
  final bool appLockEnabled;
  final String appLockPin;

  // Appearance & Chat List
  final String bubbleStyle;
  final bool compactChatList;
  final bool keepChatsArchived;
  final List<String> customChatLists;

  // Notifications
  final bool conversationTones;
  final bool vibrateEnabled;
  final bool callRingtoneEnabled;
  final String messageTone;
  final bool groupNotifications;
  final String groupTone;
  final bool statusNotifications;
  final bool reactionNotifications;
  final bool highPriorityPreviews;

  // Storage & Data
  final bool useLessDataForCalls;
  final String mediaUploadQuality;
  final bool autoDownloadMobile;
  final bool autoDownloadRoaming;
  final String proxyHost;

  // Accessibility
  final bool highContrast;
  final bool reduceAnimations;
  final bool largeTouchTargets;
  final bool voiceCaptionsEnabled;

  // Languages
  final String appLanguage;
  final bool autoTranslateChats;

  // Parental Controls
  final bool parentalEnabled;
  final String parentalPin;
  final bool restrictUnknownGroupInvites;
  final bool restrictPublicChannels;
  final bool safeMediaBlur;
  final bool blockViewOnceForChild;
  final int dailyScreenLimitMinutes;

  // Agents
  final bool aiAssistantEnabled;
  final String agentReplyTone;
  final bool autoSummarizeUnread;
  final bool agentShareContext;

  // Subscriptions
  final String subscriptionTier;
  final bool creatorBadgeEnabled;

  // App Updates & Remote Admin Flags
  final bool autoCheckUpdateNotifications;
  final String releaseChannel;
  final String ringtoneName;
  final bool allowPhotoSharing;
  final bool allowVideoSharing;
  final bool allowDarkMode;
  final bool allowStatuses;
  final bool allowCalling;
  final String adminAnnouncement;
  final String latestAppVersion;
  final String latestApkUrl;
  final String latestUpdateNotes;

  AppSettingsModel copyWith({
    String? lastSeenVisibility,
    String? aboutVisibility,
    bool? readReceipts,
    String? themeMode,
    String? fontSize,
    bool? notificationsEnabled,
    String? wallpaperStyle,
    bool? enterIsSend,
    bool? autoDownloadWifi,
    bool? securityNotifications,
    String? twoStepPin,
    bool? passkeyEnabled,
    String? profilePhotoVisibility,
    String? statusPrivacyMode,
    String? linksVisibility,
    int? defaultDisappearingSeconds,
    String? groupsAddPermission,
    bool? silenceUnknownCallers,
    bool? appLockEnabled,
    String? appLockPin,
    String? bubbleStyle,
    bool? compactChatList,
    bool? keepChatsArchived,
    List<String>? customChatLists,
    bool? conversationTones,
    bool? vibrateEnabled,
    bool? callRingtoneEnabled,
    String? messageTone,
    bool? groupNotifications,
    String? groupTone,
    bool? statusNotifications,
    bool? reactionNotifications,
    bool? highPriorityPreviews,
    bool? useLessDataForCalls,
    String? mediaUploadQuality,
    bool? autoDownloadMobile,
    bool? autoDownloadRoaming,
    String? proxyHost,
    bool? highContrast,
    bool? reduceAnimations,
    bool? largeTouchTargets,
    bool? voiceCaptionsEnabled,
    String? appLanguage,
    bool? autoTranslateChats,
    bool? parentalEnabled,
    String? parentalPin,
    bool? restrictUnknownGroupInvites,
    bool? restrictPublicChannels,
    bool? safeMediaBlur,
    bool? blockViewOnceForChild,
    int? dailyScreenLimitMinutes,
    bool? aiAssistantEnabled,
    String? agentReplyTone,
    bool? autoSummarizeUnread,
    bool? agentShareContext,
    String? subscriptionTier,
    bool? creatorBadgeEnabled,
    bool? autoCheckUpdateNotifications,
    String? releaseChannel,
    String? ringtoneName,
    bool? allowPhotoSharing,
    bool? allowVideoSharing,
    bool? allowDarkMode,
    bool? allowStatuses,
    bool? allowCalling,
    String? adminAnnouncement,
    String? latestAppVersion,
    String? latestApkUrl,
    String? latestUpdateNotes,
  }) {
    return AppSettingsModel(
      lastSeenVisibility: lastSeenVisibility ?? this.lastSeenVisibility,
      aboutVisibility: aboutVisibility ?? this.aboutVisibility,
      readReceipts: readReceipts ?? this.readReceipts,
      themeMode: themeMode ?? this.themeMode,
      fontSize: fontSize ?? this.fontSize,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      wallpaperStyle: wallpaperStyle ?? this.wallpaperStyle,
      enterIsSend: enterIsSend ?? this.enterIsSend,
      autoDownloadWifi: autoDownloadWifi ?? this.autoDownloadWifi,
      securityNotifications:
          securityNotifications ?? this.securityNotifications,
      twoStepPin: twoStepPin ?? this.twoStepPin,
      passkeyEnabled: passkeyEnabled ?? this.passkeyEnabled,
      profilePhotoVisibility:
          profilePhotoVisibility ?? this.profilePhotoVisibility,
      statusPrivacyMode: statusPrivacyMode ?? this.statusPrivacyMode,
      linksVisibility: linksVisibility ?? this.linksVisibility,
      defaultDisappearingSeconds:
          defaultDisappearingSeconds ?? this.defaultDisappearingSeconds,
      groupsAddPermission: groupsAddPermission ?? this.groupsAddPermission,
      silenceUnknownCallers:
          silenceUnknownCallers ?? this.silenceUnknownCallers,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      appLockPin: appLockPin ?? this.appLockPin,
      bubbleStyle: bubbleStyle ?? this.bubbleStyle,
      compactChatList: compactChatList ?? this.compactChatList,
      keepChatsArchived: keepChatsArchived ?? this.keepChatsArchived,
      customChatLists: customChatLists ?? this.customChatLists,
      conversationTones: conversationTones ?? this.conversationTones,
      vibrateEnabled: vibrateEnabled ?? this.vibrateEnabled,
      callRingtoneEnabled: callRingtoneEnabled ?? this.callRingtoneEnabled,
      messageTone: messageTone ?? this.messageTone,
      groupNotifications: groupNotifications ?? this.groupNotifications,
      groupTone: groupTone ?? this.groupTone,
      statusNotifications: statusNotifications ?? this.statusNotifications,
      reactionNotifications:
          reactionNotifications ?? this.reactionNotifications,
      highPriorityPreviews: highPriorityPreviews ?? this.highPriorityPreviews,
      useLessDataForCalls: useLessDataForCalls ?? this.useLessDataForCalls,
      mediaUploadQuality: mediaUploadQuality ?? this.mediaUploadQuality,
      autoDownloadMobile: autoDownloadMobile ?? this.autoDownloadMobile,
      autoDownloadRoaming: autoDownloadRoaming ?? this.autoDownloadRoaming,
      proxyHost: proxyHost ?? this.proxyHost,
      highContrast: highContrast ?? this.highContrast,
      reduceAnimations: reduceAnimations ?? this.reduceAnimations,
      largeTouchTargets: largeTouchTargets ?? this.largeTouchTargets,
      voiceCaptionsEnabled: voiceCaptionsEnabled ?? this.voiceCaptionsEnabled,
      appLanguage: appLanguage ?? this.appLanguage,
      autoTranslateChats: autoTranslateChats ?? this.autoTranslateChats,
      parentalEnabled: parentalEnabled ?? this.parentalEnabled,
      parentalPin: parentalPin ?? this.parentalPin,
      restrictUnknownGroupInvites:
          restrictUnknownGroupInvites ?? this.restrictUnknownGroupInvites,
      restrictPublicChannels:
          restrictPublicChannels ?? this.restrictPublicChannels,
      safeMediaBlur: safeMediaBlur ?? this.safeMediaBlur,
      blockViewOnceForChild:
          blockViewOnceForChild ?? this.blockViewOnceForChild,
      dailyScreenLimitMinutes:
          dailyScreenLimitMinutes ?? this.dailyScreenLimitMinutes,
      aiAssistantEnabled: aiAssistantEnabled ?? this.aiAssistantEnabled,
      agentReplyTone: agentReplyTone ?? this.agentReplyTone,
      autoSummarizeUnread: autoSummarizeUnread ?? this.autoSummarizeUnread,
      agentShareContext: agentShareContext ?? this.agentShareContext,
      subscriptionTier: subscriptionTier ?? this.subscriptionTier,
      creatorBadgeEnabled: creatorBadgeEnabled ?? this.creatorBadgeEnabled,
      autoCheckUpdateNotifications:
          autoCheckUpdateNotifications ?? this.autoCheckUpdateNotifications,
      releaseChannel: releaseChannel ?? this.releaseChannel,
      ringtoneName: ringtoneName ?? this.ringtoneName,
      allowPhotoSharing: allowPhotoSharing ?? this.allowPhotoSharing,
      allowVideoSharing: allowVideoSharing ?? this.allowVideoSharing,
      allowDarkMode: allowDarkMode ?? this.allowDarkMode,
      allowStatuses: allowStatuses ?? this.allowStatuses,
      allowCalling: allowCalling ?? this.allowCalling,
      adminAnnouncement: adminAnnouncement ?? this.adminAnnouncement,
      latestAppVersion: latestAppVersion ?? this.latestAppVersion,
      latestApkUrl: latestApkUrl ?? this.latestApkUrl,
      latestUpdateNotes: latestUpdateNotes ?? this.latestUpdateNotes,
    );
  }

  Map<String, dynamic> toExtendedJson() => {
        'wallpaperStyle': wallpaperStyle,
        'enterIsSend': enterIsSend,
        'autoDownloadWifi': autoDownloadWifi,
        'securityNotifications': securityNotifications,
        'twoStepPin': twoStepPin,
        'passkeyEnabled': passkeyEnabled,
        'profilePhotoVisibility': profilePhotoVisibility,
        'statusPrivacyMode': statusPrivacyMode,
        'linksVisibility': linksVisibility,
        'defaultDisappearingSeconds': defaultDisappearingSeconds,
        'groupsAddPermission': groupsAddPermission,
        'silenceUnknownCallers': silenceUnknownCallers,
        'appLockEnabled': appLockEnabled,
        'appLockPin': appLockPin,
        'bubbleStyle': bubbleStyle,
        'compactChatList': compactChatList,
        'keepChatsArchived': keepChatsArchived,
        'customChatLists': customChatLists,
        'conversationTones': conversationTones,
        'vibrateEnabled': vibrateEnabled,
        'callRingtoneEnabled': callRingtoneEnabled,
        'messageTone': messageTone,
        'groupNotifications': groupNotifications,
        'groupTone': groupTone,
        'statusNotifications': statusNotifications,
        'reactionNotifications': reactionNotifications,
        'highPriorityPreviews': highPriorityPreviews,
        'useLessDataForCalls': useLessDataForCalls,
        'mediaUploadQuality': mediaUploadQuality,
        'autoDownloadMobile': autoDownloadMobile,
        'autoDownloadRoaming': autoDownloadRoaming,
        'proxyHost': proxyHost,
        'highContrast': highContrast,
        'reduceAnimations': reduceAnimations,
        'largeTouchTargets': largeTouchTargets,
        'voiceCaptionsEnabled': voiceCaptionsEnabled,
        'appLanguage': appLanguage,
        'autoTranslateChats': autoTranslateChats,
        'parentalEnabled': parentalEnabled,
        'parentalPin': parentalPin,
        'restrictUnknownGroupInvites': restrictUnknownGroupInvites,
        'restrictPublicChannels': restrictPublicChannels,
        'safeMediaBlur': safeMediaBlur,
        'blockViewOnceForChild': blockViewOnceForChild,
        'dailyScreenLimitMinutes': dailyScreenLimitMinutes,
        'aiAssistantEnabled': aiAssistantEnabled,
        'agentReplyTone': agentReplyTone,
        'autoSummarizeUnread': autoSummarizeUnread,
        'agentShareContext': agentShareContext,
        'subscriptionTier': subscriptionTier,
        'creatorBadgeEnabled': creatorBadgeEnabled,
        'autoCheckUpdateNotifications': autoCheckUpdateNotifications,
        'releaseChannel': releaseChannel,
        'ringtoneName': ringtoneName,
        'allowPhotoSharing': allowPhotoSharing,
        'allowVideoSharing': allowVideoSharing,
        'allowDarkMode': allowDarkMode,
        'allowStatuses': allowStatuses,
        'allowCalling': allowCalling,
        'adminAnnouncement': adminAnnouncement,
        'latestAppVersion': latestAppVersion,
        'latestApkUrl': latestApkUrl,
        'latestUpdateNotes': latestUpdateNotes,
      };

  String encodeLocalJson() => jsonEncode({
        'last_seen_visibility': lastSeenVisibility,
        'about_visibility': aboutVisibility,
        'read_receipts': readReceipts,
        'theme_mode': themeMode,
        'font_size': fontSize,
        'notifications_enabled': notificationsEnabled,
        'extended_json': toExtendedJson(),
      });

  factory AppSettingsModel.fromJson(Map<String, dynamic> json) {
    final extRaw = json['extended_json'];
    final Map<String, dynamic> ext = extRaw is Map
        ? Map<String, dynamic>.from(extRaw)
        : (extRaw is String && extRaw.isNotEmpty
            ? Map<String, dynamic>.from(jsonDecode(extRaw) as Map)
            : <String, dynamic>{});

    bool extBool(String k, bool def) =>
        ext[k] is bool ? ext[k] as bool : def;
    int extInt(String k, int def) =>
        (ext[k] as num?)?.toInt() ?? def;
    String extStr(String k, String def) => ext[k]?.toString() ?? def;
    final listsRaw = ext['customChatLists'];
    final customLists = listsRaw is List
        ? listsRaw.map((e) => e.toString()).toList()
        : const ['Work', 'Family', 'VIP'];

    return AppSettingsModel(
      lastSeenVisibility:
          json['last_seen_visibility']?.toString() ?? 'everyone',
      aboutVisibility: json['about_visibility']?.toString() ?? 'everyone',
      readReceipts: json['read_receipts'] != false,
      themeMode: json['theme_mode']?.toString() ?? 'system',
      fontSize: json['font_size']?.toString() ?? 'medium',
      notificationsEnabled: json['notifications_enabled'] != false,
      wallpaperStyle: extStr(
        'wallpaperStyle',
        json['wallpaper_style']?.toString() ?? 'classic',
      ),
      enterIsSend: extBool('enterIsSend', false),
      autoDownloadWifi: extBool('autoDownloadWifi', true),
      securityNotifications: extBool('securityNotifications', true),
      twoStepPin: extStr('twoStepPin', ''),
      passkeyEnabled: extBool('passkeyEnabled', false),
      profilePhotoVisibility: extStr('profilePhotoVisibility', 'everyone'),
      statusPrivacyMode: extStr('statusPrivacyMode', 'everyone'),
      linksVisibility: extStr('linksVisibility', 'everyone'),
      defaultDisappearingSeconds: extInt('defaultDisappearingSeconds', 0),
      groupsAddPermission: extStr('groupsAddPermission', 'everyone'),
      silenceUnknownCallers: extBool('silenceUnknownCallers', false),
      appLockEnabled: extBool('appLockEnabled', false),
      appLockPin: extStr('appLockPin', ''),
      bubbleStyle: extStr('bubbleStyle', 'rounded'),
      compactChatList: extBool('compactChatList', false),
      keepChatsArchived: extBool('keepChatsArchived', true),
      customChatLists: customLists,
      conversationTones: extBool('conversationTones', true),
      vibrateEnabled: extBool('vibrateEnabled', true),
      callRingtoneEnabled: extBool('callRingtoneEnabled', true),
      messageTone: extStr('messageTone', 'Default Alert'),
      groupNotifications: extBool('groupNotifications', true),
      groupTone: extStr('groupTone', 'Default Alert'),
      statusNotifications: extBool('statusNotifications', true),
      reactionNotifications: extBool('reactionNotifications', true),
      highPriorityPreviews: extBool('highPriorityPreviews', true),
      useLessDataForCalls: extBool('useLessDataForCalls', false),
      mediaUploadQuality: extStr('mediaUploadQuality', 'standard'),
      autoDownloadMobile: extBool('autoDownloadMobile', false),
      autoDownloadRoaming: extBool('autoDownloadRoaming', false),
      proxyHost: extStr('proxyHost', ''),
      highContrast: extBool('highContrast', false),
      reduceAnimations: extBool('reduceAnimations', false),
      largeTouchTargets: extBool('largeTouchTargets', false),
      voiceCaptionsEnabled: extBool('voiceCaptionsEnabled', true),
      appLanguage: extStr('appLanguage', 'English'),
      autoTranslateChats: extBool('autoTranslateChats', false),
      parentalEnabled: extBool('parentalEnabled', false),
      parentalPin: extStr('parentalPin', ''),
      restrictUnknownGroupInvites: extBool('restrictUnknownGroupInvites', false),
      restrictPublicChannels: extBool('restrictPublicChannels', false),
      safeMediaBlur: extBool('safeMediaBlur', false),
      blockViewOnceForChild: extBool('blockViewOnceForChild', false),
      dailyScreenLimitMinutes: extInt('dailyScreenLimitMinutes', 0),
      aiAssistantEnabled: extBool('aiAssistantEnabled', true),
      agentReplyTone: extStr('agentReplyTone', 'Helpful & Concise'),
      autoSummarizeUnread: extBool('autoSummarizeUnread', false),
      agentShareContext: extBool('agentShareContext', false),
      subscriptionTier: extStr('subscriptionTier', 'free'),
      creatorBadgeEnabled: extBool('creatorBadgeEnabled', false),
      autoCheckUpdateNotifications:
          extBool('autoCheckUpdateNotifications', true),
      releaseChannel: extStr('releaseChannel', 'stable'),
      ringtoneName: extStr('ringtoneName', 'Default HashChat Pulse'),
      allowPhotoSharing: extBool('allowPhotoSharing', true),
      allowVideoSharing: extBool('allowVideoSharing', true),
      allowDarkMode: extBool('allowDarkMode', true),
      allowStatuses: extBool('allowStatuses', true),
      allowCalling: extBool('allowCalling', true),
      adminAnnouncement: extStr('adminAnnouncement', ''),
      latestAppVersion: extStr('latestAppVersion', '1.0.0'),
      latestApkUrl: extStr('latestApkUrl', ''),
      latestUpdateNotes: extStr('latestUpdateNotes', ''),
    );
  }
}
