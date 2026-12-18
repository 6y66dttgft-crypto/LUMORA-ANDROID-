import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';
import '../chat/chat_screen.dart';

const _ink = Color(0xFF071014);
const _panel = Color(0xFF101E23);
const _teal = Color(0xFF27D7C2);
const _gold = Color(0xFFD8B765);
const _muted = Color(0xFF9CB1B5);

class ProfileEditorPage extends StatefulWidget {
  const ProfileEditorPage({super.key});
  @override
  State<ProfileEditorPage> createState() => _ProfileEditorPageState();
}

class _ProfileEditorPageState extends State<ProfileEditorPage> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _country = TextEditingController();
  final _bio = TextEditingController();
  final _picker = ImagePicker();
  bool _loading = true, _saving = false, _uploading = false;
  String? _avatar;

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _name.dispose(); _username.dispose(); _country.dispose(); _bio.dispose(); super.dispose(); }

  Future<void> _load() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final row = await Supabase.instance.client.from('profiles').select().eq('id', user.id).single();
      _name.text = row['display_name']?.toString() ?? '';
      _username.text = row['username']?.toString() ?? '';
      _country.text = row['country_code']?.toString() ?? '';
      _bio.text = row['bio']?.toString() ?? '';
      _avatar = row['avatar_url']?.toString();
    } catch (e) { _toast('تعذر تحميل الملف الشخصي: $e'); }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pickAvatar() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null || _uploading) return;
    final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 86, maxWidth: 1400);
    if (file == null) return;
    setState(() => _uploading = true);
    try {
      final ext = file.name.contains('.') ? file.name.split('.').last.toLowerCase() : 'jpg';
      final path = '${user.id}/avatar-${DateTime.now().millisecondsSinceEpoch}.$ext';
      await Supabase.instance.client.storage.from('lumora-media').uploadBinary(
        path, await file.readAsBytes(),
        fileOptions: FileOptions(contentType: file.mimeType ?? 'image/jpeg', upsert: true),
      );
      _avatar = Supabase.instance.client.storage.from('lumora-media').getPublicUrl(path);
      if (mounted) setState(() {});
    } catch (e) { _toast('تعذر رفع الصورة: $e'); }
    if (mounted) setState(() => _uploading = false);
  }

  Future<void> _save() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null || _saving) return;
    if (_name.text.trim().length < 2) { _toast('اكتب اسماً من حرفين على الأقل.'); return; }
    setState(() => _saving = true);
    try {
      await Supabase.instance.client.from('profiles').update({
        'display_name': _name.text.trim(),
        'username': _username.text.trim().isEmpty ? null : _username.text.trim().replaceAll('@', ''),
        'country_code': _country.text.trim().toUpperCase(),
        'bio': _bio.text.trim(),
        'avatar_url': _avatar,
      }).eq('id', user.id);
      _toast('تم حفظ الملف الشخصي.');
      if (mounted) Navigator.pop(context, true);
    } on PostgrestException catch (e) { _toast(e.code == '23505' ? 'اسم المستخدم مستخدم بالفعل.' : e.message); }
    catch (e) { _toast('تعذر الحفظ: $e'); }
    if (mounted) setState(() => _saving = false);
  }

  void _toast(String text) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text))); }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _ink,
    appBar: AppBar(backgroundColor: _ink, title: const Text('تعديل الملف الشخصي')),
    body: _loading ? const Center(child: CircularProgressIndicator(color: _teal)) : ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Center(child: Stack(children: [
          CircleAvatar(radius: 54, backgroundColor: _panel, backgroundImage: _avatar == null ? null : NetworkImage(_avatar!), child: _avatar == null ? const Icon(Icons.person, size: 54, color: _gold) : null),
          Positioned(bottom: 0, right: 0, child: IconButton.filled(onPressed: _uploading ? null : _pickAvatar, icon: _uploading ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.camera_alt), style: IconButton.styleFrom(backgroundColor: _teal, foregroundColor: _ink))),
        ])),
        const SizedBox(height: 22),
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'الاسم الظاهر')),
        const SizedBox(height: 12),
        TextField(controller: _username, decoration: const InputDecoration(labelText: 'اسم المستخدم')),
        const SizedBox(height: 12),
        TextField(controller: _country, maxLength: 3, decoration: const InputDecoration(labelText: 'رمز الدولة مثل IQ')),
        const SizedBox(height: 12),
        TextField(controller: _bio, maxLines: 4, maxLength: 300, decoration: const InputDecoration(labelText: 'نبذة عنك')),
        const SizedBox(height: 18),
        FilledButton.icon(onPressed: _saving || _uploading ? null : _save, icon: const Icon(Icons.save_outlined), label: Text(_saving ? 'جارٍ الحفظ...' : 'حفظ التعديلات')),
      ],
    ),
  );
}

