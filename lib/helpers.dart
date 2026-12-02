import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_colors.dart';

/// Akses cepat ke client Supabase.
SupabaseClient get db => Supabase.instance.client;

void tampilPesan(BuildContext context, String teks) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
}

/// Ubah error apa pun menjadi pesan yang mudah dibaca.
String pesanError(Object e) {
  if (e is PostgrestException) return e.message;
  if (e is AuthException) return e.message;
  if (e is StorageException) return e.message;
  return 'Terjadi kesalahan, cek koneksi internet';
}

const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

String tanggalIndo(String? iso, {bool denganJam = false}) {
  final t = DateTime.tryParse(iso ?? '')?.toLocal();
  if (t == null) return '-';
  var s = '${t.day} ${_bulan[t.month - 1]} ${t.year}';
  if (denganJam) {
    s += ' ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }
  return s;
}

String waktuLalu(String? iso) {
  final t = DateTime.tryParse(iso ?? '')?.toLocal();
  if (t == null) return '';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} menit lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  if (d.inDays < 7) return '${d.inDays} hari lalu';
  return tanggalIndo(iso);
}

/// File yang dipilih user dari perangkat.
class FilePilihan {
  FilePilihan({required this.nama, required this.bytes, this.mime});
  final String nama;
  final Uint8List bytes;
  final String? mime;
}

Future<FilePilihan?> pilihFile({bool hanyaGambar = false}) async {
  final grup = hanyaGambar
      ? <XTypeGroup>[
          const XTypeGroup(
            label: 'Gambar',
            extensions: ['jpg', 'jpeg', 'png', 'webp'],
            mimeTypes: ['image/*'],
          ),
        ]
      : <XTypeGroup>[];
  final XFile? f = await openFile(acceptedTypeGroups: grup);
  if (f == null) return null;
  return FilePilihan(
    nama: f.name,
    bytes: await f.readAsBytes(),
    mime: f.mimeType,
  );
}

/// Unggah file ke Supabase Storage (folder = id user) dan kembalikan URL publik.
Future<String> unggahFile(String bucket, FilePilihan file) async {
  final uid = db.auth.currentUser!.id;
  final aman = file.nama.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  final path = '$uid/${DateTime.now().millisecondsSinceEpoch}_$aman';
  await db.storage.from(bucket).uploadBinary(
        path,
        file.bytes,
        fileOptions: FileOptions(contentType: file.mime),
      );
  return db.storage.from(bucket).getPublicUrl(path);
}

/// Foto profil bulat; kalau belum ada foto tampil inisial nama.
class AvatarBulat extends StatelessWidget {
  const AvatarBulat({super.key, this.url, this.nama, this.ukuran = 40});

  final String? url;
  final String? nama;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final adaFoto = url != null && url!.isNotEmpty;
    final inisial =
        (nama != null && nama!.trim().isNotEmpty) ? nama!.trim()[0].toUpperCase() : '';

    Widget cadangan() => Container(
          width: ukuran,
          height: ukuran,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: tautikaPaleBlue,
          ),
          child: inisial.isEmpty
              ? Icon(Icons.person_rounded, color: tautikaBlue, size: ukuran * .55)
              : Text(
                  inisial,
                  style: TextStyle(
                    color: tautikaBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: ukuran * .42,
                  ),
                ),
        );

    if (!adaFoto) return cadangan();
    return ClipOval(
      child: Image.network(
        url!,
        width: ukuran,
        height: ukuran,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => cadangan(),
      ),
    );
  }
}

/// Penanda global: naik setiap ada data yang berubah (komentar, tugas, nilai, dll)
/// sehingga beranda, profil, dan lonceng notifikasi ikut memuat ulang.
final ValueNotifier<int> perubahanData = ValueNotifier<int>(0);
void tandaiBerubah() => perubahanData.value++;

/// "Dr. Budi Santoso, M.Kom" -> "Budi"
String namaSapaan(String? nama) {
  final bersih = (nama ?? '').split(',').first.trim();
  const gelar = {'dr', 'prof', 'ir', 'drs', 'dra', 'h', 'hj', 'kh', 'pak', 'bu'};
  for (final k in bersih.split(RegExp(r'\s+'))) {
    final kata = k.replaceAll('.', '').toLowerCase();
    if (kata.isEmpty || gelar.contains(kata)) continue;
    return k;
  }
  return bersih;
}
