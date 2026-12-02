import '../helpers.dart';

/// Satu postingan (tugas atau kuis) beserta statistik like/komentar.
class Post {
  Post({
    required this.id,
    required this.userId,
    required this.nama,
    required this.tipe,
    required this.judul,
    required this.deskripsi,
    required this.visibilitas,
    required this.jumlahLike,
    required this.jumlahKomentar,
    required this.sudahLike,
    required this.sudahSimpan,
    this.username,
    this.avatar,
    this.mataKuliah,
    this.classId,
    this.kelasNama,
    this.lampiranUrl,
    this.lampiranNama,
    this.createdAt,
  });

  factory Post.fromMap(Map<String, dynamic> m) => Post(
        id: m['post_id'] as String,
        userId: m['user_id'] as String,
        nama: (m['penulis_nama'] ?? '') as String,
        username: m['penulis_username'] as String?,
        avatar: m['penulis_avatar'] as String?,
        tipe: m['tipe'] as String,
        judul: m['judul'] as String,
        deskripsi: (m['deskripsi'] ?? '') as String,
        mataKuliah: m['mata_kuliah'] as String?,
        visibilitas: m['visibilitas'] as String,
        classId: m['class_id'] as String?,
        kelasNama: m['kelas_nama'] as String?,
        lampiranUrl: m['lampiran_url'] as String?,
        lampiranNama: m['lampiran_nama'] as String?,
        createdAt: m['created_at'] as String?,
        jumlahLike: (m['jumlah_like'] as num).toInt(),
        jumlahKomentar: (m['jumlah_komentar'] as num).toInt(),
        sudahLike: m['sudah_like'] as bool,
        sudahSimpan: m['sudah_simpan'] as bool,
      );

  final String id;
  final String userId;
  final String nama;
  final String? username;
  final String? avatar;
  final String tipe;
  final String judul;
  final String deskripsi;
  final String? mataKuliah;
  final String visibilitas;
  final String? classId;
  final String? kelasNama;
  final String? lampiranUrl;
  final String? lampiranNama;
  final String? createdAt;

  int jumlahLike;
  int jumlahKomentar;
  bool sudahLike;
  bool sudahSimpan;

  bool get isKuis => tipe == 'kuis';
  bool get milikSaya => userId == db.auth.currentUser?.id;
  String get label => isKuis ? 'Kuis' : 'Tugas';
  String get labelVisibilitas =>
      visibilitas == 'kelas' ? (kelasNama ?? 'Kelas') : 'Publik';
}