class SocialFeedPage extends StatefulWidget {
  const SocialFeedPage({super.key});
  @override
  State<SocialFeedPage> createState() => _SocialFeedPageState();
}

class _SocialFeedPageState extends State<SocialFeedPage> {
  final _picker = ImagePicker();
  final _caption = TextEditingController();
  bool _posting = false;
  late Future<List<Map<String, dynamic>>> _feed;

  @override
  void initState() { super.initState(); _feed = _loadFeed(); }
  @override
  void dispose() { _caption.dispose(); super.dispose(); }

  Future<List<Map<String, dynamic>>> _loadFeed() async {
    final rows = await Supabase.instance.client.from('posts')
      .select('id,author_id,caption,media_path,media_type,created_at')
      .order('created_at', ascending: false).limit(60);
    final posts = rows.map((e) => Map<String, dynamic>.from(e)).toList();
    final ids = posts.map((e) => e['author_id'] as String).toSet().toList();
    if (ids.isEmpty) return posts;
    final profiles = await Supabase.instance.client.from('profiles').select('id,display_name,avatar_url').inFilter('id', ids);
    final byId = {for (final p in profiles) p['id'] as String: Map<String, dynamic>.from(p)};
    for (final post in posts) { post['author'] = byId[post['author_id']]; }
    return posts;
  }

  Future<void> _refresh() async { final f = _loadFeed(); setState(() => _feed = f); await f; }

  Future<void> _createPost({String? type, XFile? media}) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null || _posting) return;
    final caption = _caption.text.trim();
    if (caption.isEmpty && media == null) { _toast('اكتب نصاً أو اختر صورة أو فيديو.'); return; }
    setState(() => _posting = true);
    try {
      String? path;
      if (media != null && type != null) {
        final ext = media.name.contains('.') ? media.name.split('.').last.toLowerCase() : (type == 'video' ? 'mp4' : 'jpg');
        path = '${user.id}/posts/${DateTime.now().millisecondsSinceEpoch}.$ext';
        await Supabase.instance.client.storage.from('lumora-media').uploadBinary(
          path, await media.readAsBytes(),
          fileOptions: FileOptions(contentType: media.mimeType ?? (type == 'video' ? 'video/mp4' : 'image/jpeg')),
        );
      }
      await Supabase.instance.client.from('posts').insert({
        'author_id': user.id, 'caption': caption, 'media_path': path,
        'media_type': type ?? 'text',
      });
      _caption.clear();
      await _refresh();
      _toast('تم نشر مشاركتك.');
    } catch (e) { _toast('تعذر النشر: $e'); }
    if (mounted) setState(() => _posting = false);
  }

  Future<void> _compose() async {
    await showModalBottomSheet<void>(
      context: context, isScrollControlled: true, backgroundColor: _panel,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(ctx).viewInsets.bottom + 18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('منشور جديد', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(controller: _caption, maxLines: 4, maxLength: 3000, decoration: const InputDecoration(hintText: 'ماذا تريد أن تشارك؟')),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: _posting ? null : () async { final f = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 88); if (f != null && ctx.mounted) { Navigator.pop(ctx); await _createPost(type: 'image', media: f); } }, icon: const Icon(Icons.image_outlined), label: const Text('إضافة صورة')),
          OutlinedButton.icon(onPressed: _posting ? null : () async { final f = await _picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 3)); if (f != null && ctx.mounted) { Navigator.pop(ctx); await _createPost(type: 'video', media: f); } }, icon: const Icon(Icons.video_library_outlined), label: const Text('إضافة فيديو (حتى 3 دقائق)')),
          FilledButton(onPressed: _posting ? null : () { Navigator.pop(ctx); _createPost(); }, child: const Text('نشر نص')),
        ]),
      ),
    );
  }

  Future<void> _deletePost(String id) async {
    try { await Supabase.instance.client.from('posts').delete().eq('id', id); await _refresh(); _toast('تم حذف المنشور.'); }
    catch (e) { _toast('تعذر حذف المنشور: $e'); }
  }

  void _toast(String text) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text))); }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _ink,
    appBar: AppBar(backgroundColor: _ink, title: const Text('مجتمع لومورا'), actions: [IconButton(onPressed: _compose, icon: const Icon(Icons.add_box_outlined, color: _gold))]),
    floatingActionButton: FloatingActionButton(onPressed: _compose, backgroundColor: _teal, foregroundColor: _ink, child: const Icon(Icons.add)),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _feed,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: _teal));
        if (snapshot.hasError) return Center(child: Padding(padding: const EdgeInsets.all(20), child: Text('تعذر تحميل المنشورات. تأكد من تحديث قاعدة البيانات وإتاحة جدول posts في Data API.\n${snapshot.error}', textAlign: TextAlign.center, style: const TextStyle(color: _muted))));
        final posts = snapshot.data ?? [];
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 90),
            children: [
              Card(color: _panel, child: ListTile(leading: const CircleAvatar(backgroundColor: _ink, child: Icon(Icons.edit, color: _teal)), title: const Text('شارك لحظتك مع مجتمع لومورا'), subtitle: const Text('نصوص وصور وفيديوهات'), onTap: _compose)),
              if (posts.isEmpty) const Padding(padding: EdgeInsets.all(40), child: Center(child: Text('لا توجد منشورات بعد. كن أول من يشارك!', style: TextStyle(color: _muted)))),
              for (final post in posts) _PostCard(post: post, onDelete: () => _deletePost(post['id'] as String)),
            ],
          ),
        );
      },
    ),
  );
}

