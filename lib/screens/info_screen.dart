import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lottie/lottie.dart';
import 'home_screen.dart';

class InfoScreen extends StatefulWidget {
  static const routeName = '/info';
  const InfoScreen({Key? key}) : super(key: key);

  @override
  _InfoScreenState createState() => _InfoScreenState();
}

class _InfoScreenState extends State<InfoScreen> {
  final _formKey = GlobalKey<FormState>();
  int? age;
  String? firstName;
  String? lastName;
  String relationship = 'Bekar';
  String intent = '';

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkUserProfile();
  }

  Future<void> _checkUserProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists) {
        if (mounted) {
          Navigator.pushReplacementNamed(context, HomeScreen.routeName);
        }
      } else {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final displayName = '${firstName ?? ''} ${lastName ?? ''}'.trim();

        final userData = {
          'uid': user.uid,
          'email': user.email,
          'firstName': firstName,
          'lastName': lastName,
          'age': age,
          'relationship': relationship,
          'intent': intent,
          'createdAt': FieldValue.serverTimestamp(),
        };

        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .set(userData, SetOptions(merge: true));

          if (user.displayName != displayName) {
            await user.updateDisplayName(displayName);
            await user.reload();
          }

          if (mounted) {
            Navigator.pushReplacementNamed(context, HomeScreen.routeName);
          }
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Veri kaydedilirken hata oluştu: $e')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kullanıcı oturumu kapalı!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/animations/bgs.jpg',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      const SizedBox(height: 40),
                      const Text(
                        'Profil Bilgileri',
                        style: TextStyle(
                          color: Colors.cyanAccent,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Yaş',
                          labelStyle: TextStyle(color: Colors.cyanAccent),
                          enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: Colors.cyanAccent)),
                          prefixIcon:
                              Icon(Icons.cake, color: Colors.cyanAccent),
                        ),
                        keyboardType: TextInputType.number,
                        onSaved: (v) => age = int.tryParse(v ?? ''),
                        validator: (v) => v!.isEmpty ? 'Zorunlu alan' : null,
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'İsim',
                          labelStyle: TextStyle(color: Colors.cyanAccent),
                          enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: Colors.cyanAccent)),
                          prefixIcon:
                              Icon(Icons.person, color: Colors.cyanAccent),
                        ),
                        onSaved: (v) => firstName = v,
                        validator: (v) => v!.isEmpty ? 'Zorunlu alan' : null,
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Soyisim',
                          labelStyle: TextStyle(color: Colors.cyanAccent),
                          enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: Colors.cyanAccent)),
                          prefixIcon:
                              Icon(Icons.badge, color: Colors.cyanAccent),
                        ),
                        onSaved: (v) => lastName = v,
                        validator: (v) => v!.isEmpty ? 'Zorunlu alan' : null,
                      ),
                      const SizedBox(height: 20),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'İlişki Durumu',
                          labelStyle: TextStyle(color: Colors.cyanAccent),
                          prefixIcon:
                              Icon(Icons.favorite, color: Colors.cyanAccent),
                        ),
                        dropdownColor: Colors.black87,
                        value: relationship,
                        style: const TextStyle(color: Colors.white),
                        items: ['Bekar', 'İlişkide', 'Evli']
                            .map((e) =>
                                DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              relationship = v;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Niyet',
                          labelStyle: TextStyle(color: Colors.cyanAccent),
                          enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: Colors.cyanAccent)),
                          prefixIcon: Icon(Icons.auto_fix_high,
                              color: Colors.cyanAccent),
                        ),
                        onSaved: (v) => intent = v ?? '',
                      ),
                      const SizedBox(height: 30),
                      ElevatedButton.icon(
                        onPressed: _submit,
                        icon: const Icon(Icons.arrow_forward,
                            color: Colors.black),
                        label: const Text('Devam Et'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.cyanAccent,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 40),
                      const Text(
                        'Created by Ferhat K.',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: 60,
                        height: 60,
                        child: Image.asset(
                          'assets/images/back22.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
