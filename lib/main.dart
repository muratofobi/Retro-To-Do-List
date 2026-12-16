import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n/app_localizations.dart';
import 'screens/main_wrapper.dart';
import 'widgets/language_options.dart';
import 'widgets/retro_onboarding.dart';
import 'services/notification_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LoFiToDoApp());
}

class LoFiToDoApp extends StatefulWidget {
  const LoFiToDoApp({super.key});

  @override
  State<LoFiToDoApp> createState() => _LoFiToDoAppState();
}

typedef _StartupData = ({String? name, String avatar, Map<String, int> xps});

class _LoFiToDoAppState extends State<LoFiToDoApp> {
  static const _languageKey = 'app_language';
  late final Future<_StartupData> _startup = _loadSystemData();
  Locale? _locale;

  Future<_StartupData> _loadSystemData() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString('user_name');
    final savedAvatar = prefs.getString('user_avatar');
    final savedLanguage = prefs.getString(_languageKey);
    final locale = switch (savedLanguage) {
      'en' => const Locale('en'),
      'tr' => const Locale('tr'),
      _ => null,
    };
    final xps = {
      for (int i = 1; i <= 48; i++) 'Icon$i': prefs.getInt('xp_Icon$i') ?? 0,
    };

    if (locale != null && mounted) setState(() => _locale = locale);

    if (savedName != null || locale != null) {
      await _initializeNotifications();
    }

    return (name: savedName, avatar: savedAvatar ?? 'Icon1', xps: xps);
  }

  Future<void> _initializeNotifications() async {
    final notificationService = NotificationService();
    try {
      await notificationService.init();
      await notificationService.requestPermissions();
    } catch (error) {
      if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) rethrow;
      debugPrint('Bildirim kurulumu başarısız: $error');
    }
  }

  Future<bool> _changeLanguage(Locale locale) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString(_languageKey, locale.languageCode)) {
        return false;
      }
    } catch (error) {
      debugPrint('Dil tercihi kaydedilemedi: $error');
      return false;
    }
    if (mounted) setState(() => _locale = locale);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _startup,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final locale = _locale;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: locale ?? const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          theme: ThemeData(
            fontFamily: 'Courier',
            scaffoldBackgroundColor: const Color(0xFF141526),
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFE5A96A),
              surface: Color(0xFF282A45),
            ),
          ),
          home: Builder(
            builder: (context) {
              final l10n = AppLocalizations.of(context);
              if (snapshot.hasError) {
                return Scaffold(
                  backgroundColor: Colors.red.shade900,
                  body: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.startupError(snapshot.error.toString()),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                );
              }
              if (data == null) {
                return Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(
                          color: Color(0xFFE5A96A),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.loading,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              if (data.name case final name?) {
                return MainWrapper(
                  userName: name,
                  userAvatar: data.avatar,
                  allAvatarXps: data.xps,
                  onLanguageChanged: _changeLanguage,
                );
              }
              if (locale == null) {
                return LanguagePromptScreen(
                  onContinue: (locale) async {
                    final saved = await _changeLanguage(locale);
                    if (saved) {
                      try {
                        await _initializeNotifications();
                      } catch (error) {
                        debugPrint('Bildirim kurulumu başarısız: $error');
                      }
                    }
                    return saved;
                  },
                );
              }
              return NamePromptScreen(
                allAvatarXps: data.xps,
                onLanguageChanged: _changeLanguage,
              );
            },
          ),
        );
      },
    );
  }
}

class LanguagePromptScreen extends StatefulWidget {
  const LanguagePromptScreen({super.key, required this.onContinue});

  final Future<bool> Function(Locale) onContinue;

  @override
  State<LanguagePromptScreen> createState() => _LanguagePromptScreenState();
}

class _LanguagePromptScreenState extends State<LanguagePromptScreen> {
  Locale? _selected;
  bool _saving = false;

