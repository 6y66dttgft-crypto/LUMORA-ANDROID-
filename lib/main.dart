import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth/auth_screen.dart';
import 'services/lumora_backend.dart';
import 'chat/chat_screen.dart';
import 'verification/verification_page.dart';
import 'calls/call_history_page.dart';
import 'vip/vip_page.dart';
import 'widgets/lumora_brand_mark.dart';
import 'social/social_pages.dart';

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
  Widget build(BuildContext context) => MaterialApp(
    title: 'LUMORA ROYALE',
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

class AppGate extends StatelessWidget {
  const AppGate({super.key});
  @override
  Widget build(BuildContext context) {
    if (!LumoraBackend.isConfigured) return const BackendSetupPage();
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ??
            Supabase.instance.client.auth.currentSession;
        if (session != null) return const MainShell();
        if (snapshot.hasError) {
          return AuthScreen(
            initialError: 'تعذر استعادة جلسة الدخول. تحقق من الإنترنت ثم أعد المحاولة.',
          );
        }
        return const AuthScreen();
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
          LumoraBrandMark(size: 92),
          SizedBox(height: 16),
          Text('لومورا رويال  LUMORA ROYALE', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          SizedBox(height: 12),
          Text('واجهة التطبيق جاهزة، لكن يجب ربط مشروع Supabase أولاً لتفعيل التسجيل والحسابات.', textAlign: TextAlign.center, style: TextStyle(color: muted, height: 1.6)),
          SizedBox(height: 18),
          Text('شغّل التطبيق مع SUPABASE_URL و SUPABASE_PUBLISHABLE_KEY باستخدام --dart-define. لا تضع service_role key داخل التطبيق.', textAlign: TextAlign.center, style: TextStyle(color: teal, height: 1.6)),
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
  final pages = const [SocialFeedPage(), MatchingPage(), ChatsPage(), CallHistoryPage(), ProfilePage()];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: ink,
      title: const Row(children: [LumoraBrandMark(size: 34), SizedBox(width: 8), Text('LUMORA ROYALE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5, color: gold))]),
      actions: [IconButton(onPressed: () => _notice(context, 'الإشعارات', 'سيتم عرض إشعارات التطابق والرسائل هنا عند تفعيل خدمة الإشعارات.'), icon: const Icon(Icons.notifications_none)), const SizedBox(width: 8)],
    ),
    body: SafeArea(child: pages[tab]),
    bottomNavigationBar: NavigationBar(
      backgroundColor: panel, indicatorColor: gold.withValues(alpha: .20),
      selectedIndex: tab, onDestinationSelected: (value) => setState(() => tab = value),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.dynamic_feed_outlined), selectedIcon: Icon(Icons.dynamic_feed), label: 'المنشورات'),
        NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'مطابقة'),
        NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat), label: 'الدردشة'),
        NavigationDestination(icon: Icon(Icons.call_outlined), selectedIcon: Icon(Icons.call), label: 'المكالمات'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'حسابي'),
      ],
    ),
  );
}

class ChatsPage extends StatelessWidget {
  const ChatsPage({super.key});
  @override
  Widget build(BuildContext context) => const ConversationListPage();
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}
class _ProfilePageState extends State<ProfilePage> {
  late Future<Map<String,dynamic>?> _profile;
  @override
  void initState() { super.initState(); _profile = _load(); }
  Future<Map<String,dynamic>?> _load() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return null;
    return Supabase.instance.client.from('profiles').select('display_name,username,country_code,bio,avatar_url,role').eq('id',user.id).maybeSingle();
  }
  Future<void> _edit() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileEditorPage()));
    if (mounted) setState(() => _profile = _load());
  }
  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String,dynamic>?>(
    future: _profile,
    builder: (context,s) {
      final p=s.data;
      final avatar=p?['avatar_url'] as String?;
      final admin=p?['role']=='admin';
      return ListView(padding: const EdgeInsets.all(18), children: [
        Center(child: CircleAvatar(radius: 48, backgroundColor: panel, backgroundImage: avatar==null?null:NetworkImage(avatar), child: avatar==null?const Icon(Icons.person,size:48,color:gold):null)),
        const SizedBox(height: 10),
        Center(child: Text(p?['display_name']?.toString() ?? 'ملفي الشخصي',style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold))),
        if (p?['username'] != null) Center(child: Text('@${p!['username']}',style:const TextStyle(color:teal))),
        if (p?['country_code'] != null) Center(child: Text(p!['country_code'].toString(),style:const TextStyle(color:muted))),
        if ((p?['bio'] as String?)?.isNotEmpty==true) Padding(padding:const EdgeInsets.only(top:8),child:Text(p!['bio'] as String,textAlign:TextAlign.center,style:const TextStyle(color:muted))),
        const SizedBox(height:18),
        Card(color:panel,child:ListTile(leading:const Icon(Icons.edit,color:gold),title:const Text('تعديل الملف الشخصي'),subtitle:const Text('الاسم والصورة والبلد والنبذة'),trailing:const Icon(Icons.chevron_left),onTap:_edit)),
        Card(color:panel,child:ListTile(leading:const Icon(Icons.post_add,color:teal),title:const Text('منشوراتي'),subtitle:const Text('إدارة منشوراتك من صفحة المجتمع'),onTap:()=>_notice(context,'منشوراتي','انتقل إلى تبويب المنشورات لرؤية منشورات المجتمع.'))),
        Card(color:panel,child:ListTile(leading:const Icon(Icons.diamond_outlined,color:gold),title:const Text('عضوية VIP'),subtitle:const Text('20 مستوى + العضوية اللامحدودة'),trailing:const Icon(Icons.chevron_left),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const VipPage())))),
        Card(color:panel,child:ListTile(leading:const Icon(Icons.verified_user_outlined,color:teal),title:const Text('التحقق من الهوية'),subtitle:const Text('إرسال طلب تحقق ومتابعة حالته'),trailing:const Icon(Icons.chevron_left),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const VerificationPage())))),
        if (admin) Card(color:const Color(0xFF332A17),child:ListTile(leading:const Icon(Icons.admin_panel_settings,color:gold),title:const Text('لوحة الإدارة'),subtitle:const Text('مراجعة طلبات التحقق والبلاغات'),trailing:const Icon(Icons.chevron_left),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const AdminConsolePage())))),
        const SizedBox(height:12),
        FilledButton.icon(onPressed:()=>Supabase.instance.client.auth.signOut(),icon:const Icon(Icons.logout),label:const Text('تسجيل الخروج')),
        if (s.hasError) Padding(padding:const EdgeInsets.all(8),child:Text('تعذر تحميل الملف الشخصي: ${s.error}',style:const TextStyle(color:Colors.orangeAccent))),
      ]);
    },
  );
}

void _notice(BuildContext context,String title,String body) {
  showDialog<void>(context:context,builder:(ctx)=>AlertDialog(backgroundColor:panel,title:Text(title),content:Text(body),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('حسناً'))]));
}
