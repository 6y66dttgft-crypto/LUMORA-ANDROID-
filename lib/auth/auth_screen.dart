import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const Color authInk = Color(0xFF071014);
const Color authPanel = Color(0xFF101E23);
const Color authTeal = Color(0xFF27D7C2);

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final displayName = TextEditingController();
  bool isRegister = false;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    displayName.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (email.text.trim().isEmpty || password.text.length < 8) {
      setState(() => error = 'أدخل البريد الإلكتروني وكلمة مرور من 8 أحرف على الأقل.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      final client = Supabase.instance.client;
      if (isRegister) {
        await client.auth.signUp(
          email: email.text.trim(),
          password: password.text,
          data: {'display_name': displayName.text.trim()},
        );
        if (mounted) {
          setState(() => error = 'تم إرسال طلب التسجيل. افحص بريدك لتأكيد الحساب إذا كان تأكيد البريد مفعّلاً.');
        }
      } else {
        await client.auth.signInWithPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر إكمال العملية. تحقق من الاتصال وإعدادات الخادم.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: authInk,
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.blur_on_rounded, color: authTeal, size: 64),
          const SizedBox(height: 10),
          const Text('LUMORA', textAlign: TextAlign.center, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 3)),
          const SizedBox(height: 8),
          Text(isRegister ? 'أنشئ حسابك وابدأ التواصل حول العالم' : 'مرحباً بعودتك إلى لومورا', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 30),
          if (isRegister) TextField(controller: displayName, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'الاسم الظاهر', prefixIcon: Icon(Icons.person_outline))),
          if (isRegister) const SizedBox(height: 12),
          TextField(controller: email, keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.email_outlined))),
          const SizedBox(height: 12),
          TextField(controller: password, obscureText: true, onSubmitted: (_) => submit(), decoration: const InputDecoration(labelText: 'كلمة المرور (8 أحرف على الأقل)', prefixIcon: Icon(Icons.lock_outline))),
          const SizedBox(height: 18),
          if (error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(error!, style: const TextStyle(color: Color(0xFFFFB4AB)))),
          FilledButton(
            onPressed: busy ? null : submit,
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(busy ? 'يرجى الانتظار...' : isRegister ? 'إنشاء حساب' : 'تسجيل الدخول')),
          ),
          TextButton(
            onPressed: busy ? null : () => setState(() { isRegister = !isRegister; error = null; }),
            child: Text(isRegister ? 'لديك حساب؟ سجّل الدخول' : 'ليس لديك حساب؟ أنشئ حساباً'),
          ),
          const SizedBox(height: 12),
          const Text('بالتسجيل، توافق على الالتزام بقواعد المجتمع وسياسة الخصوصية.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      )),
    ))),
  );
}
