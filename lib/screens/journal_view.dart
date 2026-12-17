import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import '../l10n/default_content.dart';
import 'package:shared_preferences/shared_preferences.dart'; // YENİ: Eklendi
import 'dart:convert'; // YENİ: JSON için eklendi
import '../widgets/retro_card.dart';
import '../utils/level_system.dart';

class JournalView extends StatefulWidget {
  final Function(int) onUserXpGained;

  const JournalView({super.key, required this.onUserXpGained});

  @override
  State<JournalView> createState() => _JournalViewState();
}

class _JournalViewState extends State<JournalView> {
  DateTime _selectedDate = DateTime.now();
  bool _isEditMode = false;

  List<Map<String, dynamic>> _globalHabits = [
    for (final entry in defaultHabitTitles.entries)
      {'id': entry.key, 'title': entry.value},
  ];

  final Map<String, Map<String, dynamic>> _dailyDatabase = {};
  int? _selectedMood;
  final TextEditingController _journalController = TextEditingController();

  Map<String, bool> _currentHabitStatus = {};
  int _previouslySavedJournalXp = 0;

  @override
  void initState() {
    super.initState();
    _loadAllJournalData(); // YENİ: Başlangıçta tüm veriyi çeker
  }

  String _getDateKey(DateTime date) {
    return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }

  // YENİ: Veritabanını SharedPreferences'dan tamamen yükler
  Future<void> _loadAllJournalData() async {
    final prefs = await SharedPreferences.getInstance();
    final String? dbString = prefs.getString('daily_database');
    final String? habitsString = prefs.getString('global_habits');

    setState(() {
      if (habitsString != null) {
        _globalHabits = List<Map<String, dynamic>>.from(
          json.decode(habitsString),
        );
      }

      if (dbString != null) {
        final Map<String, dynamic> decodedDb = json.decode(dbString);
        _dailyDatabase.clear();
        decodedDb.forEach((key, value) {
          _dailyDatabase[key] = Map<String, dynamic>.from(value);
        });
      }
    });

    _loadDataForDate(
      _selectedDate,
    ); // Veriler yüklendikten sonra UI'ı günceller
  }

