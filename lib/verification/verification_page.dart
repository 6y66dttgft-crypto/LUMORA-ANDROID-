import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

const _ink = Color(0xFF071014);
const _panel = Color(0xFF101E23);
const _teal = Color(0xFF27D7C2);
const _gold = Color(0xFFD8B765);
const _muted = Color(0xFF9CB1B5);

class VerificationPage extends StatefulWidget {
  const VerificationPage({super.key});
  @override
  State<VerificationPage> createState() => _VerificationPageState();
}

class _VerificationPageState extends State<VerificationPage> {
  bool _loading = true;
  bool _sending = false;
  bool _consent = false;
  XFile? _evidence;
  final ImagePicker _picker = ImagePicker();
  Map<String, dynamic>? _request;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRequest();
  }

  Future<void> _loadRequest() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw const AuthException('سجّل الدخول أولاً.');
      final row = await Supabase.instance.client
          .from('verification_requests')
          .select('id,status,created_at,updated_at')
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (!mounted) return;
      setState(() { _request = row; _error = null; _loading = false; });
    } on PostgrestException {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر تحميل الحالة. طبّق تحديث قاعدة البيانات رقم 005 أولاً.';
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() { _error = 'تعذر الاتصال. حاول مرة أخرى.'; _loading = false; });
    }
  }

  Future<void> _startRequest() async {
    if (!_consent || _sending || _evidence == null) return;
    setState(() => _sending = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw const AuthException('سجّل الدخول أولاً.');
      final evidence = _evidence!;
      final extension = evidence.name.contains('.') ? evidence.name.split('.').last.toLowerCase() : 'jpg';
      final path = '${user.id}/verification/${DateTime.now().millisecondsSinceEpoch}.$extension';
      await Supabase.instance.client.storage.from('lumora-verification').uploadBinary(
        path, await evidence.readAsBytes(),
        fileOptions: FileOptions(contentType: evidence.mimeType ?? 'image/jpeg'),
      );
      final row = await Supabase.instance.client.from('verification_requests').insert({
        'user_id': user.id,
        'method': 'identity_photo',
        'status': 'in_review',
        'consent_version': '1',
        'evidence_path': path,
      }).select('id,status,created_at,updated_at').single();
      if (!mounted) return;
      setState(() { _request = row; _sending = false; });
      _message('تم إرسال صورة التحقق بشكل خاص. طلبك الآن قيد المراجعة اليدوية.');
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      _message(e.code == '23505' ? 'لديك طلب تحقق مفتوح بالفعل.' : 'تعذر إنشاء الطلب. تأكد من تحديث قاعدة البيانات.');
      await _loadRequest();
    } catch (_) {
      if (!mounted) return;
      setState(() => _sending = false);
      _message('تعذر إرسال الطلب. تحقق من اتصال الإنترنت.');
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  String _statusLabel(String? status) {
    switch (status) {
      case 'awaiting_liveness': return 'بانتظار فحص الحيوية';
      case 'in_review': return 'قيد المراجعة';
      case 'in_review': return 'قيد المراجعة';
      case 'verified': return 'تم التحقق';
      case 'rejected': return 'لم ينجح التحقق';
      case 'expired': return 'انتهت صلاحية الطلب';
      default: return 'لم تبدأ عملية التحقق';
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _request?['status'] as String?;
    final hasOpenRequest = status == 'awaiting_liveness' || status == 'in_review';
    return Scaffold(
      backgroundColor: _ink,
      appBar: AppBar(backgroundColor: _ink, title: const Text('التحقق من الهوية')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: _teal))
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF173D3B), _panel],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      border: Border.all(color: _gold.withValues(alpha: .45)),
                    ),
                    child: const Column(children: [
                      Icon(Icons.face_retouching_natural, color: _teal, size: 58),
                      SizedBox(height: 14),
                      Text('إثبات أنك شخص حقيقي', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                      SizedBox(height: 8),
                      Text(
                        'ارفع صورة واضحة لهويتك أو صورة شخصية، وسيقوم فريق لومورا بمراجعتها يدوياً.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _muted, height: 1.6),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    color: _panel,
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _PrivacyPoint(icon: Icons.camera_alt_outlined, text: 'ستختار الصورة بنفسك من المعرض قبل إرسال طلب التحقق.'),
                        _PrivacyPoint(icon: Icons.lock_outline, text: 'لا تُعرض صور التحقق على الملف الشخصي أو للمستخدمين.'),
                        _PrivacyPoint(icon: Icons.cloud_off_outlined, text: 'تُرفع الصورة إلى مساحة خاصة ولا تظهر للأعضاء.'),
                        _PrivacyPoint(icon: Icons.verified_user_outlined, text: 'لن تظهر شارة التوثيق قبل موافقة الإدارة بعد المراجعة.'),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_error != null) Text(_error!, style: const TextStyle(color: Colors.orangeAccent)),
                  if (_request != null)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _teal.withValues(alpha: .35)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.info_outline, color: _teal),
                        const SizedBox(width: 10),
                        Expanded(child: Text('حالة طلبك: ${_statusLabel(status)}')),
                      ]),
                    ),
                  const SizedBox(height: 16),
                  CheckboxListTile(
                    value: _consent,
                    onChanged: hasOpenRequest ? null : (value) => setState(() => _consent = value ?? false),
                    activeColor: _teal,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('أوافق على إرسال صورة هويتي أو صورتي الشخصية إلى مساحة لومورا الخاصة لمراجعتها يدوياً، وأفهم أن الإدارة ستطّلع عليها لغرض التحقق فقط.'),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: hasOpenRequest || _sending ? null : () async {
                      final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 88, maxWidth: 1600);
                      if (picked != null && mounted) setState(() => _evidence = picked);
                    },
                    icon: const Icon(Icons.image_outlined),
                    label: Text(_evidence == null ? 'اختر صورة الهوية أو صورة شخصية واضحة' : 'تم اختيار: ${_evidence!.name}'),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'ستُحفظ الصورة في مساحة خاصة لا يراها الأعضاء. يراجعها مسؤول لومورا يدوياً؛ هذا ليس فحصاً آلياً للوجه أو إثباتاً حيوياً.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, height: 1.5, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: hasOpenRequest || !_consent || _evidence == null || _sending ? null : _startRequest,
                    icon: _sending
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.shield_outlined),
                    label: Text(_sending ? 'جارٍ إرسال الطلب...' : 'تسجيل طلب التحقق'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: _loadRequest, child: const Text('تحديث الحالة')),
                  const SizedBox(height: 10),
                  const Text(
                    'لن تظهر شارة التوثيق قبل مراجعة الصورة والموافقة عليها من الإدارة.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, height: 1.5, fontSize: 12),
                  ),
                ],
              ),
      ),
    );
  }
}

class _PrivacyPoint extends StatelessWidget {
  final IconData icon;
  final String text;
  const _PrivacyPoint({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: _gold, size: 21),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: _muted, height: 1.5))),
        ]),
      );
}