class _PostCard extends StatelessWidget {
  final Map<String, dynamic> post;
  final VoidCallback onDelete;
  const _PostCard({required this.post, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final author = post['author'] as Map<String, dynamic>?;
    final myId = Supabase.instance.client.auth.currentUser?.id;
    final own = post['author_id'] == myId;
    final mediaPath = post['media_path']?.toString();
    final mediaType = post['media_type']?.toString() ?? 'text';
    final mediaUrl = mediaPath == null ? null : Supabase.instance.client.storage.from('lumora-media').getPublicUrl(mediaPath);
    return Card(
      color: _panel,
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ListTile(
          leading: CircleAvatar(backgroundColor: _ink, backgroundImage: author?['avatar_url'] == null ? null : NetworkImage(author!['avatar_url'] as String), child: author?['avatar_url'] == null ? const Icon(Icons.person, color: _gold) : null),
          title: Text(author?['display_name']?.toString() ?? 'عضو لومورا'),
          subtitle: Text(_date(post['created_at']?.toString()), style: const TextStyle(color: _muted, fontSize: 11)),
          trailing: own ? PopupMenuButton<String>(onSelected: (v) { if (v == 'delete') onDelete(); }, itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('حذف المنشور'))]) : null,
        ),
        if ((post['caption'] as String?)?.isNotEmpty == true) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 14), child: Text(post['caption'] as String, style: const TextStyle(height: 1.5))),
        if (mediaUrl != null && mediaType == 'image') Image.network(mediaUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(height: 180, child: Center(child: Icon(Icons.broken_image_outlined)))),
        if (mediaUrl != null && mediaType == 'video') _VideoPost(url: mediaUrl),
      ]),
    );
  }

  String _date(String? value) { final d = DateTime.tryParse(value ?? '')?.toLocal(); if (d == null) return ''; return '${d.day}/${d.month}/${d.year} • ${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}'; }
}

