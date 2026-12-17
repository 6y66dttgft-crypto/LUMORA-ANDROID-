import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth/auth_screen.dart';
import 'services/lumora_backend.dart';
import 'chat/chat_screen.dart';
import 'verification/verification_page.dart';
import 'calls/call_history_page.dart';
import 'vip/vip_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LumoraBackend.initialize();
  runApp(const LumoraApp());
}

const Color ink = Color(0xFF071014);
const Color panel = Color(0xFF101E23);
const Color teal = Color(0xFF27D7C2);
const Color gold = Color(0xFFD8B765);
const Color muted = Color(0xFF9CB1B5);

class LumoraApp extends StatelessWidget {
  const LumoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'لومورا',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: ink,
        colorScheme: ColorScheme.fromSeed(seedColor: teal, brightness: Brightness.dark).copyWith(secondary: gold, surface: panel),
        appBarTheme: const AppBarTheme(foregroundColor: Colors.white, elevation: 0, centerTitle: false),
        cardTheme: CardThemeData(color: panel, elevation: 0, margin: const EdgeInsets.symmetric(vertical: 6)),
        filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: teal, foregroundColor: ink, textStyle: const TextStyle(fontWeight: FontWeight.bold))),
        inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: panel, labelStyle: const TextStyle(color: muted), prefixIconColor: teal, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: gold.withValues(alpha: .25))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: gold.withValues(alpha: .18))), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: teal, width: 1.5))),
        useMaterial3: true,
        fontFamily: 'Arial',
      ),
      home: const Directionality(textDirection: TextDirection.rtl, child: AppGate()),
    );
  }
}


class AppGate extends StatelessWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context) {
    if (!LumoraBackend.isConfigured) return const BackendSetupPage();
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = Supabase.instance.client.auth.currentSession;
        return session == null ? const AuthScreen() : const MainShell();
      },
    );
  }
}

class BackendSetupPage extends StatelessWidget {
  const BackendSetupPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ink,
    body: SafeArea(child: Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.blur_on_rounded, color: teal, size: 64),
          SizedBox(height: 16),
          Text('لومورا LUMORA', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          SizedBox(height: 12),
          Text('واجهة التطبيق جاهزة، لكن يجب ربط مشروع Supabase أولاً لتفعيل التسجيل والحسابات.',
            textAlign: TextAlign.center, style: TextStyle(color: muted, height: 1.6)),
          SizedBox(height: 18),
          Text('شغّل التطبيق مع SUPABASE_URL و SUPABASE_PUBLISHABLE_KEY باستخدام --dart-define. لا تضع service_role key داخل التطبيق.',
            textAlign: TextAlign.center, style: TextStyle(color: teal, height: 1.6)),
        ],
      )),
    ))),
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int tab = 0;
  final pages = const [DiscoverPage(), MatchesPage(), ChatsPage(), CallHistoryPage(), ProfilePage()];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: ink,
        title: const Row(children: [
          Icon(Icons.blur_on_rounded, color: gold, size: 28),
          SizedBox(width: 8),
          Text('LUMORA', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, color: gold)),
        ]),
        actions: [
          IconButton(onPressed: () => _notice(context, 'الإشعارات', 'ستظهر إشعارات حسابك هنا بعد ربط الخادم.'), icon: const Icon(Icons.notifications_none)),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(child: pages[tab]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: panel,
        indicatorColor: gold.withValues(alpha: .20),
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'اكتشف'),
          NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'مطابقة'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat), label: 'المحادثات'),
          NavigationDestination(icon: Icon(Icons.call_outlined), selectedIcon: Icon(Icons.call), label: 'المكالمات'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'حسابي'),
        ],
      ),
    );
  }
}

class DiscoverPage extends StatelessWidget {
  const DiscoverPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF173D3B), Color(0xFF102027), Color(0xFF17202A)]),
          border: Border.all(color: gold.withValues(alpha: .42)),
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('تواصل بلا حدود', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('اكتشف أشخاصاً وثقافات جديدة من حول العالم.', style: TextStyle(color: muted)),
          SizedBox(height: 18),
          Row(children: [Icon(Icons.public, color: gold), SizedBox(width: 8), Text('عالمي • آمن • بسيط', style: TextStyle(color: gold))]),
        ]),
      ),
      const SizedBox(height: 22),
      const SectionTitle('طرق التواصل'),
      const SizedBox(height: 12),
      FeatureTile(icon: Icons.video_call_outlined, title: 'مطابقة الفيديو', subtitle: 'ابدأ التعارف بمكالمة بعد تفعيل خدمة الفيديو.', onTap: () => _notice(context, 'مطابقة الفيديو', 'واجهة المطابقة جاهزة مبدئياً. يلزم ربط مزود مكالمات فيديو وخدمة المطابقة قبل تشغيل المكالمات الحقيقية.')),
      FeatureTile(icon: Icons.chat_outlined, title: 'الدردشة', subtitle: 'تابع محادثاتك ورسائلك في مكان واحد.', onTap: () => _notice(context, 'الدردشة', 'افتح تبويب المحادثات لمعاينة الواجهة.')),
      FeatureTile(icon: Icons.groups_outlined, title: 'الوكالات', subtitle: 'قدّم طلب إنشاء وكالة ليتم مراجعته من الإدارة.', onTap: () => _agencyDialog(context)),
      const SizedBox(height: 18),
      const SectionTitle('مجتمع لومورا'),
      const SizedBox(height: 10),
      const InfoCard(icon: Icons.shield_outlined, title: 'الأمان أولاً', body: 'لا تشارك معلوماتك الخاصة. أدوات الحظر والإبلاغ والإشراف يجب تفعيلها على الخادم قبل الإطلاق العام.'),
    ],
  );
}