  Future<void> _continue() async {
    setState(() => _saving = true);
    final saved = await widget.onContinue(_selected!);
    if (!mounted) return;
    setState(() => _saving = false);
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).languageSaveError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = lookupAppLocalizations(
      _selected ?? Localizations.localeOf(context),
    );
    return RetroOnboarding(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.language, color: Color(0xFFE5A96A), size: 36),
          const SizedBox(height: 12),
          Text(
            l10n.chooseLanguage,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 20),
          LanguageOptions(
            selected: _selected,
            onSelected: _saving
                ? null
                : (locale) => setState(() => _selected = locale),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE5A96A),
                foregroundColor: const Color(0xFF282A45),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _saving || _selected == null ? null : _continue,
              child: Text(l10n.continueLabel),
            ),
          ),
        ],
      ),
    );
  }
}

class NamePromptScreen extends StatefulWidget {
  final Map<String, int> allAvatarXps;
  final Future<bool> Function(Locale) onLanguageChanged;
  const NamePromptScreen({
    super.key,
    required this.allAvatarXps,
    required this.onLanguageChanged,
  });

  @override
  State<NamePromptScreen> createState() => _NamePromptScreenState();
}

class _NamePromptScreenState extends State<NamePromptScreen> {
  final TextEditingController _nameController = TextEditingController();
  bool _isLoading = false;
  String _selectedAvatar = 'Icon1';

  OverlayEntry? _zoomOverlay;

  Future<void> _saveNameAndProceed() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    String name = _nameController.text.trim();
    if (name.isEmpty) name = AppLocalizations.of(context).traveler;

    try {
      FocusScope.of(context).unfocus();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_name', name);
      await prefs.setString('user_avatar', _selectedAvatar);

      await Future.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MainWrapper(
            userName: name,
            userAvatar: _selectedAvatar,
            allAvatarXps: widget.allAvatarXps,
            onLanguageChanged: widget.onLanguageChanged,
          ),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showAvatarZoom(BuildContext context, String iconName) {
    if (_zoomOverlay != null) return;
    FocusScope.of(context).unfocus();

    _zoomOverlay = OverlayEntry(
      builder: (context) => Stack(
        children: [
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 200),
              builder: (context, val, child) =>
                  Container(color: Colors.black.withValues(alpha: 0.85 * val)),
            ),
          ),
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.5, end: 1.0),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              builder: (context, val, child) => Transform.scale(
                scale: val,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset(
                    'img/Icons/$iconName.png',
                    width: 280,
                    height: 280,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    Overlay.of(context).insert(_zoomOverlay!);
  }

  void _hideAvatarZoom(BuildContext context) {
    _zoomOverlay?.remove();
    _zoomOverlay = null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RetroOnboarding(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(Icons.auto_awesome, color: Color(0xFFE5A96A), size: 36),
          const SizedBox(height: 12),
          Text(
            l10n.newBeginning,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.nameQuestion,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _nameController,
            maxLength: 16,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 18),
            decoration: InputDecoration(
              hintText: l10n.nameLimit,
              hintStyle: TextStyle(
                color: Colors.white38,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
              counterText: "",
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF535882)),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFFE5A96A), width: 2),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Align(
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.chooseAvatar,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.avatarCanChange,
                  style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 10,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: GridView.builder(
              physics: const BouncingScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.0,
              ),
              itemCount: 48,
              itemBuilder: (context, index) {
                String iconName = 'Icon${index + 1}';
                bool isSelected = _selectedAvatar == iconName;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedAvatar = iconName;
                    });
                  },
                  onLongPressStart: (_) => _showAvatarZoom(context, iconName),
                  onLongPressEnd: (_) => _hideAvatarZoom(context),
                  onLongPressCancel: () => _hideAvatarZoom(context),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFE5A96A)
                          : const Color(0xFF141526),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF535882),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.asset(
                        'img/Icons/$iconName.png',
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.person,
                          color: isSelected
                              ? const Color(0xFF282A45)
                              : Colors.white54,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE5A96A),
                foregroundColor: const Color(0xFF282A45),
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 5,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _isLoading ? null : _saveNameAndProceed,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF282A45),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            l10n.getStarted,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_ios, size: 16),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.storageNotice,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white38,
              fontSize: 10,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}
