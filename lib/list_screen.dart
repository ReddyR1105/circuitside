import 'package:flutter/material.dart';

import 'forms.dart';
import 'plan.dart';
import 'repository.dart';
import 'theme.dart';

class TripLists extends StatelessWidget {
  const TripLists({
    super.key,
    required this.trip,
    required this.repository,
    required this.editable,
    required this.update,
    required this.run,
  });
  final Trip trip;
  final CircuitRepository repository;
  final bool editable;
  final Future<void> Function(Edit) update;
  final TripAction run;

  String assignee(Record item) {
    final member = record(trip.members[item['assignee']]);
    return member['name'] as String? ?? 'Unassigned';
  }

  Future<Record?> itemEditor(
    BuildContext context, {
    Record? existing,
    required String title,
  }) => showDialog<Record>(
    context: context,
    builder: (_) => _ItemEditor(trip: trip, item: existing, title: title),
  );

  Future<void> editPacking(BuildContext context, [Record? previous]) async {
    final value = await itemEditor(
      context,
      existing: previous,
      title: previous == null ? 'Add packing item' : 'Edit packing item',
    );
    if (value != null) {
      await update(Edit('packing', before: previous, after: value));
    }
  }

  Future<void> newChecklist(BuildContext context) async {
    final title = await askText(context, 'New checklist', 'Name');
    if (title != null && title.isNotEmpty) {
      await update(
        Edit(
          'checklists',
          after: {
            'id': newId(),
            'name': title,
            'tasks': <Record>[],
            'snapshot': <Record>[],
          },
        ),
      );
    }
  }

  List<Record> resetTasks(List<Record> tasks, {bool unassign = false}) => [
    for (final task in tasks)
      {...task, 'done': false, if (unassign) 'assignee': ''},
  ];

