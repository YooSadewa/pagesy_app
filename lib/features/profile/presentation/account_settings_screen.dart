import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';

// Halaman Pengaturan Akun
class AccountSettingScreen extends StatefulWidget {
  final String initialName;

  const AccountSettingScreen({super.key, this.initialName = 'Budi Santoso'});

  @override
  State<AccountSettingScreen> createState() => _AccountSettingScreenState();
}

class _AccountSettingScreenState extends State<AccountSettingScreen> {
  static const int _bioMax = 160;
  static const Color _danger = Color(0xFFC0392B);
  static const Color _peach = Color(0xFFEAD8CD);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameC;
  late final TextEditingController _usernameC;
  late final TextEditingController _emailC;
  late final TextEditingController _bioC;

  @override
  void initState() {
    super.initState();
    final handle = widget.initialName.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    _nameC = TextEditingController(text: widget.initialName);
    _usernameC = TextEditingController(text: '@$handle');
    _emailC = TextEditingController(text: '$handle@example.com');
    _bioC = TextEditingController(text: 'Pecinta buku non-fiksi dan filsafat.');
    _nameC.addListener(() => setState(() {}));
    _bioC.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameC.dispose();
    _usernameC.dispose();
    _emailC.dispose();
    _bioC.dispose();
    super.dispose();
  }

  // Simpan perubahan
  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Perubahan disimpan (contoh, belum ke server)')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            _buildTopBar(),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Card data akun & profil
                      _buildAccountCard(),
                      const SizedBox(height: 20),

                      // Tombol simpan
                      _buildSaveButton(),
                      const SizedBox(height: 16),

                      // Footer versi
                      _buildFooter(),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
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
          // Tombol kembali
          IconButton(
            tooltip: 'Kembali',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          ),

          // Judul & subjudul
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
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Tombol simpan kecil
          Material(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: _save,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check, size: 16, color: Colors.white),
                    SizedBox(width: 6),
                    Text(
                      'Simpan',
                      style: TextStyle(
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

  Widget _buildAccountCard() {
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
          // Header card
          _buildCardHeader(),
          const SizedBox(height: 14),

          // Foto profil
          _buildPhotoRow(),
          const SizedBox(height: 16),

          // Field nama
          _buildLabel('Nama'),
          _buildTextField(
            controller: _nameC,
            icon: Icons.person_outline,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Nama tidak boleh kosong' : null,
          ),
          const SizedBox(height: 14),

          // Field nama pengguna
          _buildLabel('Nama Pengguna'),
          _buildTextField(
            controller: _usernameC,
            icon: Icons.alternate_email,
            validator: (v) {
              final t = (v ?? '').trim().replaceFirst('@', '');
              return t.isEmpty ? 'Nama pengguna tidak boleh kosong' : null;
            },
          ),
          const SizedBox(height: 14),

          // Field email
          _buildLabel('Alamat Email'),
          _buildTextField(
            controller: _emailC,
            icon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim());
              return ok ? null : 'Format email tidak valid';
            },
          ),
          const SizedBox(height: 14),

          // Field bio
          _buildLabel('Bio Singkat'),
          _buildTextField(
            controller: _bioC,
            minLines: 4,
            maxLines: 4,
            inputFormatters: [LengthLimitingTextInputFormatter(_bioMax)],
          ),
          const SizedBox(height: 8),

          // Keterangan & penghitung bio
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tampil di profil publik & ruang diskusi.',
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ),
              Text(
                '${_bioC.text.length}/$_bioMax',
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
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
        // Garis aksen
        Container(
          width: 8,
          height: 24,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),

        // Judul card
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

  Widget _buildPhotoRow() {
    final name = _nameC.text.trim();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          // Avatar + ikon kamera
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
                  ),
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
                    child: const Icon(Icons.photo_camera, size: 11, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Nama & deskripsi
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
                const Text(
                  'Penggemar Sastra & Filsafat',
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Tombol ubah foto
          OutlinedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Ubah foto belum tersedia')),
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: _peach),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
            child: const Text('Ubah Foto'),
          ),
        ],
      ),
    );
  }

  // Label di atas field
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

  // Field input
  Widget _buildTextField({
    required TextEditingController controller,
    IconData? icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
    int minLines = 1,
    int maxLines = 1,
  }) {
    // Border dengan warna berbeda per state
    OutlineInputBorder border(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c),
        );

    return TextFormField(
      controller: controller,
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        suffixIcon: icon == null
            ? null
            : Icon(icon, size: 20, color: AppColors.textMuted),
        enabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.primary),
        errorBorder: border(_danger),
        focusedErrorBorder: border(_danger),
        errorStyle: const TextStyle(fontSize: 11, color: _danger),
      ),
    );
  }

  // Tombol simpan lebar
  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _save,
        icon: const Icon(Icons.save_outlined, size: 20),
        label: const Text(
          'Simpan Perubahan',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        ),
      ),
    );
  }

  // Teks versi aplikasi
  Widget _buildFooter() {
    return const Center(
      child: Text(
        'Pagesy Mobile v2.4.1 • Ruang Tenang Membaca',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 11, color: AppColors.textMuted),
      ),
    );
  }
}
