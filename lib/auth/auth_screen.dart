import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/lumora_brand_mark.dart';

const Color authInk = Color(0xFF05090D);
const Color authPanel = Color(0xFF111B20);
const Color authTeal = Color(0xFF20D8C5);
const Color authGold = Color(0xFFE0BD72);
const String googleRedirectUrl = 'io.supabase.lumora://login-callback';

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
  bool obscurePassword = true;
  String? error;

  @override
  void initState() {
    super.initState();
    error = widget.initialError;
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    displayName.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (email.text.trim().isEmpty || !email.text.trim().contains('@') || password.text.length < 8) {
      setState(() => error = 'أدخل بريداً إلكترونياً صحيحاً وكلمة مرور من 8 أحرف على الأقل.');
      return;
    }
    if (isRegister && displayName.text.trim().length < 2) {
      setState(() => error = 'اكتب الاسم الذي سيظهر للآخرين.');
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
        await client.auth.signInWithPassword(email: email.text.trim(), password: password.text);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر إكمال العملية. تحقق من الاتصال وإعدادات الخادم.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> signInWithGoogle() async {
    if (busy) return;
    setState(() { busy = true; error = null; });
    try {
      final launched = await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: googleRedirectUrl,
      );
      if (!launched && mounted) {
        setState(() => error = 'لم يتم فتح صفحة Google. أعد المحاولة وتأكد من اتصال الإنترنت.');
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر فتح Google. تحقق من تفعيل مزود Google ورابط العودة في Supabase.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  InputDecoration fieldDecoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: authTeal),
    filled: true,
    fillColor: const Color(0xFF0B1419),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: authGold.withValues(alpha: .22))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: authGold.withValues(alpha: .18))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: authTeal, width: 1.4)),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: authInk,
    body: Stack(children: [
      Positioned(top: -110, right: -90, child: _glow(260, authTeal.withValues(alpha: .10))),
      Positioned(bottom: -120, left: -90, child: _glow(280, authGold.withValues(alpha: .09))),
      SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 6),
            const Center(child: LumoraBrandMark(size: 86)),
            const SizedBox(height: 9),
            const Text('LUMORA ROYALE', textAlign: TextAlign.center, style: TextStyle(fontSize: 31, fontWeight: FontWeight.w900, letterSpacing: 4, color: authGold)),
            const SizedBox(height: 5),
            const Text('حضور ملكي… وتواصل بلا حدود', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 25),
            Container(
              padding: const EdgeInsets.all(19),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(23),
                gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF173B39), Color(0xFF10191E), Color(0xFF11151A)]),
                border: Border.all(color: authGold.withValues(alpha: .38)),
                boxShadow: [BoxShadow(color: authTeal.withValues(alpha: .08), blurRadius: 24, spreadRadius: 2)],
              ),
              child: Row(children: [
                Container(width: 66, height: 78, decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(17),
                  color: const Color(0xFF071014),
                  border: Border.all(color: authGold.withValues(alpha: .45)),
                ), child: const Icon(Icons.person_rounded, size: 46, color: authTeal)),
                const SizedBox(width: 14),
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('مرحباً بك في لومورا', style: TextStyle(color: authGold, fontSize: 17, fontWeight: FontWeight.bold)),
                  SizedBox(height: 6),
                  Text('تعرّف، تحدّث، واكتشف أصدقاء من كل مكان.', style: TextStyle(color: Colors.white70, height: 1.4, fontSize: 12)),
                ])),
              ]),
            ),
            const SizedBox(height: 22),
            Text(isRegister ? 'إنشاء حساب جديد' : 'سجّل دخولك للمتابعة', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: busy ? null : signInWithGoogle,
              icon: const Text('G', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF4285F4))),
              label: const Padding(padding: EdgeInsets.symmetric(vertical: 13), child: Text('المتابعة باستخدام Google', style: TextStyle(fontWeight: FontWeight.bold))),
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF172126), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
            ),
            const SizedBox(height: 17),
            const Row(children: [
              Expanded(child: Divider(color: Colors.white24)),
              Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('أو البريد الإلكتروني', style: TextStyle(color: Colors.white54, fontSize: 12))),
              Expanded(child: Divider(color: Colors.white24)),
            ]),
            const SizedBox(height: 16),
            if (isRegister) ...[
              TextField(controller: displayName, textInputAction: TextInputAction.next, decoration: fieldDecoration('الاسم الظاهر', Icons.person_outline)),
              const SizedBox(height: 12),
            ],
            TextField(controller: email, keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next, autocorrect: false, decoration: fieldDecoration('البريد الإلكتروني', Icons.email_outlined)),
            const SizedBox(height: 12),
            TextField(controller: password, obscureText: obscurePassword, onSubmitted: (_) => submit(), decoration: fieldDecoration('كلمة المرور (8 أحرف على الأقل)', Icons.lock_outline).copyWith(
              suffixIcon: IconButton(onPressed: () => setState(() => obscurePassword = !obscurePassword), icon: Icon(obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: Colors.white54)),
            )),
            if (error != null) ...[
              const SizedBox(height: 12),
              Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFF351F21), borderRadius: BorderRadius.circular(12)), child: Text(error!, style: const TextStyle(color: Color(0xFFFFC2B8), height: 1.4))),
            ],
            const SizedBox(height: 17),
            FilledButton(
              onPressed: busy ? null : submit,
              style: FilledButton.styleFrom(backgroundColor: authTeal, foregroundColor: authInk, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
              child: Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text(busy ? 'يرجى الانتظار...' : isRegister ? 'إنشاء حساب' : 'تسجيل الدخول', style: const TextStyle(fontWeight: FontWeight.w900))),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: busy ? null : () => setState(() { isRegister = !isRegister; error = null; }),
              child: Text(isRegister ? 'لديك حساب؟ سجّل الدخول' : 'ليس لديك حساب؟ أنشئ حساباً', style: const TextStyle(color: authGold, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 8),
            const Text('بالتسجيل، توافق على قواعد المجتمع وسياسة الخصوصية.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11)),
          ],
        )),
      ))),
    ]),
  );

  Widget _glow(double size, Color color) => Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: color, blurRadius: 90, spreadRadius: 25)]));
}
