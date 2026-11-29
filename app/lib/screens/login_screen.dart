import 'dart:async';

import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/auth.dart';
import '../core/theme.dart';
import '../core/validators.dart';
import '../widgets/common.dart';
import 'home_screen.dart';

/// S01 로그인 / 회원가입
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _nickname = TextEditingController();
  bool _isSignup = false;
  bool _busy = false;
  String? _error;

  // 닉네임 중복 확인 (#3): 입력이 멈추고 0.4초 뒤 확인
  Timer? _debounce;
  String? _nicknameMsg;
  bool _nicknameOk = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _email.dispose();
    _password.dispose();
    _nickname.dispose();
    super.dispose();
  }

  void _onNicknameChanged(String value) {
    _debounce?.cancel();
    final invalid = validateNickname(value);
    setState(() {
      _nicknameOk = false;
      _nicknameMsg = value.isEmpty ? null : invalid;
    });
    if (invalid != null) return;
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      try {
        final data = await api.get(
          '/auth/check-nickname',
          query: {'nickname': value.trim()},
        );
        if (!mounted || _nickname.text != value) return; // 그 사이 입력이 바뀜
        final available = data['available'] as bool;
        setState(() {
          _nicknameOk = available;
          _nicknameMsg = available ? '사용 가능한 닉네임이에요' : '이미 사용 중인 닉네임이에요';
        });
      } on ApiException catch (e) {
        if (mounted) setState(() => _nicknameMsg = e.message);
      }
    });
  }

  Future<void> _submit() async {
    final error =
        validateEmail(_email.text) ??
        validatePassword(_password.text) ??
        (_isSignup ? validateNickname(_nickname.text) : null);
    if (error != null) return setState(() => _error = error);

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final body = {
        'email': _email.text.trim(),
        'password': _password.text,
        if (_isSignup) 'nickname': _nickname.text.trim(),
      };
      final data = await api.post(
        _isSignup ? '/auth/signup' : '/auth/login',
        body,
      );
      await saveLogin(data['token'] as String);
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
                children: [
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(
                        Icons.show_chart,
                        color: AppColors.primary,
                        size: 36,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    '시나리오 가상 주식',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '시나리오를 읽고, 근거를 갖고 매매하세요',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 28),
                  PillToggle(
                    labels: const ['로그인', '회원가입'],
                    index: _isSignup ? 1 : 0,
                    onChanged: (i) => setState(() {
                      _isSignup = i == 1;
                      _error = null;
                    }),
                  ),
                  const SizedBox(height: 28),
                  LabeledField(
                    label: '이메일',
                    child: TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        hintText: 'jm@example.com',
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  LabeledField(
                    label: '비밀번호',
                    child: TextField(
                      controller: _password,
                      obscureText: true,
                      decoration: const InputDecoration(hintText: '8자 이상'),
                      onSubmitted: (_) => _isSignup ? null : _submit(),
                    ),
                  ),
                  if (_isSignup) ...[
                    const SizedBox(height: 20),
                    LabeledField(
                      label: '닉네임 (랭킹에 표시)',
                      child: TextField(
                        controller: _nickname,
                        maxLength: 20,
                        onChanged: _onNicknameChanged,
                        decoration: const InputDecoration(
                          hintText: '2~20자',
                          counterText: '',
                        ),
                      ),
                    ),
                    if (_nicknameMsg != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _nicknameMsg!,
                        style: TextStyle(
                          color: _nicknameOk ? AppColors.success : AppColors.up,
                        ),
                      ),
                    ],
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 20),
                    Text(_error!, style: const TextStyle(color: AppColors.up)),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(
                  _busy ? '로딩 중...' : (_isSignup ? '가입하고 시작하기' : '로그인'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