class _VideoPost extends StatefulWidget {
  final String url;
  const _VideoPost({required this.url});
  @override
  State<_VideoPost> createState() => _VideoPostState();
}
class _VideoPostState extends State<_VideoPost> {
  late final VideoPlayerController _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))..initialize().then((_) { if (mounted) setState(() {}); });
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    if (!_controller.value.isInitialized) return const SizedBox(height: 210, child: Center(child: CircularProgressIndicator(color: _teal)));
    return AspectRatio(aspectRatio: _controller.value.aspectRatio, child: Stack(alignment: Alignment.center, children: [
      VideoPlayer(_controller),
      IconButton.filled(onPressed: () { setState(() { _controller.value.isPlaying ? _controller.pause() : _controller.play(); }); }, icon: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow), style: IconButton.styleFrom(backgroundColor: Colors.black54)),
    ]));
  }
}

class MatchingPage extends StatefulWidget {
  const MatchingPage({super.key});
  @override
  State<MatchingPage> createState() => _MatchingPageState();
}
class _MatchingPageState extends State<MatchingPage> {
  late Future<List<Map<String, dynamic>>> _people;
  final Set<String> _liked = {};
  @override
  void initState() { super.initState(); _people = _load(); }
  Future<List<Map<String, dynamic>>> _load() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return [];
    final rows = await Supabase.instance.client.from('profiles').select('id,display_name,username,country_code,bio,avatar_url').neq('id', user.id).limit(80);
    final likes = await Supabase.instance.client.from('user_likes').select('to_user_id').eq('from_user_id', user.id);
    _liked.addAll(likes.map((e) => e['to_user_id'] as String));
    return rows.map((e) => Map<String, dynamic>.from(e)).toList();
  }
  Future<void> _like(Map<String, dynamic> person) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final id = person['id'] as String;
    try {
      await Supabase.instance.client.from('user_likes').upsert({'from_user_id': user.id, 'to_user_id': id}, onConflict: 'from_user_id,to_user_id', ignoreDuplicates: true);
      if (mounted) setState(() => _liked.add(id));
      final low = user.id.compareTo(id) < 0 ? user.id : id;
      final high = user.id.compareTo(id) < 0 ? id : user.id;
      final match = await Supabase.instance.client.from('matches').select('id').eq('user_low', low).eq('user_high', high).maybeSingle();
      if (match != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تطابق متبادل مع ${person['display_name']}!')));
        final conversationId = await Supabase.instance.client.rpc('create_lumora_direct_conversation', params: {'p_other_user': id}) as String;
        if (mounted) await Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoomPage(conversationId: conversationId, title: person['display_name']?.toString() ?? 'تطابق جديد')));
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال الإعجاب. سيظهر التطابق عند الإعجاب المتبادل.')));
      }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تسجيل الإعجاب: $e'))); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _ink,
    appBar: AppBar(backgroundColor: _ink, title: const Text('اكتشف وتطابق')),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _people,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: _teal));
        if (snapshot.hasError) return Center(child: Text('تعذر تحميل الأعضاء: ${snapshot.error}', textAlign: TextAlign.center));
        final people = snapshot.data ?? [];
        if (people.isEmpty) return const Center(child: Text('سيظهر الأعضاء هنا عند انضمامهم.'));
        return RefreshIndicator(onRefresh: () async { final f = _load(); setState(() => _people = f); await f; }, child: ListView.builder(
          padding: const EdgeInsets.all(12), itemCount: people.length,
          itemBuilder: (_, i) {
            final p = people[i]; final id = p['id'] as String; final avatar = p['avatar_url'] as String?;
            return Card(color: _panel, child: ListTile(
              contentPadding: const EdgeInsets.all(10),
              leading: CircleAvatar(radius: 28, backgroundImage: avatar == null ? null : NetworkImage(avatar), child: avatar == null ? const Icon(Icons.person, color: _gold) : null),
              title: Text(p['display_name']?.toString() ?? 'عضو لومورا'),
              subtitle: Text('${p['country_code'] ?? 'دولي'} • ${p['bio'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _muted)),
              trailing: IconButton(onPressed: _liked.contains(id) ? null : () => _like(p), icon: Icon(_liked.contains(id) ? Icons.favorite : Icons.favorite_border, color: _liked.contains(id) ? Colors.pinkAccent : _teal)),
            ));
          },
        ));
      },
    ),
  );
}