  Future<void> useTemplate(BuildContext context) async {
    final templates = [
      {
        'name': 'Race day essentials',
        'tasks': [
          for (final name in ['Race tickets', 'Travel pass', 'Ear protection'])
            {'id': newId(), 'name': name, 'done': false, 'assignee': ''},
        ],
      },
      ...repository.templates,
    ];
    final template = await showDialog<Record>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose a template'),
        children: [
          for (final template in templates)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(template),
              child: Text(template['name'] as String),
            ),
        ],
      ),
    );
    if (template == null) return;
    await update(
      Edit(
        'checklists',
        after: {
          'id': newId(),
          'name': template['name'],
          'tasks': resetTasks(records(template['tasks']), unassign: true),
          'snapshot': <Record>[],
        },
      ),
    );
  }

  Future<void> manageChecklist(
    BuildContext context,
    Record list,
    String action,
  ) async {
    final tasks = records(list['tasks']);
    switch (action) {
      case 'rename':
        final value = await askText(
          context,
          'Rename checklist',
          'Name',
          initial: list['name'] as String,
        );
        if (value != null && value.isNotEmpty) {
          await update(
            Edit('checklists', before: list, after: {...list, 'name': value}),
          );
        }
      case 'reset':
        if (await confirm(context, 'Reset all checklist tasks?')) {
          await update(
            Edit(
              'checklists',
              before: list,
              after: {...list, 'tasks': resetTasks(tasks), 'snapshot': tasks},
            ),
          );
        }
      case 'restore':
        if (await confirm(context, 'Restore the last checklist snapshot?')) {
          await update(
            Edit(
              'checklists',
              before: list,
              after: {
                ...list,
                'tasks': records(list['snapshot']),
                'snapshot': <Record>[],
              },
            ),
          );
        }
      case 'template':
        await run(
          () => repository.saveTemplate({
            'name': list['name'],
            'tasks': resetTasks(tasks, unassign: true),
          }),
          success: 'Checklist template saved.',
        );
      case 'delete':
        if (await confirm(context, 'Remove this checklist?')) {
          await update(Edit('checklists', before: list));
        }
    }
  }

  Future<void> changeTask(
    BuildContext context,
    Record list, [
    Record? current,
  ]) async {
    final item = await itemEditor(
      context,
      existing: current,
      title: current == null ? 'Add task' : 'Edit task',
    );
    if (item == null) return;
    final tasks = records(list['tasks']);
    await update(
      Edit(
        'checklists',
        before: list,
        after: {
          ...list,
          'tasks': [
            for (final task in tasks)
              task['id'] == current?['id'] ? item : task,
            if (current == null) item,
          ],
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              'Packing list',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          if (editable)
            IconButton(
              tooltip: 'Add packing item',
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => editPacking(context),
            ),
        ],
      ),
      Text(
        '${trip.packing.where((item) => item['done'] == true).length} of ${trip.packing.length} packed',
        style: const TextStyle(color: muted),
      ),
      const SizedBox(height: 8),
      if (trip.packing.isEmpty)
        const Panel(child: Text('Add items and assign them to travelers.')),
      for (final item in trip.packing) ...[
        Panel(
          padding: EdgeInsets.zero,
          child: Row(
            children: [
              Checkbox(
                value: item['done'] == true,
                semanticLabel: 'Packed: ${item['name']}',
                onChanged: editable
                    ? (value) => update(
                        Edit(
                          'packing',
                          before: item,
                          after: {...item, 'done': value == true},
                        ),
                      )
                    : null,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['name'] as String,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(assignee(item), style: const TextStyle(color: muted)),
                  ],
                ),
              ),
              if (editable)
                PopupMenuButton<String>(
                  tooltip: 'Packing options',
                  onSelected: (value) async {
                    if (value == 'edit') {
                      await editPacking(context, item);
                    } else if (await confirm(
                      context,
                      'Remove this packing item?',
                    )) {
                      await update(Edit('packing', before: item));
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit or assign')),
                    PopupMenuItem(value: 'delete', child: Text('Remove')),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
      ],
      const SizedBox(height: 18),
      Text('Checklists', style: Theme.of(context).textTheme.headlineMedium),
      if (editable)
        Wrap(
          spacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => newChecklist(context),
              icon: const Icon(Icons.add),
              label: const Text('New checklist'),
            ),
            OutlinedButton(
              onPressed: () => useTemplate(context),
              child: const Text('Use template'),
            ),
          ],
        ),
      const SizedBox(height: 8),
      if (trip.checklists.isEmpty)
        const Panel(
          child: Text('Create a checklist or start from a reusable template.'),
        ),
      for (final list in trip.checklists) ...[
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      list['name'] as String,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (editable)
                    PopupMenuButton<String>(
                      tooltip: 'Checklist options',
                      onSelected: (action) =>
                          manageChecklist(context, list, action),
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'rename',
                          child: Text('Rename'),
                        ),
                        const PopupMenuItem(
                          value: 'reset',
                          child: Text('Reset'),
                        ),
                        if (records(list['snapshot']).isNotEmpty)
                          const PopupMenuItem(
                            value: 'restore',
                            child: Text('Restore last state'),
                          ),
                        const PopupMenuItem(
                          value: 'template',
                          child: Text('Save as template'),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Remove'),
                        ),
                      ],
                    ),
                ],
              ),
              for (final task in records(list['tasks']))
                Row(
                  children: [
                    Checkbox(
                      semanticLabel: 'Completed: ${task['name']}',
                      value: task['done'] == true,
                      onChanged: editable
                          ? (value) => update(
                              Edit(
                                'checklists',
                                before: list,
                                after: {
                                  ...list,
                                  'tasks': [
                                    for (final entry in records(list['tasks']))
                                      if (entry['id'] == task['id'])
                                        {...entry, 'done': value == true}
                                      else
                                        entry,
                                  ],
                                },
                              ),
                            )
                          : null,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(task['name'] as String),
                          Text(
                            assignee(task),
                            style: const TextStyle(color: muted),
                          ),
                        ],
                      ),
                    ),
                    if (editable)
                      IconButton(
                        tooltip: 'Edit or assign task',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => changeTask(context, list, task),
                      ),
                  ],
                ),
              if (editable)
                TextButton.icon(
                  onPressed: () => changeTask(context, list),
                  icon: const Icon(Icons.add),
                  label: const Text('Add task'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    ],
  );
}

class _ItemEditor extends StatefulWidget {
  const _ItemEditor({
    required this.trip,
    required this.item,
    required this.title,
  });
  final Trip trip;
  final Record? item;
  final String title;
  @override
  State<_ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<_ItemEditor> {
  late final name = TextEditingController(
    text: widget.item?['name'] as String?,
  );
  late String member = widget.trip.members.containsKey(widget.item?['assignee'])
      ? widget.item!['assignee'] as String
      : '';
  String? error;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          autofocus: true,
          controller: name,
          decoration: InputDecoration(labelText: 'Name', errorText: error),
        ),
        const SizedBox(height: 9),
        DropdownButtonFormField(
          initialValue: member,
          decoration: const InputDecoration(labelText: 'Assign to'),
          isExpanded: true,
          items: [
            const DropdownMenuItem(value: '', child: Text('Unassigned')),
            for (final entry in widget.trip.members.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(record(entry.value)['name'] as String),
              ),
          ],
          onChanged: (value) => setState(() => member = value!),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          try {
            final value = checkedText(name.text, 'Name', 80);
            Navigator.of(context).pop({
              'id': widget.item?['id'] ?? newId(),
              'name': value,
              'assignee': member,
              'done': widget.item?['done'] == true,
            });
          } on PlanException catch (exception) {
            setState(() => error = exception.message);
          }
        },
        child: const Text('Save'),
      ),
    ],
  );
}
