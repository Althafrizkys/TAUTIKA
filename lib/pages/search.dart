import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tautika/app_colors.dart';
import 'package:tautika/models/post.dart';
import 'package:tautika/pages/user_list.dart';
import 'package:tautika/post_service.dart';
import 'package:tautika/widgets/post_card.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController searchController = TextEditingController();
  String kategoriAktif = 'Semua';
  late Future<List<Post>> _hasil;
  Timer? _jeda;

  @override
  void initState() {
    super.initState();
    _hasil = _cari();
  }

  @override
  void dispose() {
    _jeda?.cancel();
    searchController.dispose();
    super.dispose();
  }

  Future<List<Post>> _cari() {
    final tipe = switch (kategoriAktif) {
      'Tugas' => 'tugas',
      'Kuis' => 'kuis',
      _ => null,
    };
    return ambilPosts(tipe: tipe, cari: searchController.text.trim());
  }

  void _muatUlang() {
    setState(() => _hasil = _cari());
  }

  void _saatMengetik(String _) {
    setState(() {});
    _jeda?.cancel();
    _jeda = Timer(const Duration(milliseconds: 450), _muatUlang);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tautikaBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Cari Postingan',
          style: TextStyle(
            color: tautikaInk,
            fontWeight: FontWeight.bold,
            fontSize: 21,
          ),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
            child: TextField(
              controller: searchController,
              onChanged: _saatMengetik,
              onSubmitted: (_) => _muatUlang(),
              decoration: InputDecoration(
                hintText: 'Cari judul, mata kuliah, atau nama pembuat...',
                hintStyle: const TextStyle(color: tautikaMuted, fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded, color: tautikaBlue),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          searchController.clear();
                          _muatUlang();
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
                filled: true,
                fillColor: tautikaBackground,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: tautikaBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: tautikaBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: tautikaBlue, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 42,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: ['Semua', 'Tugas', 'Kuis'].map((kategori) {
                final aktif = kategoriAktif == kategori;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text(kategori),
                    selected: aktif,
                    showCheckmark: false,
                    selectedColor: tautikaBlue,
                    backgroundColor: Colors.white,
                    side: BorderSide(color: aktif ? tautikaBlue : tautikaBorder),
                    labelStyle: TextStyle(
                      color: aktif ? Colors.white : tautikaMuted,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) {
                      kategoriAktif = kategori;
                      _muatUlang();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              children: [
                const SizedBox(height: 10),
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const UserListPage()),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: tautikaPaleBlue,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.people_alt_outlined, color: tautikaBlue),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Cari mahasiswa lain',
                            style: TextStyle(
                              color: tautikaInk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: tautikaBlue),
                      ],
                    ),
                  ),
                ),
                DaftarPost(
                  future: _hasil,
                  onRefresh: _muatUlang,
                  kosong: 'Tidak ada postingan yang cocok.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