class MatchesPage extends StatelessWidget {
  const MatchesPage({super.key});
  @override
  Widget build(BuildContext context) => const PeopleDiscoveryPage();
}

class ChatsPage extends StatelessWidget {
  const ChatsPage({super.key});
  @override
  Widget build(BuildContext context) => const ConversationListPage();
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
    const Center(child: CircleAvatar(radius: 42, backgroundColor: panel, child: Icon(Icons.person, size: 42, color: gold))),
    const SizedBox(height: 12),
    const Center(child: Text('ملفي الشخصي', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    const Center(child: Text('أكمل بياناتك بعد تسجيل الدخول', style: TextStyle(color: muted))),
    const SizedBox(height: 22),
    const InfoCard(icon: Icons.account_circle_outlined, title: 'البيانات الشخصية', body: 'الاسم والصورة والبلد واللغة ونبذة التعريف.'),
    const InfoCard(icon: Icons.account_balance_wallet_outlined, title: 'المحفظة', body: 'واجهة المحفظة ستعرض الرصيد وسجل الحركات بعد بناء نظام معاملات آمن.'),
    Card(
      color: panel,
      child: ListTile(
        leading: const CircleAvatar(backgroundColor: Color(0x334A3A1D), child: Icon(Icons.diamond_outlined, color: gold)),
        title: const Text('عضوية VIP المتحركة', style: TextStyle(fontWeight: FontWeight.bold, color: gold)),
        subtitle: const Text('20 مستوى + العضوية اللامحدودة', style: TextStyle(color: muted)),
        trailing: const Icon(Icons.chevron_left, color: teal),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VipPage())),
      ),
    ),
    Card(
      color: panel,
      child: ListTile(
        leading: const CircleAvatar(backgroundColor: Color(0x2237D7C2), child: Icon(Icons.verified_user_outlined, color: teal)),
        title: const Text('التحقق من الهوية', style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: const Text('سيلفي مباشر وفحص الحيوية لحماية الحسابات', style: TextStyle(color: muted)),
        trailing: const Icon(Icons.chevron_left, color: gold),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VerificationPage())),
      ),
    ),
    const InfoCard(icon: Icons.lock_outline, title: 'الخصوصية والأمان', body: 'إعدادات الخصوصية والحظر والإبلاغ وإدارة الجلسات.'),
    const SizedBox(height: 12),
    FilledButton.icon(
      onPressed: () async => Supabase.instance.client.auth.signOut(),
      icon: const Icon(Icons.logout),
      label: const Text('تسجيل الخروج'),
    ),
  ]);
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Text(text, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold));
}

class FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const FeatureTile({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap});
  @override
  Widget build(BuildContext context) => Card(color: panel, child: ListTile(
    onTap: onTap, leading: CircleAvatar(backgroundColor: gold.withValues(alpha: .12), child: Icon(icon, color: gold)),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
    subtitle: Text(subtitle, style: const TextStyle(color: muted)),
    trailing: const Icon(Icons.chevron_left, color: teal),
  ));
}

class InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const InfoCard({super.key, required this.icon, required this.title, required this.body});
  @override
  Widget build(BuildContext context) => Card(
    color: panel,
    child: Padding(padding: const EdgeInsets.all(16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: gold, size: 25), const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 5), Text(body, style: const TextStyle(color: muted, height: 1.5)),
      ])),
    ])),
  );
}

void _notice(BuildContext context, String title, String body) {
  showDialog<void>(context: context, builder: (context) => AlertDialog(
    backgroundColor: panel, title: Text(title), content: Text(body),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('حسناً'))],
  ));
}

void _agencyDialog(BuildContext context) {
  final name = TextEditingController();
  final country = TextEditingController();
  showDialog<void>(context: context, builder: (context) => AlertDialog(
    backgroundColor: panel,
    title: const Text('طلب إنشاء وكالة'),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الوكالة')),
      TextField(controller: country, decoration: const InputDecoration(labelText: 'الدولة')),
      const SizedBox(height: 8),
      const Text('إنشاء الوكالة يتطلب موافقة الإدارة. لا يتم تفعيل أي وكالة تلقائياً.', style: TextStyle(color: muted)),
    ]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
      FilledButton(
        onPressed: () async {
          final agencyName = name.text.trim();
          final countryCode = country.text.trim().toUpperCase();
          if (agencyName.length < 2 || countryCode.length < 2 || countryCode.length > 3) {
            _notice(context, 'بيانات غير مكتملة', 'أدخل اسم الوكالة ورمز الدولة مثل IQ.');
            return;
          }
          try {
            final user = Supabase.instance.client.auth.currentUser;
            if (user == null) throw AuthException('يجب تسجيل الدخول أولاً.');
            await Supabase.instance.client.from('agency_applications').insert({
              'applicant_id': user.id,
              'agency_name': agencyName,
              'country_code': countryCode,
            });
            if (!context.mounted) return;
            Navigator.pop(context);
            _notice(context, 'تم إرسال الطلب', 'وصل طلب الوكالة إلى الإدارة بحالة قيد المراجعة. لن يتم إنشاء وكالة قبل موافقة الإدارة.');
          } on PostgrestException catch (e) {
            _notice(context, 'تعذر إرسال الطلب', e.message);
          } on AuthException catch (e) {
            _notice(context, 'تعذر إرسال الطلب', e.message);
          } catch (_) {
            _notice(context, 'تعذر إرسال الطلب', 'تحقق من اتصال الخادم وتطبيق ترحيل قاعدة البيانات أولاً.');
          }
        },
        child: const Text('إرسال طلب الوكالة'),
      ),
    ],
  ));
}