class AdminConsolePage extends StatefulWidget {
  const AdminConsolePage({super.key});
  @override
  State<AdminConsolePage> createState() => _AdminConsolePageState();
}
class _AdminConsolePageState extends State<AdminConsolePage> {
  late Future<Map<String, List<Map<String, dynamic>>>> _data;
  @override
  void initState() { super.initState(); _data = _load(); }
  Future<Map<String, List<Map<String, dynamic>>>> _load() async {
    final db = Supabase.instance.client;
    final requests = await db.from('verification_requests').select('id,user_id,status,method,evidence_path,created_at').order('created_at', ascending: false).limit(100);
    final reports = await db.from('user_reports').select('id,reporter_id,reported_user_id,reason,status,created_at').order('created_at', ascending: false).limit(100);
    return {'verification': requests.map((e) => Map<String,dynamic>.from(e)).toList(), 'reports': reports.map((e) => Map<String,dynamic>.from(e)).toList()};
  }
  Future<void> _review(String table, String id, String status) async {
    final user = Supabase.instance.client.auth.currentUser;
    try {
      final values = <String,dynamic>{'status':status};
      if (table == 'verification_requests') { values['reviewed_by']=user?.id; values['review_note']=status == 'verified' ? 'Reviewed by LUMORA administrator' : 'Rejected by LUMORA administrator'; }
      await Supabase.instance.client.from(table).update(values).eq('id',id);
      if (mounted) setState(() => _data = _load());
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تحديث الحالة.')));
    } catch(e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر التحديث: $e'))); }
  }

  Future<void> _showEvidence(String path) async {
    try {
      final url = await Supabase.instance.client.storage.from('lumora-verification').createSignedUrl(path, 90);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('صورة التحقق الخاصة'),
        content: Image.network(url, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Text('تعذر عرض الصورة.')),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق'))],
      ));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر فتح صورة التحقق: $e')));
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _ink, appBar: AppBar(backgroundColor: _ink, title: const Text('إدارة LUMORA')),
    body: FutureBuilder<Map<String,List<Map<String,dynamic>>>>(
      future:_data, builder:(context,s) {
        if(s.connectionState==ConnectionState.waiting) return const Center(child:CircularProgressIndicator(color:_teal));
        if(s.hasError) return Center(child:Text('تعذر تحميل لوحة الإدارة: ${s.error}'));
        final data=s.data!;
        return RefreshIndicator(onRefresh:() async { final f=_load(); setState(()=>_data=f); await f; }, child:ListView(padding:const EdgeInsets.all(14),children:[
          const Text('طلبات التحقق',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:_gold)),
          for(final r in data['verification']!) Card(color:_panel,child:ListTile(
            title:Text('طلب ${(r['user_id'] as String).substring(0,8)}'),
            subtitle:Text('الحالة: ${r['status']} • ${r['method']}'),
            trailing:Wrap(mainAxisSize:MainAxisSize.min,children:[
              if(r['evidence_path']!=null) IconButton(tooltip:'عرض صورة التحقق',onPressed:()=>_showEvidence(r['evidence_path'] as String),icon:const Icon(Icons.image_outlined,color:_teal)),
              PopupMenuButton<String>(onSelected:(v)=>_review('verification_requests',r['id'] as String,v),itemBuilder:(_)=>const [PopupMenuItem(value:'in_review',child:Text('قيد المراجعة')),PopupMenuItem(value:'verified',child:Text('تأكيد التحقق')),PopupMenuItem(value:'rejected',child:Text('رفض'))]),
            ]),
          )),
          const SizedBox(height:18),
          const Text('البلاغات',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:_gold)),
          for(final r in data['reports']!) Card(color:_panel,child:ListTile(
            title:Text((r['reason'] as String),maxLines:2,overflow:TextOverflow.ellipsis),
            subtitle:Text('الحالة: ${r['status']}'),
            trailing:PopupMenuButton<String>(onSelected:(v)=>_review('user_reports',r['id'] as String,v),itemBuilder:(_)=>const [PopupMenuItem(value:'reviewing',child:Text('قيد المراجعة')),PopupMenuItem(value:'resolved',child:Text('تم الحل')),PopupMenuItem(value:'dismissed',child:Text('إغلاق البلاغ'))]),
          )),
        ]));
      },
    ),
  );
}
