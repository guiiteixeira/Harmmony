import 'package:email_validator/email_validator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../resources/colors.dart';
import '../services/app_services.dart';
import '../widgets/app_alert.dart';
import 'home.dart';

class Register extends StatefulWidget {
  const Register({super.key, required this.services});

  final AppServices services;

  @override
  State<Register> createState() => _RegisterState();
}

class _RegisterState extends State<Register> {
  final name = TextEditingController();
  final email = TextEditingController();
  final senha = TextEditingController();
  final confirm = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    senha.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final nameStr = name.text;
    final emailStr = email.text;
    final senhaStr = senha.text;
    final confirmStr = confirm.text;

    if (nameStr.trim().length < 6) {
      await _alertError('Nome deve conter o mínimo 6 caracteres');
      return;
    }

    if (!EmailValidator.validate(emailStr.trim())) {
      await _alertError('Email inválido');
      return;
    }

    if (senhaStr != confirmStr) {
      await _alertError('Senhas não correspondem');
      return;
    }

    final firebaseAuth = widget.services.firebaseAuth;
    if (firebaseAuth == null) {
      await _alertError(
        'Firebase não configurado neste aparelho. '
        'Use o modo demo ou configure o Firebase (veja o README).',
      );
      return;
    }

    try {
      final user = await firebaseAuth.signUp(
        nameStr.trim(),
        emailStr.trim(),
        senhaStr,
      );
      if (!mounted) return;
      await showAppAlert(
        context,
        title: 'Cadastro efetuado',
        description: 'Cadastro efetuado com sucesso',
        buttonText: 'Prosseguir',
        onButtonPressed: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute<void>(
              builder: (context) => MyHomePage(
                title: 'Harmmony',
                services: widget.services,
                user: user,
              ),
            ),
          );
        },
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      await _alertError(
        e.code == 'email-already-in-use'
            ? 'Email já cadastrado'
            : 'Não foi possível efetuar o cadastro, '
                  'tente novamente mais tarde',
      );
    } catch (e) {
      if (!mounted) return;
      await _alertError(
        'Não foi possível efetuar o cadastro, tente novamente mais tarde',
      );
    }
  }

  Future<void> _alertError(String error) {
    return showAppAlert(
      context,
      title: 'Erro ao cadastrar',
      description: error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = MediaQuery.of(context).size.width * 0.8;

    Widget label(String text) => Container(
      width: maxWidth,
      margin: const EdgeInsets.only(top: 20),
      child: Text(
        text,
        style: const TextStyle(color: secondary, fontWeight: FontWeight.bold),
      ),
    );

    Widget field(
      TextEditingController controller,
      String hint, {
      bool obscure = false,
    }) => SizedBox(
      width: maxWidth,
      child: TextField(
        controller: controller,
        obscureText: obscure,
        decoration: InputDecoration(border: InputBorder.none, hintText: hint),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Container(
          margin: const EdgeInsets.only(top: 100),
          child: Center(
            child: SizedBox(
              height: 530,
              child: Column(
                children: <Widget>[
                  Container(
                    margin: const EdgeInsets.only(bottom: 30),
                    child: Text(
                      'Criar uma nova conta',
                      style: TextStyle(
                        color: primary.shade900,
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                      ),
                    ),
                  ),
                  label('Nome'),
                  field(name, 'Digite seu nome'),
                  label('Email'),
                  field(email, 'Digite seu email'),
                  label('Senha'),
                  field(senha, 'Digite sua senha', obscure: true),
                  label('Confirmar senha'),
                  field(confirm, 'Digite sua senha novamente', obscure: true),
                  Container(
                    width: maxWidth,
                    margin: const EdgeInsets.only(top: 40, bottom: 40),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary.shade900,
                      ),
                      onPressed: _register,
                      child: const Text(
                        'Enviar',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
