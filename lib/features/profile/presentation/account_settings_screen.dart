import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../friends/presentation/friends_providers.dart';
import '../../home/data/home_service.dart';
import '../data/account_model.dart';
import '../data/account_repository.dart';
import '../data/web_image_picker_stub.dart'
    if (dart.library.js_interop) '../data/web_image_picker_web.dart';

// Halaman Pengaturan Akun
class AccountSettingScreen extends ConsumerStatefulWidget {
  final String? initialName;

  const AccountSettingScreen({super.key, this.initialName});

  @override
  ConsumerState<AccountSettingScreen> createState() =>
      _AccountSettingScreenState();
}

class _AccountSettingScreenState extends ConsumerState<AccountSettingScreen> {
  static const int _bioMax = 160;
  static const Color _danger = Color(0xFFC0392B);
  static const Color _peach = Color(0xFFEAD8CD);
  static const String _mediaBaseUrl = 'http://127.0.0.1:8000/media/avatars/';

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameC;
  late final TextEditingController _usernameC;
  late final TextEditingController _emailC;
  late final TextEditingController _readingGoalC;
  late final TextEditingController _bioC;

  AccountModel? _initialAccount;
  File? _pickedAvatarFile;
  Uint8List? _pickedAvatarBytes;
  String? _pickedAvatarName;
  int _avatarCacheBust = 0;
  bool _initialized = false;
  bool _isSaving = false;
  final bool _isUploadingAvatar = false;

  Map<String, String> _serverErrors = {};

  bool get _isBusy => _isSaving || _isUploadingAvatar;

  @override
  void initState() {
    super.initState();
    final fallbackName = (widget.initialName ?? '').trim();
    _nameC = TextEditingController(text: fallbackName);
    _usernameC = TextEditingController();
    _emailC = TextEditingController();
    _readingGoalC = TextEditingController();
    _bioC = TextEditingController();

    _nameC.addListener(() => setState(() {}));
    _bioC.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameC.dispose();
    _usernameC.dispose();
    _emailC.dispose();
    _readingGoalC.dispose();
    _bioC.dispose();
    super.dispose();
  }

  void _populateFromAccount(AccountModel account) {
    if (_initialized) return;
    _initialAccount = account;
    _nameC.text = account.name;
    _usernameC.text = account.username;
    _emailC.text = account.email;
    _readingGoalC.text = account.readingGoal ?? '';
    _bioC.text = account.bio ?? '';
    _initialized = true;
  }

  String _normalizeUsername(String raw) {
    return raw.trim().replaceFirst(RegExp(r'^@+'), '');
  }

  Map<String, dynamic> _buildChangedInput() {
    final initial = _initialAccount;
    final input = <String, dynamic>{};

    final name = _nameC.text.trim();
    final username = _normalizeUsername(_usernameC.text);
    final email = _emailC.text.trim();
    final readingGoal = _readingGoalC.text.trim();
    final bio = _bioC.text.trim();

    if (initial == null || name != initial.name.trim()) {
      input['name'] = name;
    }

    final initialUsername = _normalizeUsername(initial?.username ?? '');
    if (initial == null || username != initialUsername) {
      input['username'] = username;
    }

    if (initial == null || email != (initial.email).trim()) {
      input['email'] = email;
    }

    final initialGoal = (initial?.readingGoal ?? '').trim();
    if (initial == null || readingGoal != initialGoal) {
      input['readingGoal'] = readingGoal.isEmpty ? null : readingGoal;
    }

    final initialBio = (initial?.bio ?? '').trim();
    if (initial == null || bio != initialBio) {
      input['bio'] = bio.isEmpty ? null : bio;
    }

    return input;
  }

  String? _resolveFieldError(String key, String? clientError) {
    return _serverErrors[key] ?? clientError;
  }

  String? _resolveAvatarUrl(String? rawPath) {
    final trimmed = rawPath?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }

