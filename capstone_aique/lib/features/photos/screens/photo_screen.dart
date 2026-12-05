import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../users/providers/auth_provider.dart';
import '../services/photo_service.dart';

class PhotoScreen extends StatefulWidget {
  const PhotoScreen({super.key});

  @override
  State<PhotoScreen> createState() => _PhotoScreenState();
}

class _PhotoScreenState extends State<PhotoScreen> {
  final PhotoService _service = PhotoService();

  List<String> _photos = [];
  bool _isLoading = true;
  bool _isBusy = false;

  String? get _userId => context.read<AuthProvider>().user?.uid;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadPhotos();
    });
  }

  Future<void> _loadPhotos() async {
    final userId = _userId;

    if (userId == null) return;

    try {
      final photos = await _service.loadPhotos(userId);

      if (!mounted || _userId != userId) return;

      setState(() {
        _photos = photos;
      });
    } catch (e) {
      _showMessage('Unable to load photos: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addPhoto(ImageSource source) async {
    final userId = _userId;

    if (userId == null || _isBusy) return;

    setState(() => _isBusy = true);

    try {
      final bytes = await _service.pickPhoto(source);

      if (bytes == null || !mounted || _userId != userId) {
        return;
      }

      final updated = [_service.encodePhoto(bytes), ..._photos];

      await _service.savePhotos(userId, updated);

      if (!mounted || _userId != userId) return;

      setState(() => _photos = updated);

      _showMessage('Photo saved successfully.');
    } catch (e) {
      _showMessage('Unable to add photo: $e');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _deletePhoto(int index) async {
    final userId = _userId;

    if (userId == null || _isBusy) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Photo'),
        content: const Text('Are you sure you want to delete this photo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted || _userId != userId || _isBusy) {
      return;
    }

    setState(() => _isBusy = true);

    try {
      final updated = List<String>.from(_photos)..removeAt(index);

      await _service.savePhotos(userId, updated);

      if (!mounted || _userId != userId) return;

      setState(() => _photos = updated);

      _showMessage('Photo deleted.');
    } catch (e) {
      _showMessage('Unable to delete photo: $e');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  void _previewPhoto(String photo) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(dialogContext),
              ),
            ),
            Flexible(
              child: InteractiveViewer(
                child: Image.memory(
                  _service.decodePhoto(photo),
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPhotoOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.pop(sheetContext);
                _addPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(sheetContext);
                _addPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppHeader(username: auth.username),
      drawer: AppDrawer(username: auth.username, email: auth.email),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Saved Places',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '${_photos.length} saved photos',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          if (_isBusy) const LinearProgressIndicator(),
          const SizedBox(height: 12),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _photos.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.photo_camera_outlined,
                          size: 72,
                          color: AppColors.textSecondary,
                        ),
                        SizedBox(height: 16),
                        Text('No saved photos yet.'),
                        Text('Tap + to add a photo.'),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 260,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                    itemCount: _photos.length,
                    itemBuilder: (context, index) {
                      final photo = _photos[index];

                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            GestureDetector(
                              onTap: () => _previewPhoto(photo),
                              child: Image.memory(
                                _service.decodePhoto(photo),
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 6,
                              right: 6,
                              child: CircleAvatar(
                                backgroundColor: Colors.white,
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.error,
                                  ),
                                  onPressed: _isBusy
                                      ? null
                                      : () => _deletePhoto(index),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add Photo',
        onPressed: _isBusy || _isLoading ? null : _showPhotoOptions,
        child: const Icon(Icons.add_a_photo),
      ),
    );
  }
}
