import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/ui/state_views.dart';
import '../books/book.dart';
import '../books/widgets/book_cover.dart';
import 'reading_entry.dart';
import 'reading_status.dart';
import 'shelf_model.dart';

/// Add or edit one reading row. The progress validator depends on the status
/// and on the catalogue's page count; both orders of input are covered.
class EntryFormScreen extends StatefulWidget {
  const EntryFormScreen({super.key, this.entry, this.book});

  final ReadingEntry? entry;
  final Book? book;

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _progress;
  late final TextEditingController _notes;

  late ReadingStatus _status;
  int? _rating;
  bool _dirty = false;
  bool _saving = false;

  bool get _editing => widget.entry != null;

  String get _title =>
      widget.entry?.title ?? widget.book?.title ?? 'Unknown book';

  List<String> get _authors {
    final entry = widget.entry;
    if (entry != null) return entry.authors;
    return widget.book?.authors ?? const [];
  }

  int? get _totalPages => widget.entry?.totalPages ?? widget.book?.pages;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _progress = TextEditingController(
      text: entry == null ? '' : entry.progress.toString(),
    );
    _notes = TextEditingController(text: entry?.notes ?? '');
    _status = entry?.status ?? ReadingStatus.want;
    _rating = entry?.rating;
  }

  @override
  void dispose() {
    _progress.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _touch() {
    if (!_dirty) setState(() => _dirty = true);
  }

  String? _validateProgress(String? value) {
    final text = (value ?? '').trim();
    // "Want to read" means nothing has been read yet, so an empty box is a
    // legitimate 0 and must not block the save.
    if (text.isEmpty && _status == ReadingStatus.want) return null;
    if (text.isEmpty) return 'Pages read is required';
    final parsed = int.tryParse(text);
    if (parsed == null) return 'Enter a whole number';
    if (parsed < 0) return 'Cannot be negative';
    final total = _totalPages;
    if (total != null && parsed > total) {
      return 'Only $total pages in this book';
    }
    if (_status == ReadingStatus.finished && total != null && parsed != total) {
      return 'A finished book is read to page $total';
    }
    return null;
  }

  ReadingEntry _buildEntry() {
    final existing = widget.entry;
    final book = widget.book;
    final now = DateTime.now();
    final status = _status;
    final startedAt = status == ReadingStatus.want
        ? null
        : (existing?.startedAt ?? now);
    final finishedAt = status == ReadingStatus.finished
        ? (existing?.finishedAt ?? now)
        : null;
    return ReadingEntry(
      id: existing?.id ?? '',
      workKey: existing?.workKey ?? book?.key ?? '',
      title: existing?.title ?? book?.title ?? 'Untitled',
      authors: existing?.authors ?? book?.authors ?? const [],
      coverId: existing?.coverId ?? book?.coverId,
      totalPages: existing?.totalPages ?? book?.pages,
      status: status,
      progress: int.tryParse(_progress.text.trim()) ?? 0,
      rating: _rating,
      notes: _notes.text.trim(),
      startedAt: startedAt,
      finishedAt: finishedAt,
      addedAt: existing?.addedAt ?? now,
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final model = context.read<ShelfModel>();
      final draft = _buildEntry();
      final saved = _editing
          ? await model.update(draft)
          : await model.create(draft);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _dirty = false;
      });
      Navigator.of(context).pop(saved);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(apiMessage(error))));
    }
  }

  Future<void> _confirmDiscard() async {
    if (_saving) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Discard these changes?'),
        content: const Text('The reading row has changes that are not saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      setState(() => _dirty = false);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _totalPages;
    return PopScope(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmDiscard());
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_editing ? 'Edit reading' : 'Add to shelf')),
        body: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            padding: const EdgeInsets.all(16),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              _bookHeader(),
              const SizedBox(height: 20),
              ..._fields(total),
              const SizedBox(height: 24),
              _saveButton(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bookHeader() => Row(
    children: [
      BookCover(
        coverId: widget.entry?.coverId ?? widget.book?.coverId,
        title: _title,
        width: 44,
        height: 66,
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_title, style: Theme.of(context).textTheme.titleMedium),
            Text(
              _authors.isEmpty ? 'Unknown author' : _authors.take(3).join(', '),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    ],
  );

  List<Widget> _fields(int? total) => [
    DropdownButtonFormField<ReadingStatus>(
      initialValue: _status,
      decoration: const InputDecoration(
        labelText: 'Status',
        prefixIcon: Icon(Icons.flag_outlined),
        border: OutlineInputBorder(),
      ),
      items: [
        for (final status in ReadingStatus.values)
          DropdownMenuItem(value: status, child: Text(status.label)),
      ],
      onChanged: (value) {
        if (value == null) return;
        setState(() => _status = value);
        _touch();
        _formKey.currentState?.validate();
      },
    ),
    const SizedBox(height: 16),
    TextFormField(
      controller: _progress,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      onChanged: (_) => _touch(),
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      validator: _validateProgress,
      decoration: InputDecoration(
        labelText: 'Pages read',
        prefixIcon: const Icon(Icons.auto_stories_outlined),
        suffixText: total == null ? 'pages' : 'of $total',
        border: const OutlineInputBorder(),
      ),
    ),
    const SizedBox(height: 16),
    DropdownButtonFormField<int?>(
      initialValue: _rating,
      decoration: const InputDecoration(
        labelText: 'Your rating',
        prefixIcon: Icon(Icons.star_outline),
        border: OutlineInputBorder(),
      ),
      items: [
        const DropdownMenuItem<int?>(value: null, child: Text('No rating')),
        for (var star = 1; star <= 5; star++)
          DropdownMenuItem<int?>(
            value: star,
            child: Text('$star ${star == 1 ? 'star' : 'stars'}'),
          ),
      ],
      onChanged: (value) {
        setState(() => _rating = value);
        _touch();
      },
    ),
    const SizedBox(height: 16),
    TextFormField(
      controller: _notes,
      minLines: 3,
      maxLines: 6,
      maxLength: 500,
      keyboardType: TextInputType.multiline,
      onChanged: (_) => _touch(),
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      decoration: const InputDecoration(
        labelText: 'Notes',
        alignLabelWithHint: true,
        border: OutlineInputBorder(),
      ),
    ),
  ];

  Widget _saveButton() => FilledButton(
    onPressed: _saving ? null : () => unawaited(_save()),
    child: _saving
        ? const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(_editing ? 'Save reading' : 'Add to shelf'),
  );
}
