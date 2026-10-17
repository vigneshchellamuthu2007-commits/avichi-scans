import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;

void main() {
  runApp(const MaterialApp(
    home: ScratchScreen(),
  ));
}

class ScratchScreen extends StatefulWidget {
  const ScratchScreen({super.key});

  @override
  State<ScratchScreen> createState() => _ScratchScreenState();
}

class _ScratchScreenState extends State<ScratchScreen> {
  String _status = 'Not signed in';
  Map<String, String>? _headers;

  Future<void> _signIn() async {
    setState(() {
      _status = 'Signing in...';
    });
    try {
      final GoogleSignIn gsi = GoogleSignIn(
        clientId: '336128771623-eap4u5mh49u784o9cip5lq2i6293mtnv.apps.googleusercontent.com',
        scopes: [drive.DriveApi.driveFileScope],
      );
      final GoogleSignInAccount? account = await gsi.signIn();
      if (account != null) {
        final headers = await account.authHeaders;
        setState(() {
          _status = 'Signed in successfully!';
          _headers = headers;
        });
        print('AUTH HEADERS: $headers');
      } else {
        setState(() {
          _status = 'Sign in canceled by user.';
        });
      }
    } catch (e) {
      setState(() {
        _status = 'Error: $e';
      });
      print('Sign-in error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Google Sign-In Scratch Test')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: _signIn,
                child: const Text('Sign In with Google'),
              ),
              const SizedBox(height: 24),
              Text('Status: $_status', style: const TextStyle(fontWeight: FontWeight.bold)),
              if (_headers != null) ...[
                const SizedBox(height: 16),
                const Text('Headers:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                SelectableText(_headers.toString()),
              ]
            ],
          ),
        ),
      ),
    );
  }
}

