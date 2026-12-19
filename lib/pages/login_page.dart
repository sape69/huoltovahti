
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isRegistering = false;
  bool _isLoading = false;
  bool _obscurePassword = true;

  static const Color primary = Color(0xFF3157D5);
  static const Color dark = Color(0xFF17233C);
  static const Color muted = Color(0xFF778198);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      if (_isRegistering) {
        await AuthService.registerWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
        );
      } else {
        await AuthService.signInWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
    } on FirebaseAuthException catch (error) {
      _showError(_firebaseError(error));
    } catch (_) {
      _showError('Kirjautuminen epäonnistui. Yritä uudelleen.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);

    try {
      await AuthService.signInWithGoogle();
    } on FirebaseAuthException catch (error) {
      _showError(_firebaseError(error));
    } catch (_) {
      _showError('Google-kirjautuminen epäonnistui.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      _showError('Kirjoita sähköpostiosoitteesi ensin.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await AuthService.sendPasswordResetEmail(email: email);

      if (mounted) {
        _showMessage(
          'Salasanan palautuslinkki lähetettiin sähköpostiisi.',
        );
      }
    } on FirebaseAuthException catch (error) {
      _showError(_firebaseError(error));
    } catch (_) {
      _showError('Salasanan palautus epäonnistui.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _firebaseError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'Sähköpostiosoite ei ole kelvollinen.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Sähköposti tai salasana on väärin.';
      case 'email-already-in-use':
        return 'Tällä sähköpostilla on jo käyttäjätili.';
      case 'weak-password':
        return 'Salasanan pitää olla vähintään 6 merkkiä.';
      case 'too-many-requests':
        return 'Liian monta yritystä. Yritä myöhemmin uudelleen.';
      case 'network-request-failed':
        return 'Verkkoyhteys epäonnistui.';
      case 'account-exists-with-different-credential':
        return 'Sähköpostilla on jo toinen kirjautumistapa.';
      default:
        return error.message ?? 'Tapahtui odottamaton virhe.';
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade700,
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 25),

                  Center(
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: primary,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(
                        Icons.handyman_rounded,
                        color: Colors.white,
                        size: 42,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'HuoltoVahti',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: dark,
                      fontSize: 29,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Yrityksen huoltohallinta yhdessä paikassa.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: muted,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 32),

                  Card(
                    color: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: const BorderSide(
                        color: Color(0xFFECEEF4),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _isRegistering
                                ? 'Luo käyttäjätili'
                                : 'Kirjaudu sisään',
                            style: const TextStyle(
                              color: dark,
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 7),

                          Text(
                            _isRegistering
                                ? 'Aloita HuoltoVahdin käyttö luomalla tili.'
                                : 'Kirjaudu jatkaaksesi HuoltoVahdin käyttöä.',
                            style: const TextStyle(
                              color: muted,
                              fontSize: 13,
                            ),
                          ),

                          const SizedBox(height: 25),

                          Form(
                            key: _formKey,
                            child: Column(
                              children: [
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  autocorrect: false,
                                  decoration: InputDecoration(
                                    labelText: 'Sähköpostiosoite',
                                    prefixIcon: const Icon(Icons.email_outlined),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  validator: (value) {
                                    final email = value?.trim() ?? '';

                                    if (email.isEmpty ||
                                        !email.contains('@') ||
                                        !email.contains('.')) {
                                      return 'Kirjoita kelvollinen sähköpostiosoite.';
                                    }

                                    return null;
                                  },
                                ),

                                const SizedBox(height: 16),

                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  decoration: InputDecoration(
                                    labelText: 'Salasana',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      onPressed: () {
                                        setState(() {
                                          _obscurePassword = !_obscurePassword;
                                        });
                                      },
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Kirjoita salasana.';
                                    }

                                    if (_isRegistering && value.length < 6) {
                                      return 'Salasanan pitää olla vähintään 6 merkkiä.';
                                    }

                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),

                          if (!_isRegistering)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _isLoading ? null : _resetPassword,
                                child: const Text('Unohditko salasanan?'),
                              ),
                            ),

                          const SizedBox(height: 12),

                          SizedBox(
                            height: 52,
                            child: FilledButton(
                              onPressed: _isLoading ? null : _submitEmail,
                              style: FilledButton.styleFrom(
                                backgroundColor: primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 23,
                                      height: 23,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      _isRegistering
                                          ? 'Luo käyttäjätili'
                                          : 'Kirjaudu sisään',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          Row(
                            children: [
                              const Expanded(child: Divider()),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  'TAI',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const Expanded(child: Divider()),
                            ],
                          ),

                          const SizedBox(height: 20),

                          SizedBox(
                            height: 50,
                            child: OutlinedButton.icon(
                              onPressed:
                                  _isLoading ? null : _signInWithGoogle,
                              icon: const Icon(
                                Icons.g_mobiledata,
                                size: 30,
                              ),
                              label: const Text(
                                'Jatka Google-tilillä',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: dark,
                                side: const BorderSide(
                                  color: Color(0xFFDDE1EA),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          Center(
                            child: TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                      setState(() {
                                        _isRegistering = !_isRegistering;
                                        _formKey.currentState?.reset();
                                        _passwordController.clear();
                                      });
                                    },
                              child: Text(
                                _isRegistering
                                    ? 'Onko sinulla jo tili? Kirjaudu sisään'
                                    : 'Ei vielä tiliä? Luo käyttäjätili',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'HuoltoVahti auttaa hallitsemaan huoltoja, '
                    'tarkastuksia ja laitteita.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: muted,
                      fontSize: 12,
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
