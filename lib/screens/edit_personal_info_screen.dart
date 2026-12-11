import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../providers/location_service.dart';
import '../services/file_picker_helper.dart';
import '../theme/app_colors.dart';
import '../widgets/common/safe_image.dart';
import '../widgets/common/minimal_widgets.dart';

class EditPersonalInfoScreen extends StatefulWidget {
  const EditPersonalInfoScreen({super.key});

  @override
  State<EditPersonalInfoScreen> createState() => _EditPersonalInfoScreenState();
}

class _EditPersonalInfoScreenState extends State<EditPersonalInfoScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _handleController;
  late TextEditingController _emailController;
  late TextEditingController _locationController;
  late TextEditingController _organizationController;
  late TextEditingController _bioController;

  String? _avatarUrl;
  bool _isSaving = false;
  bool _hasPhotoChanged = false;

  static const List<Map<String, String>> _presetAvatars = [
    {
      'name': 'Eyewitness 1',
      'url':
          'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=400&auto=format&fit=crop&q=80',
    },
    {
      'name': 'Eyewitness 2',
      'url':
          'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&auto=format&fit=crop&q=80',
    },
    {
      'name': 'Field Reporter',
      'url':
          'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80',
    },
    {
      'name': 'Investigative',
      'url':
          'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=400&auto=format&fit=crop&q=80',
    },
    {
      'name': 'Emergency Lead',
      'url':
          'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=400&auto=format&fit=crop&q=80',
    },
    {
      'name': 'Welfare Observer',
      'url':
          'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&auto=format&fit=crop&q=80',
    },
    {
      'name': 'Urban Witness',
      'url':
          'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400&auto=format&fit=crop&q=80',
    },
    {
      'name': 'Tactical Scout',
      'url':
          'https://images.unsplash.com/photo-1570295999919-56ceb5ecca61?w=400&auto=format&fit=crop&q=80',
    },
  ];

  @override
  void initState() {
    super.initState();
    final user = context.read<AppState>().currentUser;
    _nameController = TextEditingController(text: user.name);
    _handleController = TextEditingController(text: user.handle);
    _emailController = TextEditingController(text: user.email);
    _locationController = TextEditingController(text: user.location ?? '');
    _organizationController = TextEditingController(text: user.organization ?? '');
    _bioController = TextEditingController(text: user.bio);
    _avatarUrl = user.avatarUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _handleController.dispose();
    _emailController.dispose();
    _locationController.dispose();
    _organizationController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto({required bool fromCamera}) async {
    try {
      final picked = await pickFilePlatform(
        accept: 'image/*',
        fromCamera: fromCamera,
      );
      if (picked != null && picked.dataUrl != null) {
        setState(() {
          _avatarUrl = picked.dataUrl;
          _hasPhotoChanged = true;
        });
        if (mounted) {
          showGtSnackBar(
            context,
            message: 'Photo selected',
            duration: const Duration(seconds: 2),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        showGtSnackBar(
          context,
          message: 'Failed to pick photo: $e',
          tone: GtSnackTone.danger,
        );
      }
    }
  }

  void _showImageUrlDialog() {
    final palette = context.gt;
    final urlController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Image URL',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        content: TextField(
          controller: urlController,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: 'Image URL',
            floatingLabelBehavior: FloatingLabelBehavior.never,
            hintText: 'https://example.com/avatar.jpg',
            prefixIcon: Icon(Icons.link_rounded, color: palette.textMuted),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () {
              final url = urlController.text.trim();
              if (url.isNotEmpty &&
                  (url.startsWith('http://') || url.startsWith('https://'))) {
                setState(() {
                  _avatarUrl = url;
                  _hasPhotoChanged = true;
                });
                Navigator.pop(ctx);
              } else {
                showGtSnackBar(
                  context,
                  message: 'Enter a valid HTTP/HTTPS URL.',
                  tone: GtSnackTone.warning,
                );
              }
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  void _showPresetsSheet() {
    final palette = context.gt;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => GtSheetWrapper(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Preset Avatars',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.85,
              ),
              itemCount: _presetAvatars.length,
              itemBuilder: (ctx, index) {
                final preset = _presetAvatars[index];
                final isSelected = _avatarUrl == preset['url'];

                return Semantics(
                  button: true,
                  selected: isSelected,
                  excludeSemantics: true,
                  label: '${preset['name']} avatar',
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _avatarUrl = preset['url'];
                        _hasPhotoChanged = true;
                      });
                      Navigator.pop(ctx);
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected ? palette.verified : palette.border,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: UserAvatarWidget(
                            avatarUrl: preset['url'],
                            radius: 26,
                            name: preset['name'],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          preset['name']!,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? palette.verified : palette.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showChangePhotoOptions() {
    final palette = context.gt;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => GtSheetWrapper(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                header: true,
                child: Text(
                  'Profile Photo',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            ListTile(
              leading: Icon(Icons.camera_alt_outlined, color: palette.accent),
              title: const Text('Take Photo',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(fromCamera: true);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: palette.verified),
              title: const Text('Gallery',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(fromCamera: false);
              },
            ),
            ListTile(
              leading: Icon(Icons.palette_outlined, color: palette.textPrimary),
              title: const Text('Preset Avatar',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onTap: () {
                Navigator.pop(ctx);
                _showPresetsSheet();
              },
            ),
            ListTile(
              leading: Icon(Icons.link_rounded, color: palette.textPrimary),
              title: const Text('Image URL',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onTap: () {
                Navigator.pop(ctx);
                _showImageUrlDialog();
              },
            ),
            if (_avatarUrl != null && _avatarUrl!.isNotEmpty)
              ListTile(
                leading: Icon(Icons.delete_outline_rounded, color: palette.danger),
                title: Text(
                  'Reset Photo',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                    color: palette.danger,
                  ),
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _avatarUrl =
                        'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=200&auto=format&fit=crop&q=80';
                    _hasPhotoChanged = true;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);

    final appState = context.read<AppState>();
    try {
      await appState.updateCurrentUserProfile(
        name: _nameController.text.trim(),
        handle: _handleController.text.trim(),
        email: _emailController.text.trim(),
        location: _locationController.text.trim(),
        organization: _organizationController.text.trim(),
        bio: _bioController.text.trim(),
        avatarUrl: _avatarUrl,
      );

      if (mounted) {
        showGtSnackBar(
          context,
          message: 'Profile updated',
          tone: GtSnackTone.verified,
          icon: Icons.check_circle_rounded,
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        showGtSnackBar(
          context,
          message: 'Could not save: $e',
          tone: GtSnackTone.danger,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final appState = context.watch<AppState>();
    final currentUser = appState.currentUser;
    final locationService = context.watch<LocationService>();

    return Scaffold(
      backgroundColor: palette.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back_rounded, color: palette.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Personal Info'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: _isSaving ? null : _saveChanges,
              child: Text(
                _isSaving ? 'Saving...' : 'Save',
                style: TextStyle(
                  color: palette.accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: ResponsiveContainer(
          maxWidth: 640,
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Column(
                    children: [
                      Semantics(
                        button: true,
                        label: 'Change profile photo',
                        excludeSemantics: true,
                        child: InkWell(
                          onTap: _showChangePhotoOptions,
                          customBorder: const CircleBorder(),
                          child: Stack(
                            children: [
                              UserAvatarWidget(
                                avatarUrl: _avatarUrl,
                                radius: 44,
                                name: currentUser.name,
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: palette.ink,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: palette.surface, width: 2),
                                  ),
                                  child: Icon(
                                    Icons.camera_alt_rounded,
                                    color: palette.onInk,
                                    size: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: _showChangePhotoOptions,
                        child: const Text('Change Photo'),
                      ),
                      if (_hasPhotoChanged)
                        GtStatusChip(
                          label: 'Photo updated',
                          icon: Icons.check_circle_rounded,
                          foreground: palette.verified,
                          background: palette.verifiedSoft,
                          borderColor: palette.verifiedBorder,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _buildTextField(
                  context,
                  controller: _nameController,
                  label: 'Name',
                  hint: 'Your name',
                  icon: Icons.person_outline_rounded,
                  validator: (value) =>
                      (value == null || value.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  context,
                  controller: _handleController,
                  label: 'Username',
                  hint: '@username',
                  icon: Icons.alternate_email_rounded,
                  validator: (value) =>
                      (value == null || value.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  context,
                  controller: _emailController,
                  label: 'Email',
                  hint: 'name@example.com',
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value != null && value.trim().isNotEmpty) {
                      final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
                      if (!emailRegex.hasMatch(value.trim())) {
                        return 'Enter a valid email';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  context,
                  controller: _locationController,
                  label: 'Location',
                  hint: 'City, Country',
                  icon: Icons.location_on_outlined,
                  suffix: TextButton.icon(
                    onPressed: () {
                      final resolved = locationService.displayLocationName;
                      if (resolved.isNotEmpty) {
                        setState(() {
                          _locationController.text = resolved;
                        });
                        showGtSnackBar(
                          context,
                          message: 'Location set to $resolved',
                          duration: const Duration(seconds: 2),
                        );
                      }
                    },
                    icon: Icon(Icons.my_location_rounded, size: 15, color: palette.accent),
                    label: Text('Use GPS',
                        style: TextStyle(fontSize: 12, color: palette.accent)),
                  ),
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  context,
                  controller: _organizationController,
                  label: 'Organization',
                  hint: 'Publication or group',
                  icon: Icons.business_outlined,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  context,
                  controller: _bioController,
                  label: 'Bio',
                  hint: 'Short bio',
                  icon: Icons.notes_rounded,
                  maxLines: 3,
                  maxLength: 240,
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: palette.surfaceSubtle,
                    borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow(context, 'Trust Score', '${currentUser.trustScore}%',
                          palette.verified),
                      Divider(height: 16, color: palette.divider),
                      _buildInfoRow(context, 'Tier', currentUser.tier, palette.accent),
                      Divider(height: 16, color: palette.divider),
                      _buildInfoRow(
                          context, 'Device', currentUser.deviceModel, palette.textPrimary),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: double.infinity, minHeight: 50),
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveChanges,
                    child: Text(_isSaving ? 'Saving...' : 'Save Changes'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    BuildContext context, {
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    int? maxLength,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    final palette = context.gt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Text(
                  label,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            ?suffix,
          ],
        ),
        const SizedBox(height: 6),
        Semantics(
          label: label,
          child: TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            maxLength: maxLength,
            validator: validator,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: Icon(icon, color: palette.textMuted, size: 19),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    String title,
    String value,
    Color valueColor,
  ) {
    final palette = context.gt;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            color: palette.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
