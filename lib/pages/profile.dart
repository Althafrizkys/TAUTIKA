import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../helpers.dart';

import 'edit_profile.dart';
import 'followers.dart';
import 'following.dart';
import 'user_list.dart';
import 'login.dart';
import '../user_service.dart';
import '../widgets/postingan_profil.dart';


class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Map<String, dynamic>? _profil;

  @override
  void initState() {
    super.initState();
    perubahanData.addListener(_muat);
    _muat();
  }

  @override
  void dispose() {
    perubahanData.removeListener(_muat);
    super.dispose();
  }

  Future<void> _muat() async {
    final uid = db.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final p = await profilStatistik(uid);
      if (mounted) setState(() => _profil = p);
    } catch (_) {}
  }

  String get _nama => (_profil?['nama'] as String?) ?? 'Memuat...';

  String get _username {
    final u = _profil?['username'] as String?;
    return u == null || u.isEmpty ? '' : '@$u';
  }

  String get _jurusanRole {
    if (_profil == null) return '';
    final jurusan = (_profil!['jurusan'] as String?) ?? 'Informatika';
    final role = _profil!['role'] == 'dosen' ? 'Dosen' : 'Mahasiswa';
    return '$jurusan • $role';
  }

  Future<void> _keluar() async {
    await db.auth.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(


      backgroundColor:
      tautikaPaleBlue,



      appBar: AppBar(


        backgroundColor:
        Colors.white,


        foregroundColor:
        const Color(0xff1F2937),


        elevation:0,


        title:

        const Text(

          "Profile",

          style:

          TextStyle(

            color: tautikaInk,

            fontWeight:
            FontWeight.bold,

          ),

        ),




        actions:[



          IconButton(

            icon:

            const Icon(

              Icons.search_rounded,

            ),


            onPressed:(){


              Navigator.push(

                context,

                MaterialPageRoute(

                  builder:(context)

                  => const UserListPage(),

                ),

              );


            },


          ),




          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _keluar,
          ),



          const SizedBox(

            width:15,

          )



        ],



      ),




      body:

      SingleChildScrollView(


        child:

        Padding(

          padding:

          const EdgeInsets.all(16),



          child:

          Column(

            children:[



              // PROFILE CARD


              Container(


                width:

                double.infinity,


                padding:

                const EdgeInsets.all(20),




                decoration:

                BoxDecoration(


                  color:
                  Colors.white,


                  borderRadius:

                  BorderRadius.circular(20),


                ),




                child:

                Column(


                  children:[



                    Container(


                      width:90,


                      height:90,



                      decoration:

                      BoxDecoration(


                        shape:

                        BoxShape.circle,


                        color:

                        Colors.white,



                        border:

                        Border.all(


                          color:

                          tautikaBlue,


                          width:2,


                        ),


                      ),




                      child:

                      AvatarBulat(
                        url: _profil?['avatar_url'] as String?,
                        nama: _profil?['nama'] as String?,
                        ukuran: 86,
                      ),



                    ),





                    const SizedBox(

                      height:15,

                    ),





                    Text(
                      _nama,



                      style:

                      TextStyle(


                        fontSize:20,


                        fontWeight:

                        FontWeight.bold,


                      ),


                    ),





                    const SizedBox(

                      height:5,

                    ),




                    Text(
                      _username,



                      style:

                      TextStyle(

                        color:
                        tautikaMuted,

                      ),


                    ),




                    Text(
                      _jurusanRole,



                      style:

                      TextStyle(

                        color:
                        tautikaMuted,

                      ),


                    ),





                    const SizedBox(

                      height:20,

                    ),





                    Row(


                      mainAxisAlignment:

                      MainAxisAlignment.spaceAround,



                      children:[



                        statistic(

                          '${_profil?['postingan'] ?? 0}',

                          'Postingan',

                        ),





                        GestureDetector(


                          onTap:(){


                            Navigator.push(

                              context,

                              MaterialPageRoute(

                                builder:(context)

                                => const FollowersPage(),

                              ),

                            );


                          },


                          child:

                          statistic(

                            '${_profil?['pengikut'] ?? 0}',

                            "Pengikut",

                          ),


                        ),





                        GestureDetector(


                          onTap:(){


                            Navigator.push(

                              context,

                              MaterialPageRoute(

                                builder:(context)

                                => const FollowingPage(),

                              ),

                            );


                          },


                          child:

                          statistic(

                            '${_profil?['mengikuti'] ?? 0}',

                            "Mengikuti",

                          ),


                        ),




                      ],



                    ),





                    const SizedBox(

                      height:20,

                    ),





                    SizedBox(


                      width:

                      double.infinity,



                      child:

                      ElevatedButton(


                        style:

                        ElevatedButton.styleFrom(


                          backgroundColor:

                          tautikaBlue,


                          foregroundColor:

                          Colors.white,



                          shape:

                          RoundedRectangleBorder(


                            borderRadius:

                            BorderRadius.circular(12),


                          ),


                        ),




                        onPressed: () async {
                          final berubah = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const EditProfilePage(),
                            ),
                          );
                          if (berubah == true) _muat();
                        },



                        child:

                        const Text(

                          "Edit Profil",

                        ),



                      ),



                    )



                  ],



                ),


              ),






              const SizedBox(

                height:15,

              ),





              // POSTINGAN
              PostinganProfil(userId: db.auth.currentUser!.id),














            ],



          ),



        ),



      ),



    );


  }







  Widget statistic(

      String angka,

      String text,

      ){


    return Column(


      children:[



        Text(


          angka,


          style:

          const TextStyle(


            color:

            tautikaBlue,


            fontWeight:

            FontWeight.bold,


            fontSize:18,


          ),



        ),




        Text(


          text,


          style:

          const TextStyle(

            color:
            tautikaMuted,

          ),


        )



      ],



    );


  }








  Widget postItem(


      IconData icon,


      String text,

      ){



    return Container(



      decoration:

      BoxDecoration(


        color:

        Colors.white,



        border:

        Border.all(

          color:

          tautikaMuted,

        ),



        borderRadius:

        BorderRadius.circular(15),


      ),




      child:

      Column(



        mainAxisAlignment:

        MainAxisAlignment.center,



        children:[



          Icon(


            icon,


            size:35,


            color:

            tautikaBlue,


          ),




          const SizedBox(

            height:5,

          ),




          Text(


            text,


            style:

            const TextStyle(


              color:

              tautikaMuted,


            ),


          )



        ],



      ),



    );


  }



}