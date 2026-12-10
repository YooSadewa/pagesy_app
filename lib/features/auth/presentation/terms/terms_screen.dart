import 'package:flutter/material.dart';

class TermsSection {
  final String? heading;
  final String body;
  const TermsSection({this.heading, required this.body});
}

class TermsContent {
  final String title;
  final String intro;
  final List<TermsSection> sections;
  const TermsContent({
    required this.title,
    required this.intro,
    required this.sections,
  });

  static const terms = TermsContent(
    title: 'Ketentuan Layanan',
    intro:
        'Dengan membuat akun, kamu menyetujui ketentuan berikut dalam menggunakan Pagesy.',
    sections: [
      TermsSection(
        heading: 'Tentang layanan',
        body:
            'Pagesy membantu kamu mencatat bacaan, menjaga streak membaca, dan menemukan buku baru.',
      ),
      TermsSection(
        heading: 'Akun dan kata sandi',
        body:
            'Kamu wajib memberikan data yang benar dan menjaga kerahasiaan kata sandi. Aktivitas yang terjadi lewat akunmu menjadi tanggung jawabmu. Keluarlah dari akun bila memakai perangkat yang bukan milikmu.',
      ),
      TermsSection(
        heading: 'Penggunaan yang wajar',
        body:
            'Dilarang mencoba mengakses akun atau data pengguna lain, mengganggu kinerja layanan, atau memakai layanan untuk tujuan yang melanggar hukum.',
      ),
      TermsSection(
        heading: 'Konten dan data buku',
        body:
            'Informasi buku, termasuk sampul, berasal dari layanan katalog pihak ketiga dan hanya untuk referensi. Hak cipta tetap milik pemiliknya masing-masing.',
      ),
      TermsSection(
        heading: 'Batas tanggung jawab',
        body:
            'Layanan disediakan apa adanya. Kami berupaya menjaganya tetap berjalan, tetapi tidak menjamin layanan selalu bebas gangguan.',
      ),
      TermsSection(
        heading: 'Perubahan ketentuan',
        body:
            'Ketentuan ini dapat diperbarui. Kamu akan diberi tahu bila ada perubahan penting.',
      ),
    ],
  );

  static const privacy = TermsContent(
    title: 'Kebijakan Privasi',
    intro: 'Kebijakan ini menjelaskan data apa yang kami simpan dan untuk apa.',
    sections: [
      TermsSection(
        heading: 'Data yang kami simpan',
        body:
            'Nama, nama pengguna, email, dan kata sandi. Data bacaan seperti daftar buku, status baca, halaman terakhir, favorit, dan streak. Tujuan membaca dan bio, bila kamu mengisinya.',
      ),
      TermsSection(
        heading: 'Untuk apa data dipakai',
        body:
            'Menjalankan akunmu, menampilkan progres dan streak, memberi rekomendasi buku, serta mengirim email pengaturan ulang kata sandi.',
      ),
      TermsSection(
        heading: 'Kata sandi',
        body:
            'Kata sandi disimpan dalam bentuk terenkripsi satu arah (hash), sehingga tidak bisa dibaca siapa pun, termasuk pengelola.',
      ),
      TermsSection(
        heading: 'Rekomendasi',
        body:
            'Rekomendasi memakai kecenderungan genre bacaanmu dan tren pembaca secara umum.',
      ),
      TermsSection(
        heading: 'Email',
        body:
            'Email dipakai untuk masuk dan mengatur ulang kata sandi. Tautan reset berlaku singkat dan hanya bisa dipakai sekali.',
      ),
      TermsSection(
        heading: 'Catatan aktivitas',
        body:
            'Aktivitas penting pada akun dapat dicatat untuk keperluan keamanan.',
      ),
    ],
  );
}

/// Halaman statis
class TermsScreen extends StatelessWidget {
  final TermsContent content;
  const TermsScreen({super.key, required this.content});

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFFFAF6F0);
    const primaryTerracotta = Color(0xFF983D1B);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: const Color(0xFF221A15),
        title: Text(
          content.title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF221A15),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    content.intro,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: Color(0xFF6E6057),
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (var i = 0; i < content.sections.length; i++) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: primaryTerracotta.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: primaryTerracotta,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (content.sections[i].heading != null) ...[
                                Text(
                                  content.sections[i].heading!,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF221A15),
                                  ),
                                ),
                                const SizedBox(height: 4),
                              ],
                              Text(
                                content.sections[i].body,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  height: 1.55,
                                  color: Color(0xFF4A3F36),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}