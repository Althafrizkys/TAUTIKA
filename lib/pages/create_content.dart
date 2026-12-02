import 'package:flutter/material.dart';
import 'package:tautika/helpers.dart';
import 'package:tautika/pages/create_class_item.dart';
import 'package:tautika/pages/create_quiz.dart';
import 'package:tautika/pages/upload_task.dart';

/// Menu "Buat": isinya berbeda untuk dosen dan mahasiswa.
class CreateContentPage extends StatefulWidget {
  const CreateContentPage({super.key});

  @override
  State<CreateContentPage> createState() => _CreateContentPageState();
}

class _CreateContentPageState extends State<CreateContentPage> {
  bool? _dosen;

  @override
  void initState() {
    super.initState();
    _cekRole();
  }

  Future<void> _cekRole() async {
    bool dosen = false;
    try {
      final uid = db.auth.currentUser?.id;
      if (uid != null) {
        final p = await db.from('profiles').select('role').eq('id', uid).maybeSingle();
        dosen = p?['role'] == 'dosen';
      }
    } catch (_) {}
    if (mounted) setState(() => _dosen = dosen);
  }

  void _buka(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final dosen = _dosen;
    return Scaffold(
      appBar: AppBar(title: Text(dosen == true ? 'Buat (Dosen)' : 'Buat Konten')),
      body: dosen == null
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: ListView(
                children: [
                  const SizedBox(height: 18),
                  Icon(dosen ? Icons.school_rounded : Icons.edit_note,
                      size: 64, color: const Color(0xFF3157A4)),
                  const SizedBox(height: 12),
                  Text(
                    dosen ? 'Kelola pembelajaran kelas' : 'Bagikan tugas atau buat kuis',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    dosen
                        ? 'Buat tugas, materi, dan kuis untuk kelas yang kamu ampu.'
                        : 'Pilih jenis konten yang ingin kamu tambahkan ke TAUTIKA.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  if (dosen) ...[
                    _ChoiceCard(
                      icon: Icons.assignment_add,
                      title: 'Buat Tugas Kelas',
                      subtitle: 'Beri tugas dengan deadline untuk mahasiswa di kelasmu.',
                      onTap: () => _buka(const CreateClassItemPage(tipe: 'tugas')),
                    ),
                    const SizedBox(height: 14),
                    _ChoiceCard(
                      icon: Icons.menu_book_rounded,
                      title: 'Bagikan Materi',
                      subtitle: 'Unggah materi atau bahan ajar ke kelas.',
                      onTap: () => _buka(const CreateClassItemPage(tipe: 'materi')),
                    ),
                    const SizedBox(height: 14),
                    _ChoiceCard(
                      icon: Icons.quiz_outlined,
                      title: 'Buat Kuis Kelas',
                      subtitle: 'Kuis pilihan ganda dengan batas waktu dan penilaian otomatis.',
                      onTap: () => _buka(const CreateQuizPage()),
                    ),
                  ] else ...[
                    _ChoiceCard(
                      icon: Icons.upload_file,
                      title: 'Upload Tugas',
                      subtitle: 'Bagikan dokumen tugas atau catatan belajarmu.',
                      onTap: () => _buka(const UploadTaskPage()),
                    ),
                    const SizedBox(height: 14),
                    _ChoiceCard(
                      icon: Icons.quiz_outlined,
                      title: 'Buat Kuis Latihan',
                      subtitle: 'Buat kuis untuk latihan bersama teman.',
                      onTap: () => _buka(const CreateQuizPage()),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE8EEFA),
          child: Icon(icon, color: const Color(0xFF3157A4)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(subtitle),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
