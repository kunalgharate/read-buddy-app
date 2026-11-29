import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:read_buddy_app/core/di/injection.dart';
import 'package:read_buddy_app/core/theme/app_colors.dart';
import 'package:read_buddy_app/core/utils/error_handler.dart';
import 'package:read_buddy_app/core/utils/secure_storage_utils.dart';
import 'package:read_buddy_app/features/bookcrud/domain/entities/book_variant_entity.dart';
import 'package:read_buddy_app/features/bookcrud/domain/usecases/create_variant.dart';
import 'package:read_buddy_app/features/books/domain/entities/book.dart';
import 'package:read_buddy_app/features/books/domain/usecases/get_books.dart';

class MediaDonationPage extends StatefulWidget {
  const MediaDonationPage({super.key, required this.isVideo});

  final bool isVideo;

  @override
  State<MediaDonationPage> createState() => _MediaDonationPageState();
}

class _MediaDonationPageState extends State<MediaDonationPage> {
  final _formKey = GlobalKey<FormState>();
  final _languageController = TextEditingController(text: 'English');
  final List<_DonationMediaPart> _parts = [];
  List<Book> _books = [];
  String? _bookId;
  String? _booksError;
  bool _loadingBooks = true;
  bool _submitting = false;

  String get _formatType => widget.isVideo ? 'videobook' : 'audiobook';
  String get _mediaLabel => widget.isVideo ? 'Video' : 'Audio';
  List<String> get _allowedExtensions => widget.isVideo
      ? const ['mp4', 'mov', 'm4v', 'webm']
      : const ['mp3', 'm4a', 'aac', 'wav', 'ogg'];

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  @override
  void dispose() {
    _languageController.dispose();
    for (final part in _parts) {
      part.titleController.dispose();
    }
    super.dispose();
  }

  Future<void> _loadBooks() async {
    setState(() {
      _loadingBooks = true;
      _booksError = null;
    });
    try {
      final books = await getIt<GetBooks>()();
      if (!mounted) return;
      setState(() {
        _books = books;
        _loadingBooks = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _booksError = ErrorHandler.getErrorMessage(error);
        _loadingBooks = false;
      });
    }
  }

  Future<void> _pickMedia() async {
    final remaining = 20 - _parts.length;
    if (remaining <= 0) {
      _showMessage('You can add up to 20 ${_mediaLabel.toLowerCase()} parts.');
      return;
    }

    final FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: _allowedExtensions,
      );
    } catch (error) {
      if (mounted) _showMessage(ErrorHandler.getErrorMessage(error));
      return;
    }
    if (result == null || !mounted) return;

    final selected = result.files.take(remaining).toList();
    if (selected.any((file) => file.path == null || file.path!.isEmpty)) {
      _showMessage('Could not access one of the selected files.');
      return;
    }
    if (selected.any((file) => file.size > 200 * 1024 * 1024)) {
      _showMessage('Each file must be smaller than 200 MB.');
      return;
    }

    setState(() {
      for (final file in selected) {
        final name = file.name;
        final dot = name.lastIndexOf('.');
        final title = dot > 0 ? name.substring(0, dot) : name;
        _parts.add(
          _DonationMediaPart(
            file: File(file.path!),
            fileName: name,
            titleController: TextEditingController(text: title),
          ),
        );
      }
    });
    if (result.files.length > remaining) {
      _showMessage('Only the first $remaining selected files were added.');
    }
  }

  void _removePart(int index) {
    final part = _parts.removeAt(index);
    part.titleController.dispose();
    setState(() {});
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    if (_parts.isEmpty) {
      _showMessage('Add at least one ${_mediaLabel.toLowerCase()} part.');
      return;
    }

    setState(() => _submitting = true);
    try {
      final user = await getIt<SecureStorageUtil>().getUser();
      if (!mounted) return;
      if (user == null || user.id.isEmpty) {
        _showMessage('Please sign in again before donating.');
        return;
      }

      final mediaParts = _parts
          .asMap()
          .entries
          .map(
            (entry) => MediaPartEntity(
              partNumber: entry.key + 1,
              title: entry.value.titleController.text.trim(),
              duration: 0,
            ),
          )
          .toList();
      final variant = BookVariantEntity(
        id: '',
        bookId: _bookId!,
        language: _languageController.text.trim(),
        donorId: user.id,
        formats: [
          BookFormatEntity(
            type: _formatType,
            donorId: user.id,
            totalDuration: 0,
            parts: mediaParts,
          ),
        ],
      );
      await getIt<CreateVariantUsecase>()(
        variant,
        audioParts:
            widget.isVideo ? const [] : _parts.map((part) => part.file).toList(),
        videoParts:
            widget.isVideo ? _parts.map((part) => part.file).toList() : const [],
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${_mediaLabel} book donation submitted. Thank you!'),
          backgroundColor: AppColors.primary,
        ),
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      _showMessage(ErrorHandler.getErrorMessage(error));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isVideo ? 'Donate a Video Book' : 'Donate an Audiobook';
    return Scaffold(
      appBar: AppBar(title: Text(title), centerTitle: true),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Choose a book and upload its ${_mediaLabel.toLowerCase()} parts.',
              style: TextStyle(
                color: AppColors.textSecondaryColor(context),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            if (_loadingBooks)
              const Center(child: CircularProgressIndicator())
            else if (_booksError != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_booksError!),
                  TextButton(
                    onPressed: _loadBooks,
                    child: const Text('Retry'),
                  ),
                ],
              )
            else if (_books.isEmpty)
              const Text('No books are available to attach media to.')
            else
              DropdownButtonFormField<String>(
                initialValue: _bookId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Book',
                  border: OutlineInputBorder(),
                ),
                items: _books
                    .map(
                      (book) => DropdownMenuItem(
                        value: book.id,
                        child: Text(
                          book.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _submitting
                    ? null
                    : (id) => setState(() => _bookId = id),
                validator: (id) =>
                    id == null || id.isEmpty ? 'Select a book' : null,
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _languageController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Language',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Language is required'
                  : null,
            ),
            const SizedBox(height: 20),
            Text(
              '${_mediaLabel} parts (${_parts.length}/20)',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed:
                  _submitting ||
                          _loadingBooks ||
                          _booksError != null ||
                          _books.isEmpty
                      ? null
                      : _pickMedia,
              icon: const Icon(Icons.upload_file),
              label: Text('Add ${_mediaLabel.toLowerCase()} files'),
            ),
            for (var index = 0; index < _parts.length; index++)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _parts[index].fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            onPressed:
                                _submitting ? null : () => _removePart(index),
                            icon: const Icon(Icons.close),
                            tooltip: 'Remove part',
                          ),
                        ],
                      ),
                      TextFormField(
                        controller: _parts[index].titleController,
                        decoration: InputDecoration(
                          labelText: 'Part ${index + 1} title',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) => value == null ||
                                value.trim().isEmpty
                            ? 'Part title is required'
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitting ||
                      _loadingBooks ||
                      _booksError != null ||
                      _books.isEmpty
                  ? null
                  : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('Submit ${_mediaLabel.toLowerCase()} donation'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DonationMediaPart {
  const _DonationMediaPart({
    required this.file,
    required this.fileName,
    required this.titleController,
  });

  final File file;
  final String fileName;
  final TextEditingController titleController;
}
