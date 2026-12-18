import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';

/// iOS owns the preference; querying it also handles restoration on app launch.
class AppIconPicker extends StatefulWidget {
  const AppIconPicker({super.key});

  @override
  State<AppIconPicker> createState() => _AppIconPickerState();
}

class _AppIconPickerState extends State<AppIconPicker>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('retro_todo/app_icons');
  static const _names = [
    'Logo1',
    'Logo2',
    'Logo3',
    'Logo4',
    'Logo5',
    'Logo6',
    'Logo7',
    'Logo8',
    'Logo9',
    'Classic',
  ];
  bool get _isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  String? _selected;
  bool _supported = false;
  bool _changing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _readState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_changing) _readState();
  }

  void _applyState(Map<Object?, Object?>? state) {
    if (!mounted) return;
    setState(() {
      _supported = state?['supported'] == true;
      final name = state?['name'];
      _selected = _names.contains(name) ? name as String : null;
    });
  }

  Future<void> _readState() async {
    if (!_isIOS) return;
    try {
      _applyState(await _channel.invokeMapMethod<Object?, Object?>('getState'));
    } on PlatformException {
      _applyState(null);
    } on MissingPluginException {
      _applyState(null);
    }
  }

  Future<void> _select(String name) async {
    if (!_isIOS || !_supported || _changing || name == _selected) return;
    setState(() => _changing = true);
    try {
      final state = await _channel.invokeMapMethod<Object?, Object?>(
        'setIcon',
        name,
      );
      if (state?['name'] != name) throw PlatformException(code: 'not_changed');
      _applyState(state);
    } on PlatformException {
      _showError();
    } on MissingPluginException {
      _showError();
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  void _showError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).appIconChangeError)),
    );
  }

  String _label(String name, AppLocalizations l10n) => switch (name) {
    'Classic' => l10n.classicAppIcon,
    'Logo1' => 'Logo1 · ${l10n.defaultAppIcon}',
    _ => name,
  };

  void _preview(String name) {
    FocusScope.of(context).unfocus();
    final size = MediaQuery.sizeOf(context);
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      builder: (context) => Dialog(
        backgroundColor: const Color(0xFF282A45),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFE5A96A), width: 1.5),
        ),
        child: SizedBox(
          width: math.min(size.width - 48, 600),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: size.height * 0.85),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _label(name, l10n),
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Courier',
                          ),
                        ),
                      ),
                      const CloseButton(),
                    ],
                  ),
                  Flexible(
                    child: Image.asset(
                      'img/app_icons/$name.png',
                      fit: BoxFit.contain,
                      semanticLabel: _label(name, l10n),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isIOS || !_supported) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Text(
          l10n.appIcon,
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: GridView.count(
              crossAxisCount: 5,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              mainAxisExtent:
                  68 + 40 * MediaQuery.textScalerOf(context).scale(1),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final name in _names)
                  Semantics(
                    button: true,
                    selected: _selected == name,
                    label: _label(name, l10n),
                    child: GestureDetector(
                      key: ValueKey('app-icon-$name'),
                      onTap: _changing ? null : () => _select(name),
                      onLongPress: () => _preview(name),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF141526),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            width: _selected == name ? 2 : 1,
                            color: _selected == name
                                ? const Color(0xFFE5A96A)
                                : const Color(0xFF535882),
                          ),
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: Stack(
                                alignment: Alignment.topRight,
                                children: [
                                  Center(
                                    child: Image.asset(
                                      'img/app_icons/$name.png',
                                      width: 56,
                                      height: 56,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  if (_selected == name)
                                    const Icon(
                                      Icons.check_circle,
                                      color: Color(0xFFE5A96A),
                                      size: 22,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              height:
                                  40 *
                                  MediaQuery.textScalerOf(context).scale(1),
                              child: Text(
                                _label(name, l10n),
                                maxLines: 3,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 10,
                                ),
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
        ),
      ],
    );
  }
}