    final baseUrl =
        (trimmed.startsWith('http://') || trimmed.startsWith('https://'))
        ? trimmed
        : '$_mediaBaseUrl${trimmed.split('/').last.trim()}';

    if (_avatarCacheBust == 0) return baseUrl;
    final separator = baseUrl.contains('?') ? '&' : '?';
    return '$baseUrl${separator}v=$_avatarCacheBust';
  }

  ImageProvider? _buildAvatarProvider(AccountModel account) {
    if (_pickedAvatarBytes != null && _pickedAvatarBytes!.isNotEmpty) {
      return MemoryImage(_pickedAvatarBytes!);
    }

    if (!kIsWeb && _pickedAvatarFile != null) {
      return FileImage(_pickedAvatarFile!);
    }

    final avatarUrl = _resolveAvatarUrl(account.avatarPath);
    if (avatarUrl == null || avatarUrl.isEmpty) {
      return null;
    }

    return NetworkImage(avatarUrl);
  }

  // Pilih foto profil (bytes di Web, file lokal di non-Web)
  Future<void> _pickAndUploadAvatar() async {
    if (_isBusy) return;

    if (kIsWeb) {
      final picked = await pickImageFromBrowser();
      debugPrint(
        '[AVATAR PICK WEB] picked=${picked != null}, '
        'name=${picked?.name}, bytes=${picked?.bytes.length}',
      );
      if (picked == null || picked.bytes.isEmpty) return;

      setState(() {
        _pickedAvatarBytes = picked.bytes;
        _pickedAvatarFile = null;
        _pickedAvatarName = picked.name;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Preview "${picked.name}" siap. Klik Simpan Perubahan.',
          ),
        ),
      );
      return;
    }

    final PlatformFile? pickedFile = await FilePicker.pickFile(
      type: FileType.image,
    );
    final filePath = pickedFile?.path;
    if (pickedFile == null || filePath == null || filePath.isEmpty) return;

    final nativeFile = File(filePath);
    final bytes = await nativeFile.readAsBytes();
    if (bytes.isEmpty) return;

    setState(() {
      _pickedAvatarBytes = bytes;
      _pickedAvatarFile = nativeFile;
      _pickedAvatarName = pickedFile.name;
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Preview "${pickedFile.name}" siap. Klik Simpan Perubahan.',
        ),
      ),
    );
  }

  bool get _hasPickedAvatar =>
      (_pickedAvatarBytes != null && _pickedAvatarBytes!.isNotEmpty) ||
      (!kIsWeb && _pickedAvatarFile != null);

  Future<void> _save() async {
    if (_isBusy) return;

    setState(() => _serverErrors = {});
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();

    final changedInput = _buildChangedInput();
    final hasAvatarChange = _hasPickedAvatar;

    if (changedInput.isEmpty && !hasAvatarChange) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada perubahan untuk disimpan.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final repo = ref.read(accountRepositoryProvider);
      AccountModel? updated = _initialAccount;

      if (_pickedAvatarBytes != null && _pickedAvatarBytes!.isNotEmpty) {
        final filename = _pickedAvatarName ?? 'avatar.jpg';
        debugPrint(
          '[AVATAR SAVE] uploadAvatarBytes filename=$filename, '
          'bytesLength=${_pickedAvatarBytes!.length}',
        );
        updated = await repo.uploadAvatarBytes(
          bytes: _pickedAvatarBytes!,
          filename: filename,
        );
        _avatarCacheBust = DateTime.now().millisecondsSinceEpoch;
        _initialAccount = updated;
        debugPrint('[AVATAR SAVE] sukses, avatarPath=${updated.avatarPath}');
      } else if (!kIsWeb && _pickedAvatarFile != null) {
        debugPrint(
          '[AVATAR SAVE] uploadAvatar file=${_pickedAvatarFile!.path}',
        );
        updated = await repo.uploadAvatar(_pickedAvatarFile!);
        _avatarCacheBust = DateTime.now().millisecondsSinceEpoch;
        _initialAccount = updated;
        debugPrint('[AVATAR SAVE] sukses, avatarPath=${updated.avatarPath}');
      }

      if (changedInput.isNotEmpty) {
        updated = await repo.updateAccount(changedInput);
        _initialAccount = updated;
      }

      if (updated != null) {
        ref.invalidate(myAccountProvider);
        ref.invalidate(homeDataProvider);
        ref.invalidate(headerInfoProvider);
      }

      if (!mounted) return;
      setState(() {
        _pickedAvatarFile = null;
        _pickedAvatarBytes = null;
        _pickedAvatarName = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan akun berhasil diperbarui.')),
      );
      Navigator.of(context).pop(updated ?? true);
    } on AccountRepositoryException catch (e) {
      debugPrint('[AVATAR SAVE ERROR] ${e.message} | ${e.fieldErrors}');
      if (!mounted) return;
      final mapped = <String, String>{};
      e.fieldErrors.forEach((field, messages) {
        if (messages.isNotEmpty) {
          final normalizedKey = switch (field) {
            'reading_goal' => 'readingGoal',
            'avatar_path' => 'avatarPath',
            _ => field,
          };
          mapped[normalizedKey] = messages.first;
        }
      });

      setState(() => _serverErrors = mapped);
      _formKey.currentState?.validate();

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e, st) {
      debugPrint('[AVATAR SAVE EXCEPTION] $e\n$st');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menyimpan perubahan: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accountAsync = ref.watch(myAccountProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: accountAsync.when(
                loading: () => const FormSectionSkeleton(),
                error: (err, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Gagal memuat data akun: $err',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => ref.invalidate(myAccountProvider),
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (account) {
                  _populateFromAccount(account);

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async {
                      if (_isBusy) return;
                      _initialized = false;
                      ref.invalidate(myAccountProvider);
                      await ref.read(myAccountProvider.future);
                    },
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildAccountCard(account),
                            const SizedBox(height: 20),
                            _buildSaveButton(),
                            const SizedBox(height: 16),
                            _buildFooter(),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 10),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Kembali',
            onPressed: _isBusy ? null : () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          ),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pengaturan & Profil',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    fontFamily: 'Serif',
                  ),
                ),
                Text(
                  'Kelola identitas & preferensi baca',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: _isBusy
                ? AppColors.primary.withValues(alpha: 0.6)
                : AppColors.primary,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: _isBusy ? null : _save,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isSaving)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    else
                      const Icon(Icons.check, size: 16, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      _isSaving ? 'Menyimpan...' : 'Simpan',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(AccountModel account) {
    final alphaDashRegex = RegExp(r'^[A-Za-z0-9_-]+$');
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardHeader(),
          const SizedBox(height: 14),
          _buildPhotoRow(account),
          const SizedBox(height: 16),
          _buildLabel('Nama'),
          _buildTextField(
            controller: _nameC,
            enabled: !_isBusy,
            icon: Icons.person_outline,
            validator: (v) {
              final t = (v ?? '').trim();
              String? clientErr;
              if (t.isEmpty) {
                clientErr = 'Nama tidak boleh kosong';
              } else if (t.length > 255) {
                clientErr = 'Nama maksimal 255 karakter';
              }
              return _resolveFieldError('name', clientErr);
            },
          ),
          const SizedBox(height: 14),
          _buildLabel('Nama Pengguna'),
          _buildTextField(
            controller: _usernameC,
            enabled: !_isBusy,
            icon: Icons.alternate_email,
            validator: (v) {
              final t = _normalizeUsername(v ?? '');
              String? clientErr;
              if (t.isEmpty) {
                clientErr = 'Nama pengguna tidak boleh kosong';
              } else if (t.length < 3 || t.length > 50) {
                clientErr = 'Nama pengguna harus 3–50 karakter';
              } else if (!alphaDashRegex.hasMatch(t)) {
                clientErr = 'Hanya boleh huruf, angka, tanda hubung (-), atau garis bawah (_)';
              }
              return _resolveFieldError('username', clientErr);
            },
          ),
          const SizedBox(height: 14),
          _buildLabel('Alamat Email'),
          _buildTextField(
            controller: _emailC,
            enabled: !_isBusy,
            icon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              final t = (v ?? '').trim();
              String? clientErr;
              if (t.isEmpty) {
                clientErr = 'Email tidak boleh kosong';
              } else if (t.length > 255 || !emailRegex.hasMatch(t)) {
                clientErr = 'Format email tidak valid';
              }
              return _resolveFieldError('email', clientErr);
            },
          ),
          const SizedBox(height: 14),
          _buildLabel('Bio Singkat'),
          _buildTextField(
            controller: _bioC,
            enabled: !_isBusy,
            minLines: 4,
            maxLines: 4,
            inputFormatters: [LengthLimitingTextInputFormatter(_bioMax)],
            validator: (v) {
              final t = (v ?? '').trim();
              String? clientErr;
              if (t.length > _bioMax) {
                clientErr = 'Bio maksimal $_bioMax karakter';
              }
              return _resolveFieldError('bio', clientErr);
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tampil di profil publik & ruang diskusi.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                '${_bioC.text.length}/$_bioMax',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCardHeader() {
    return Row(
      children: [
        Container(
          width: 8,
          height: 24,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            'Data Akun & Profil',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              fontFamily: 'Serif',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPhotoRow(AccountModel account) {
    final name = _nameC.text.trim();
    final goalText = _readingGoalC.text.trim().isNotEmpty
        ? _readingGoalC.text.trim()
        : ((account.readingGoal ?? '').trim().isNotEmpty
              ? (account.readingGoal ?? '').trim()
              : 'Target bacaan belum diatur');
    final avatarProvider = _buildAvatarProvider(account);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 68,
            height: 68,
            child: Stack(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.cardBackground,
                    border: Border.all(color: _peach, width: 2),
                    image: avatarProvider != null
                        ? DecorationImage(
                            image: avatarProvider,
                            fit: BoxFit.cover,
                            onError: (_, _) {
                              debugPrint(
                                '[AVATAR IMAGE ERROR] gagal memuat $avatarProvider',
                              );
                            },
                          )
                        : null,
                  ),
                  child: _isUploadingAvatar
                      ? const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : (avatarProvider == null
                            ? const Icon(
                                Icons.person_outline,
                                size: 28,
                                color: AppColors.textMuted,
                              )
                            : null),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 2),
                    ),
                    child: const Icon(
                      Icons.photo_camera,
                      size: 11,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? '-' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    fontFamily: 'Serif',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  goalText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: _isBusy ? null : _pickAndUploadAvatar,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: _peach),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(_isUploadingAvatar ? 'Mengunggah...' : 'Ubah Foto'),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    bool enabled = true,
    IconData? icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
    int minLines = 1,
    int maxLines = 1,
  }) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c),
    );

    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      validator: validator,
      inputFormatters: inputFormatters,
      minLines: minLines,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        suffixIcon: icon == null
            ? null
            : Icon(icon, size: 20, color: AppColors.textMuted),
        enabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.primary),
        disabledBorder: border(AppColors.border),
        errorBorder: border(_danger),
        focusedErrorBorder: border(_danger),
        errorStyle: const TextStyle(fontSize: 11, color: _danger),
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _isBusy ? null : _save,
        icon: _isSaving
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.save_outlined, size: 20),
        label: Text(
          _isSaving ? 'Menyimpan Perubahan...' : 'Simpan Perubahan',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return const Center(
      child: Text(
        'Pagesy Mobile v1.0 • Ruang Tenang Membaca',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 11, color: AppColors.textMuted),
      ),
    );
  }
}
