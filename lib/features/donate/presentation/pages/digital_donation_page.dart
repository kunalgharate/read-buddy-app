import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:read_buddy_app/core/di/injection.dart';
import 'package:read_buddy_app/core/theme/app_colors.dart';
import 'package:read_buddy_app/features/category_crud/domain/entity/category_enity.dart';
import 'package:read_buddy_app/features/category_crud/presentation/bloc/bloc/category_bloc.dart';
import 'package:read_buddy_app/features/donate/data/datasources/donate_remote_datasource.dart';

/// Donate an ebook by file and/or link.
///
/// Matches the web Contribute → Digital Book flow
/// (`POST /v1/donations/createDigitalDonation`).
class DigitalDonationPage extends StatefulWidget {
  const DigitalDonationPage({super.key});

  @override
  State<DigitalDonationPage> createState() => _DigitalDonationPageState();
}

class _DigitalDonationPageState extends State<DigitalDonationPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _languageController = TextEditingController(text: 'English');
  final _descriptionController = TextEditingController();
  final _linkController = TextEditingController();

  CategoryEntity? _category;
  final List<String> _links = [];
  final List<String> _filePaths = [];
  final List<String> _fileNames = [];
  String? _coverPath;
  String? _coverName;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    context.read<CategoryBloc>().add(LoadCategories());
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _languageController.dispose();
    _descriptionController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  Future<void> _pickEbookFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'epub'],
    );
    if (result == null || !mounted) return;
    setState(() {
      for (final file in result.files) {
        final path = file.path;
        if (path == null || path.isEmpty) continue;
        _filePaths.add(path);
        _fileNames.add(file.name);
      }
    });
  }

  Future<void> _pickCover() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
    );
    if (result == null || !mounted) return;
    final file = result.files.single;
    if (file.path == null || file.path!.isEmpty) return;
    setState(() {
      _coverPath = file.path;
      _coverName = file.name;
    });
  }

  void _addLink() {
    final raw = _linkController.text.trim();
    if (raw.isEmpty) return;
    final uri = Uri.tryParse(raw);
    final ok = uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid http(s) link')),
      );
      return;
    }
    setState(() {
      _links.add(raw);
      _linkController.clear();
    });
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;
    if (_links.isEmpty && _filePaths.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one ebook file or a download link'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await getIt<DonateRemoteDataSource>().createDigitalDonation(
        bookName: _titleController.text.trim(),
        author: _authorController.text.trim(),
        category: _category?.title,
        description: _descriptionController.text.trim(),
        language: _languageController.text.trim(),
        ebookLinks: List<String>.from(_links),
        ebookFilePaths: List<String>.from(_filePaths),
        coverImagePath: _coverPath,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Digital book submitted. Thank you!'),
          backgroundColor: Color(0xFF2CE07F),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not submit the donation. Please try again.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Donate a Digital Book'),
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Share an ebook as a file (PDF or EPUB) or as a link.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondaryColor(context),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Book title',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Title is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _authorController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Author (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _languageController,
              decoration: const InputDecoration(
                labelText: 'Language',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            BlocBuilder<CategoryBloc, CategoryState>(
              builder: (context, state) {
                final categories =
                    state is CategoryLoaded ? state.categories : const <CategoryEntity>[];
                return DropdownButtonFormField<String>(
                  initialValue: _category?.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Category (optional)',
                    border: OutlineInputBorder(),
                  ),
                  items: categories
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.title, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (id) {
                    setState(() {
                      _category = categories.cast<CategoryEntity?>().firstWhere(
                            (c) => c?.id == id,
                            orElse: () => null,
                          );
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Ebook files',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimaryColor(context),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _submitting ? null : _pickEbookFiles,
              icon: const Icon(Icons.upload_file),
              label: const Text('Add PDF or EPUB'),
            ),
            for (var i = 0; i < _fileNames.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.insert_drive_file_outlined),
                title: Text(_fileNames[i], maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: _submitting
                      ? null
                      : () => setState(() {
                            _fileNames.removeAt(i);
                            _filePaths.removeAt(i);
                          }),
                ),
              ),
            const SizedBox(height: 12),
            Text(
              'Or add download links',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimaryColor(context),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _linkController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      hintText: 'https://…',
                      border: OutlineInputBorder(),
                    ),
                    onFieldSubmitted: (_) => _addLink(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _submitting ? null : _addLink,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            for (final link in _links)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.link),
                title: Text(link, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: _submitting
                      ? null
                      : () => setState(() => _links.remove(link)),
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _submitting ? null : _pickCover,
              icon: const Icon(Icons.image_outlined),
              label: Text(_coverName ?? 'Add cover image (optional)'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitting ? null : _submit,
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
                  : const Text('Submit digital donation'),
            ),
          ],
        ),
      ),
    );
  }
}