  // YENİ: Kendi eklediği veya sildiği rutinleri (habits) cihazda tutar
  Future<void> _saveHabitsToDisk() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('global_habits', json.encode(_globalHabits));
  }

  Future<void> _saveCurrentData() async {
    String key = _getDateKey(_selectedDate);

    int newJournalXp = LevelSystem.calculateJournalXp(_journalController.text);
    int xpDifference = newJournalXp - _previouslySavedJournalXp;

    if (xpDifference != 0) {
      widget.onUserXpGained(xpDifference);
      _previouslySavedJournalXp = newJournalXp;
    }

    final mood = _selectedMood;
    _dailyDatabase[key] = {
      // ignore: use_null_aware_elements
      if (mood != null) 'mood': mood,
      'journal': _journalController.text,
      'habitStatus': Map<String, bool>.from(_currentHabitStatus),
      'savedJournalXp': _previouslySavedJournalXp,
    };

    // YENİ: Anlık veritabanını diske yazar
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('daily_database', json.encode(_dailyDatabase));
  }

  void _loadDataForDate(DateTime date) {
    String key = _getDateKey(date);

    if (_dailyDatabase.containsKey(key)) {
      var data = _dailyDatabase[key]!;
      setState(() {
        _selectedMood = data['mood'] as int?;
        _journalController.text = data['journal'] ?? "";
        // JSON'dan gelen map'i tekrar uygun tipe çeviriyoruz
        _currentHabitStatus = Map<String, bool>.from(data['habitStatus'] ?? {});
        _previouslySavedJournalXp = data['savedJournalXp'] ?? 0;
      });
    } else {
      setState(() {
        _selectedMood = null;
        _journalController.text = "";
        _currentHabitStatus = {};
        _previouslySavedJournalXp = 0;
      });
    }
  }

  Future<void> _pickDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2050),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFE5A96A),
              onPrimary: Color(0xFF282A45),
              surface: Color(0xFF282A45),
              onSurface: Colors.white,
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: Color(0xFF1E1F36),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      await _saveCurrentData(); // YENİ: Öncekini diske yaz
      setState(() {
        _selectedDate = picked;
        _isEditMode = false;
      });
      _loadDataForDate(picked);
    }
  }

  void _showAddHabitDialog() {
    TextEditingController titleController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return AlertDialog(
          backgroundColor: const Color(0xFF282A45),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFE5A96A), width: 1.5),
          ),
          title: Text(
            l10n.addHabit,
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
          content: TextField(
            controller: titleController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: l10n.habitHint,
              hintStyle: TextStyle(color: Colors.white38),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF535882)),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFFE5A96A)),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                l10n.cancel,
                style: const TextStyle(color: Colors.white54),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE5A96A),
                foregroundColor: const Color(0xFF282A45),
              ),
              onPressed: () {
                if (titleController.text.isNotEmpty) {
                  setState(() {
                    _globalHabits.add({
                      "id": DateTime.now().millisecondsSinceEpoch.toString(),
                      "title": titleController.text,
                    });
                  });
                  _saveHabitsToDisk(); // YENİ: Eklenen rutini diske yaz
                  Navigator.pop(context);
                }
              },
              child: Text(
                l10n.add,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    bool isToday = _getDateKey(_selectedDate) == _getDateKey(DateTime.now());

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.journal,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (!isToday)
                TextButton.icon(
                  onPressed: () async {
                    await _saveCurrentData();
                    setState(() {
                      _selectedDate = DateTime.now();
                    });
                    _loadDataForDate(_selectedDate);
                  },
                  icon: const Icon(
                    Icons.arrow_back,
                    size: 16,
                    color: Color(0xFFE5A96A),
                  ),
                  label: Text(
                    l10n.backToToday,
                    style: const TextStyle(
                      color: Color(0xFFE5A96A),
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          RetroCard(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.start,
              overflowSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.calendar_month,
                      color: Color(0xFFE5A96A),
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        DateFormat.yMd(l10n.localeName).format(_selectedDate),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2.0,
                        ),
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () => _pickDate(context),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFF1E1F36),
                    side: const BorderSide(color: Color(0xFFE5A96A), width: 1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    l10n.selectDate,
                    style: const TextStyle(color: Color(0xFFE5A96A)),
                  ),
                ),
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
                  l10n.moodQuestion,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceAround,
                    runSpacing: 8,
                    children: [
                      _buildMoodIcon(1, "😊", l10n.happy),
                      _buildMoodIcon(2, "💻", l10n.focused),
                      _buildMoodIcon(3, "⚡", l10n.energetic),
                      _buildMoodIcon(4, "☕", l10n.calm),
                      _buildMoodIcon(5, "🌙", l10n.tired),
                      _buildMoodIcon(6, "☹️", l10n.sad),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        l10n.dailyHabits,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            _isEditMode ? Icons.check : Icons.edit,
                            color: const Color(0xFFE5A96A),
                            size: 20,
                          ),
                          onPressed: () {
                            setState(() {
                              _isEditMode = !_isEditMode;
                            });
                          },
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 16),
                        IconButton(
                          icon: const Icon(
                            Icons.add_circle_outline,
                            color: Color(0xFFE5A96A),
                            size: 22,
                          ),
                          onPressed: _showAddHabitDialog,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Divider(
                  color: Color(0xFF535882),
                  thickness: 1.5,
                  height: 0,
                ),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _globalHabits.length,
                  itemBuilder: (context, index) {
                    final habit = _globalHabits[index];
                    final habitId = habit["id"];

                    bool isChecked = _currentHabitStatus[habitId] ?? false;

                    return ListTile(
                      key: ValueKey(habitId),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Checkbox(
                        value: isChecked,
                        activeColor: const Color(0xFFE5A96A),
                        checkColor: const Color(0xFF282A45),
                        onChanged: (val) {
                          setState(() {
                            _currentHabitStatus[habitId] = val ?? false;
                          });

                          _saveCurrentData(); // YENİ: Kapanırsa XP ile kutucuk tutarsızlığı olmasın diye diske yaz

                          if (val == true) {
                            widget.onUserXpGained(
                              LevelSystem.routineCompletedXp,
                            );
                          } else {
                            widget.onUserXpGained(
                              -LevelSystem.routineCompletedXp,
                            );
                          }
                        },
                      ),
                      title: Text(
                        localizedHabitTitle(habitId, habit["title"], l10n),
                        style: TextStyle(
                          color: isChecked ? Colors.lightGreen : Colors.white,
                          fontSize: 13,
                          decoration: null,
                        ),
                      ),
                      trailing: _isEditMode
                          ? SizedBox(
                              width: 70,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _globalHabits.removeAt(index);
                                      });
                                      _saveHabitsToDisk(); // YENİ: Silinen rutini diske bildir
                                    },
                                    child: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.redAccent,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      GestureDetector(
                                        onTap: index > 0
                                            ? () {
                                                setState(() {
                                                  final item = _globalHabits
                                                      .removeAt(index);
                                                  _globalHabits.insert(
                                                    index - 1,
                                                    item,
                                                  );
                                                });
                                                _saveHabitsToDisk(); // YENİ: Sıralamayı kaydet
                                              }
                                            : null,
                                        child: Icon(
                                          Icons.keyboard_arrow_up,
                                          color: index > 0
                                              ? Colors.white70
                                              : Colors.transparent,
                                          size: 22,
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: index < _globalHabits.length - 1
                                            ? () {
                                                setState(() {
                                                  final item = _globalHabits
                                                      .removeAt(index);
                                                  _globalHabits.insert(
                                                    index + 1,
                                                    item,
                                                  );
                                                });
                                                _saveHabitsToDisk(); // YENİ: Sıralamayı kaydet
                                              }
                                            : null,
                                        child: Icon(
                                          Icons.keyboard_arrow_down,
                                          color:
                                              index < _globalHabits.length - 1
                                              ? Colors.white70
                                              : Colors.transparent,
                                          size: 22,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            )
                          : null,
                    );
                  },
                ),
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
                  l10n.journalNotes,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  height: 120,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1F36),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFF535882).withValues(alpha: 0.5),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: TextField(
                    controller: _journalController,
                    onTapOutside: (_) => FocusScope.of(context).unfocus(),
                    maxLines: null,
                    expands: true,
                    keyboardType: TextInputType.multiline,
                    textAlignVertical: TextAlignVertical.top,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: l10n.journalHint,
                      hintStyle: TextStyle(color: Colors.white38),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: () async {
                      FocusScope.of(context).unfocus();
                      await _saveCurrentData();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.journalSaved),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE5A96A),
                      foregroundColor: const Color(0xFF282A45),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                    child: Text(
                      l10n.save,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildMoodIcon(int index, String emoji, String label) {
    bool isSelected = _selectedMood == index;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedMood = index);
        _saveCurrentData(); // YENİ: Mod seçildiğinde veriyi garantiye al
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFFE5A96A)
                  : const Color(0xFF1E1F36),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? Colors.white : Colors.transparent,
              ),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isSelected ? const Color(0xFFE5A96A) : Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}
