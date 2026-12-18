import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/focus_countdown.dart';
import 'package:flutter/cupertino.dart';
import 'dart:async';
import '../l10n/app_localizations.dart';
import '../l10n/default_content.dart';
import '../models/task_item.dart';
import '../widgets/language_options.dart';
import '../widgets/retro_card.dart';
import '../widgets/app_icon_picker.dart';
import '../services/notification_service.dart';
import '../utils/level_system.dart';

class HomeView extends StatefulWidget {
  final List<TaskItem> tasks;
  final String userName;
  final Future<bool> Function(Locale) onLanguageChanged;
  final String userAvatar;
  final int userXp;
  final Map<String, int> allAvatarXps;
  final int streakCount;
  final bool isStreakActive;
  final Function(String, String) onUserPrefsChanged;
  final Function(int) onUserXpGained;
  final Function(String) onTaskToggled;

  const HomeView({
    super.key,
    required this.tasks,
    required this.userName,
    required this.onLanguageChanged,
    required this.userAvatar,
    required this.userXp,
    required this.allAvatarXps,
    required this.streakCount,
    required this.isStreakActive,
    required this.onUserPrefsChanged,
    required this.onUserXpGained,
    required this.onTaskToggled,
  });

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView>
    with AutomaticKeepAliveClientMixin<HomeView>, WidgetsBindingObserver {
  @override
  bool get wantKeepAlive => true;

  late Timer _realTimeTimer;
  String _currentTime = "";

  Timer? _countdownTimer;
  int _timerDurationInSeconds = 10 * 60;
  late final _focus = FocusCountdown(Duration(seconds: _timerDurationInSeconds));
  int get _remainingSeconds => _focus.seconds;
  bool get _isRunning => _focus.running;
  final bool _isSoundEnabled = true;

  OverlayEntry? _zoomOverlay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updateTime();

    _realTimeTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateTime();
    });
  }

  void _updateTime() {
    final now = DateTime.now();
    setState(() {
      _currentTime =
          "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}";
    });
  }

  // --- TABANDAN HİZALANAN VE BOŞLUKLARI DENGELENMİŞ ALEV ---
  Widget _buildStreakFire(int count) {
    final String fireAsset;
    final double scaleFactor;

    if (count >= 61) {
      fireAsset = 'img/pixel_fire_6.png';
      scaleFactor = 1.0;
    } else if (count >= 31) {
      fireAsset = 'img/pixel_fire_5.png';
      scaleFactor = 1.15;
    } else if (count >= 16) {
      fireAsset = 'img/pixel_fire_4.png';
      scaleFactor = 1.35;
    } else if (count >= 8) {
      fireAsset = 'img/pixel_fire_3.png';
      scaleFactor = 1.55;
    } else if (count >= 4) {
      fireAsset = 'img/pixel_fire_2.png';
      scaleFactor = 1.8;
    } else {
      fireAsset = 'img/pixel_fire_1.png';
      scaleFactor = 2.2;
    }

    return SizedBox(
      width: 24,
      height: 28,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Transform.scale(
          scale: scaleFactor,
          alignment: Alignment.bottomCenter,
          child: Image.asset(fireAsset, fit: BoxFit.contain),
        ),
      ),
    );
  }

  // --- TIKLANABİLİR VE 5 SANİYELİK POPUP AÇAN KAPSÜL ROZET ---
  Widget _buildStreakBadge(int count) {
    final l10n = AppLocalizations.of(context);
    return GestureDetector(
      onTap: () {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF282A45),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFE5A96A), width: 1.5),
            ),
            duration: const Duration(seconds: 5),
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            content: Row(
              children: [
                _buildStreakFire(count),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.streak(count),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1F36),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFE5A96A).withValues(alpha: 0.8),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildStreakFire(count),
            const SizedBox(width: 4),
            Text(
              "$count",
              style: const TextStyle(
                color: Color(0xFFE5A96A),
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _updateTime();
      _refreshTimer();
    }
  }

  void _startTimer() {
    if (_isRunning || _remainingSeconds <= 0) return;
    setState(() => _focus.start(DateTime.now()));
    if (_isSoundEnabled) {
      NotificationService().scheduleTimerNotification(
        _remainingSeconds,
        AppLocalizations.of(context),
      );
    }
    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _refreshTimer(),
    );
  }

  void _refreshTimer({bool pause = false}) {
    if (!_isRunning) return;
    final now = DateTime.now();
    final completed = pause ? _focus.pause(now) : _focus.refresh(now);
    if (!_isRunning) _countdownTimer?.cancel();
    setState(() {});
    if (completed) {
      widget.onUserXpGained(LevelSystem.calculateTimerXp(_timerDurationInSeconds));
    }
  }

  void _pauseTimer() {
    _refreshTimer(pause: true);
    NotificationService().cancelNotification();
  }

  void _resetTimer() {
    _countdownTimer?.cancel();
    setState(() => _focus.reset(Duration(seconds: _timerDurationInSeconds)));
    NotificationService().cancelNotification();
  }

  Future<void> _openPrivacyPolicy(BuildContext context) async {
    const url = 'https://sites.google.com/view/retrotodo-privacy/ana-sayfa';
    const channel = MethodChannel('retro_todo/privacy');
    try {
      if (await channel.invokeMethod<bool>('openPolicy', url) == true) return;
    } on PlatformException {
      // Fall back to a selectable link if the browser is unavailable.
    } on MissingPluginException {
      // Other platforms can still copy the address.
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context).privacyPolicy),
        content: const SelectableText(url),
        actions: [const CloseButton()],
      ),
    );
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

  void _showSettingsModal() {
    final TextEditingController nameEditController = TextEditingController(
      text: widget.userName,
    );
    String tempAvatar = widget.userAvatar;
    bool savingLanguage = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF282A45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: Color(0xFFE5A96A), width: 1.5),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final l10n = AppLocalizations.of(context);
            return Padding(
              padding: EdgeInsets.only(
                bottom:
                    MediaQuery.viewInsetsOf(context).bottom +
                    MediaQuery.paddingOf(context).bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: ListView(
                primary: false,
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          '⚙️ ${l10n.settings}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Courier',
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white54),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Divider(color: Color(0xFF535882), thickness: 1),
                  const SizedBox(height: 10),
                  Text(
                    l10n.language,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  LanguageOptions(
                    selected: Localizations.localeOf(context),
                    onSelected: savingLanguage
                        ? null
                        : (locale) async {
                            if (locale.languageCode ==
                                Localizations.localeOf(context).languageCode) {
                              return;
                            }
                            setModalState(() => savingLanguage = true);
                            final saved = await widget.onLanguageChanged(
                              locale,
                            );
                            if (!context.mounted) return;
                            setModalState(() => savingLanguage = false);
                            if (!saved) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l10n.languageSaveError)),
                              );
                            }
                          },
                  ),
                  TextButton.icon(
                    onPressed: () => _openPrivacyPolicy(context),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFE5A96A),
                      alignment: Alignment.centerLeft,
                    ),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: Text(l10n.privacyPolicy),
                  ),
                  const AppIconPicker(),
                  const SizedBox(height: 10),
                  Text(
                    l10n.changeName,
                    textAlign: TextAlign.start,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: nameEditController,
                    maxLength: 16,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    decoration: InputDecoration(
                      hintText: l10n.newNameHint,
                      hintStyle: TextStyle(color: Colors.white38),
                      counterText: "",
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Color(0xFF535882)),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Color(0xFFE5A96A)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    l10n.chooseAvatar,
                    textAlign: TextAlign.start,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 220,
                    child: GridView.builder(
                      physics: const BouncingScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 6,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 0.65,
                          ),
                      itemCount: 48,
                      itemBuilder: (context, index) {
                        String iconName = 'Icon${index + 1}';
                        bool isSelected = tempAvatar == iconName;

                        int charXp = widget.allAvatarXps[iconName] ?? 0;
                        int charLevel = LevelSystem.getLevel(charXp);

                        return GestureDetector(
                          onTap: () {
                            setModalState(() {
                              tempAvatar = iconName;
                            });
                          },
                          onLongPressStart: (_) =>
                              _showAvatarZoom(context, iconName),
                          onLongPressEnd: (_) => _hideAvatarZoom(context),
                          onLongPressCancel: () => _hideAvatarZoom(context),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Expanded(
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
                                      errorBuilder:
                                          (context, error, stackTrace) => Icon(
                                            Icons.person,
                                            color: isSelected
                                                ? const Color(0xFF282A45)
                                                : Colors.white54,
                                            size: 20,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.levelShort(charLevel),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isSelected
                                      ? const Color(0xFFE5A96A)
                                      : Colors.white54,
                                  fontSize: 10,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE5A96A),
                        foregroundColor: const Color(0xFF282A45),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () {
                        String newName = nameEditController.text.trim();
                        if (newName.isNotEmpty) {
                          widget.onUserPrefsChanged(newName, tempAvatar);
                        }
                        Navigator.pop(context);
                      },
                      child: Text(
                        l10n.applyAvatar,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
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
                  const SizedBox(height: 30),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSetTimerDialog() {
    int tempSeconds = _timerDurationInSeconds;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF282A45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return SizedBox(
          height: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 12.0,
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        l10n.cancel,
                        style: const TextStyle(color: Colors.white54),
                      ),
                    ),
                    Text(
                      l10n.setDuration,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Courier',
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _timerDurationInSeconds = tempSeconds;
                        _resetTimer();
                        Navigator.pop(context);
                      },
                      child: Text(
                        l10n.applyDuration,
                        style: const TextStyle(
                          color: Color(0xFFE5A96A),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: Color(0xFF535882), thickness: 1),
              Expanded(
                child: CupertinoTheme(
                  data: const CupertinoThemeData(
                    textTheme: CupertinoTextThemeData(
                      pickerTextStyle: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontFamily: 'Courier',
                      ),
                    ),
                  ),
                  child: CupertinoTimerPicker(
                    mode: CupertinoTimerPickerMode.hms,
                    initialTimerDuration: Duration(
                      seconds: _timerDurationInSeconds,
                    ),
                    onTimerDurationChanged: (Duration newDuration) {
                      tempSeconds = newDuration.inSeconds;
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _realTimeTimer.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    int completedTasks = widget.tasks.where((t) => t.isCompleted).length;

    int hours = _remainingSeconds ~/ 3600;
    int minutes = (_remainingSeconds % 3600) ~/ 60;
    int seconds = _remainingSeconds % 60;

    String hoursStr = hours.toString().padLeft(2, '0');
    String minutesStr = minutes.toString().padLeft(2, '0');
    String secondsStr = seconds.toString().padLeft(2, '0');

    String timerDisplay = hours > 0
        ? "$hoursStr:$minutesStr:$secondsStr"
        : "$minutesStr:$secondsStr";

    int currentLevel = LevelSystem.getLevel(widget.userXp);
    int currentLevelXp = LevelSystem.getCurrentLevelXp(widget.userXp);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Stack(
            clipBehavior: Clip.none,
            children: [
              RetroCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14.0,
                  vertical: 10.0,
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 66, height: 48),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.greeting(widget.userName),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(
                                Icons.star,
                                color: Color(0xFFE5A96A),
                                size: 13,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                l10n.level(currentLevel),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  "($currentLevelXp/${LevelSystem.xpPerLevel})",
                                  style: const TextStyle(
                                    color: Colors.white38,
                                    fontSize: 10,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),

                    // --- CANLI VE TIKLANABİLİR STREAK ROZETİ ---
                    if (widget.isStreakActive && widget.streakCount > 0) ...[
                      _buildStreakBadge(widget.streakCount),
                      const SizedBox(width: 6),
                    ],

                    GestureDetector(
                      onTap: _showSettingsModal,
                      child: const Padding(
                        padding: EdgeInsets.all(2.0),
                        child: Icon(
                          Icons.settings,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: -23,
                left: 4,
                child: SizedBox(
                  width: 96,
                  height: 96,
                  child: Image.asset(
                    'img/Icons/${widget.userAvatar}.png',
                    fit: BoxFit.fitHeight,
                    alignment: Alignment.bottomCenter,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.person, color: Colors.white, size: 32),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          RetroCard(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24.0),
            child: Column(
              children: [
                Text(
                  _currentTime,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 64,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 4.0,
                    shadows: [
                      Shadow(
                        color: Colors.black87,
                        blurRadius: 10,
                        offset: Offset(2, 2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          RetroCard(
            width: double.infinity,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        l10n.timer,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.timer, color: Color(0xFFE5A96A)),
                      onPressed: _isRunning ? null : _showSetTimerDialog,
                      tooltip: l10n.setTimerTooltip,
                    ),
                  ],
                ),
                const Divider(color: Color(0xFF535882), thickness: 2),
                const SizedBox(height: 10),
                Text(
                  timerDisplay,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: _isRunning ? _pauseTimer : _startTimer,
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor: const Color(0xFFE5A96A),
                        child: Icon(
                          _isRunning ? Icons.pause : Icons.play_arrow,
                          color: const Color(0xFF282A45),
                          size: 36,
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    GestureDetector(
                      onTap: _resetTimer,
                      child: const CircleAvatar(
                        radius: 24,
                        backgroundColor: Color(0xFF434773),
                        child: Icon(Icons.stop, color: Colors.white, size: 28),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
          const SizedBox(height: 16),
          RetroCard(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.previewTasks,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.taskProgress(completedTasks, widget.tasks.length),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const Divider(color: Color(0xFF535882), thickness: 2),
                ...widget.tasks
                    .take(3)
                    .map(
                      (task) => GestureDetector(
                        onTap: () => widget.onTaskToggled(task.id),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6.0),
                          child: Row(
                            children: [
                              Icon(
                                task.isCompleted
                                    ? Icons.check_box
                                    : Icons.check_box_outline_blank,
                                color: task.isCompleted
                                    ? Colors.lightGreen
                                    : const Color(0xFFE5A96A),
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  localizedTaskTitle(task, l10n),
                                  style: TextStyle(
                                    color: task.isCompleted
                                        ? Colors.lightGreen
                                        : Colors.white,
                                    fontSize: 14,
                                    decoration: null,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.xpHint,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color.fromARGB(206, 255, 255, 255),
              fontSize: 11,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
