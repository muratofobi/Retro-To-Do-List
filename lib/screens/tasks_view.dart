import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import '../l10n/default_content.dart';
import '../models/task_item.dart';
import '../widgets/retro_card.dart';

class TasksView extends StatefulWidget {
  final List<TaskItem> tasks;
  final VoidCallback onTasksUpdated;
  final Function(String) onTaskToggled; // Merkezi tetikleyiciyi ekledik

  const TasksView({
    super.key,
    required this.tasks,
    required this.onTasksUpdated,
    required this.onTaskToggled,
  });

  @override
  State<TasksView> createState() => _TasksViewState();
}

class _TasksViewState extends State<TasksView> {
  bool _isCompletedExpanded = false;

  void _showTaskDialog({TaskItem? existingTask}) {
    final originalTitle = existingTask == null
        ? ''
        : localizedTaskTitle(existingTask, AppLocalizations.of(context));
    final titleController = TextEditingController(text: originalTitle);
    DateTime selectedDate = existingTask?.date ?? DateTime.now();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final l10n = AppLocalizations.of(context);
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: RetroCard(
                padding: const EdgeInsets.all(20),
                child: ListView(
                  primary: false,
                  shrinkWrap: true,
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.paddingOf(context).bottom,
                  ),
                  children: [
                    Text(
                      existingTask == null ? l10n.addTask : l10n.editTask,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: titleController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: l10n.taskTitle,
                        labelStyle: TextStyle(color: Colors.white54),
                        enabledBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: Color(0xFF535882)),
                        ),
                        focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: Color(0xFFE5A96A)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l10n.taskDate(
                            DateFormat.yMd(
                              l10n.localeName,
                            ).format(selectedDate),
                          ),
                          style: const TextStyle(color: Colors.white70),
                        ),
                        TextButton(
                          onPressed: () async {
                            DateTime? picked = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2030),
                            );
                            if (picked != null) {
                              setModalState(() => selectedDate = picked);
                            }
                          },
                          child: Text(
                            l10n.selectDate,
                            style: const TextStyle(color: Color(0xFFE5A96A)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE5A96A),
                        foregroundColor: const Color(0xFF282A45),
                      ),
                      onPressed: () {
                        if (titleController.text.isNotEmpty) {
                          setState(() {
                            if (existingTask == null) {
                              widget.tasks.add(
                                TaskItem(
                                  id: DateTime.now().millisecondsSinceEpoch
                                      .toString(),
                                  title: titleController.text,
                                  date: selectedDate,
                                ),
                              );
                            } else {
                              if (titleController.text != originalTitle) {
                                existingTask.title = titleController.text;
                                if (defaultTaskTitles.containsKey(
                                  existingTask.id,
                                )) {
                                  existingTask.hasCustomTitle = true;
                                }
                              }
                              existingTask.date = selectedDate;
                            }
                            widget.tasks.sort(
                              (a, b) => a.date.compareTo(b.date),
                            );
                          });
                          widget.onTasksUpdated();
                          Navigator.pop(context);
                        }
                      },
                      child: Text(
                        existingTask == null ? l10n.create : l10n.save,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _deleteTask(TaskItem task) {
    setState(() {
      widget.tasks.remove(task);
    });
    widget.onTasksUpdated();
  }

  @override
  void initState() {
    super.initState();
    widget.tasks.sort((a, b) => a.date.compareTo(b.date));
  }

  Widget _buildTaskCard(TaskItem task) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: RetroCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: GestureDetector(
            onTap: () {
              // YENİ: Sadece Merkezi Tetikleyiciyi çağırıyoruz, gerisini o hallediyor
              widget.onTaskToggled(task.id);
            },
            child: Icon(
              task.isCompleted
                  ? Icons.check_box
                  : Icons.check_box_outline_blank,
              color: task.isCompleted
                  ? Colors.lightGreen
                  : const Color(0xFFE5A96A),
              size: 28,
            ),
          ),
          title: Text(
            localizedTaskTitle(task, l10n),
            style: TextStyle(
              color: task.isCompleted ? Colors.lightGreen : Colors.white,
              fontWeight: FontWeight.bold,
              decoration: null,
            ),
          ),
          subtitle: Text(
            DateFormat.yMd(l10n.localeName).format(task.date),
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.white70, size: 20),
                onPressed: () => _showTaskDialog(existingTask: task),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete,
                  color: Colors.redAccent,
                  size: 20,
                ),
                onPressed: () => _deleteTask(task),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final uncompletedTasks = widget.tasks.where((t) => !t.isCompleted).toList();
    final completedTasks = widget.tasks.where((t) => t.isCompleted).toList();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  l10n.allTasks,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.add_circle,
                  color: Color(0xFFE5A96A),
                  size: 32,
                ),
                onPressed: () => _showTaskDialog(),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (uncompletedTasks.isEmpty && completedTasks.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Text(
                          l10n.noTasks,
                          style: const TextStyle(color: Colors.white54),
                        ),
                      ),
                    ),

                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: uncompletedTasks.length,
                    itemBuilder: (context, index) {
                      return _buildTaskCard(uncompletedTasks[index]);
                    },
                  ),

                  if (completedTasks.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _isCompletedExpanded = !_isCompletedExpanded;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 12.0,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1F36),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _isCompletedExpanded
                                ? const Color(0xFFE5A96A).withValues(alpha: 0.7)
                                : const Color(
                                    0xFF535882,
                                  ).withValues(alpha: 0.5),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.task_alt,
                                    color: _isCompletedExpanded
                                        ? const Color(0xFFE5A96A)
                                        : Colors.white70,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: Text(
                                      l10n.completedTasks(
                                        completedTasks.length,
                                      ),
                                      style: TextStyle(
                                        color: _isCompletedExpanded
                                            ? const Color(0xFFE5A96A)
                                            : Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              _isCompletedExpanded
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              color: _isCompletedExpanded
                                  ? const Color(0xFFE5A96A)
                                  : Colors.white70,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (_isCompletedExpanded)
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: completedTasks.length,
                        itemBuilder: (context, index) {
                          return _buildTaskCard(completedTasks[index]);
                        },
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
