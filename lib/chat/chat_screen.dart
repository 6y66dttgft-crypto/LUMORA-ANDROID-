import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const Color chatInk = Color(0xFF071014);
const Color chatPanel = Color(0xFF101E23);
const Color chatTeal = Color(0xFF27D7C2);
const Color chatGold = Color(0xFFD8B765);
const Color chatMuted = Color(0xFF9CB1B5);

class ConversationListPage extends StatefulWidget {
  const ConversationListPage({super.key});
  @override
  State<ConversationListPage> createState() => _ConversationListPageState();
}

class _ConversationListPageState extends State<ConversationListPage> {
  late Future<List<Map<String, dynamic>>> conversations;

  @override
  void initState() {
    super.initState();
    conversations = loadConversations();
  }

  Future<List<Map<String, dynamic>>> loadConversations() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return [];
    final rows = await Supabase.instance.client
        .from('conversation_members')
        .select('conversation_id, conversations(id, title, kind, created_at)')
        .eq('user_id', user.id)
        .order('joined_at', ascending: false);
    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<void> refresh() async {
    final next = loadConversations();
    setState(() => conversations = next);
    await next;
  }

  Future<void> _hideAllChats() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: chatPanel,
        title: const Text('حذف جميع الدردشات من حسابك؟'),
        content: const Text('سيتم إخفاء كل المحادثات من قائمتك فقط. لن تُحذف رسائل الطرف الآخر أو سجلاته.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('تأكيد الحذف')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await Supabase.instance.client.rpc('hide_all_my_conversations');
      await refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حذف المحادثات من قائمتك.')));
    } on PostgrestException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر الحذف: ${e.message}')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حذف المحادثات. طبّق تحديث قاعدة البيانات رقم 006.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: chatInk,
    appBar: AppBar(
      backgroundColor: chatInk,
      title: const Text('المحادثات'),
      actions: [
        IconButton(
          tooltip: 'حذف جميع الدردشات',
          onPressed: _hideAllChats,
          icon: const Icon(Icons.delete_sweep_outlined, color: Colors.redAccent),
        ),
      ],
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
    future: conversations,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator(color: chatTeal));
      }
      if (snapshot.hasError) {
        return Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('تعذر تحميل المحادثات. تأكد من تطبيق ترحيل قاعدة البيانات.\n${snapshot.error}', textAlign: TextAlign.center, style: const TextStyle(color: chatMuted)),
        ));
      }
      final items = snapshot.data ?? [];
      if (items.isEmpty) {
        return RefreshIndicator(
          onRefresh: refresh,
          child: ListView(children: const [
            SizedBox(height: 90),
            Icon(Icons.forum_outlined, color: chatTeal, size: 56),
            SizedBox(height: 16),
            Center(child: Text('لا توجد محادثات بعد', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            SizedBox(height: 8),
            Center(child: Text('اكتشف أشخاصاً وابدأ محادثة جديدة.', style: TextStyle(color: chatMuted))),
          ]),
        );
      }
      return RefreshIndicator(
        onRefresh: refresh,
        child: ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: items.length,
          separatorBuilder: (_, __) => const Divider(color: Colors.white12),
          itemBuilder: (context, index) {
            final conversation = items[index]['conversations'];
            if (conversation == null) return const SizedBox.shrink();
            final data = Map<String, dynamic>.from(conversation);
            final title = (data['title'] as String?) ?? 'محادثة لومورا';
            return ListTile(
              leading: const CircleAvatar(backgroundColor: chatPanel, child: Icon(Icons.person_outline, color: chatGold)),
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('افتح المحادثة', style: TextStyle(color: chatMuted)),
              trailing: const Icon(Icons.chevron_left, color: chatGold),
              onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => ChatRoomPage(conversationId: data['id'] as String, title: title),
              )),
            );
          },
        ),
      );
    },
    ),
  );
}

class PeopleDiscoveryPage extends StatefulWidget {
  const PeopleDiscoveryPage({super.key});
  @override
  State<PeopleDiscoveryPage> createState() => _PeopleDiscoveryPageState();
}

class _PeopleDiscoveryPageState extends State<PeopleDiscoveryPage> {
  late Future<List<Map<String, dynamic>>> people;

  @override
  void initState() {
    super.initState();
    people = loadPeople();
  }

  Future<List<Map<String, dynamic>>> loadPeople() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return [];
    final rows = await Supabase.instance.client
        .from('profiles')
        .select('id, display_name, country_code, bio')
        .neq('id', user.id)
        .limit(40);
    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<void> startChat(Map<String, dynamic> person) async {
    try {
      final id = await Supabase.instance.client.rpc(
        'create_lumora_direct_conversation',
        params: {'p_other_user': person['id']},
      ) as String;
      if (!mounted) return;
      final name = (person['display_name'] as String?) ?? 'محادثة جديدة';
      await Navigator.push(context, MaterialPageRoute(
        builder: (_) => ChatRoomPage(conversationId: id, title: name),
      ));
    } on PostgrestException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر بدء المحادثة. تحقق من إعداد قاعدة البيانات.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: people,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator(color: chatTeal));
      }
      if (snapshot.hasError) {
        return Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('تعذر تحميل الأشخاص. ${snapshot.error}', textAlign: TextAlign.center, style: const TextStyle(color: chatMuted)),
        ));
      }
      final items = snapshot.data ?? [];
      if (items.isEmpty) return const Center(child: Text('لا يوجد أعضاء لعرضهم حالياً.', style: TextStyle(color: chatMuted)));
      return ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: items.length,
        separatorBuilder: (_, __) => const Divider(color: Colors.white12),
        itemBuilder: (context, index) {
          final person = items[index];
          final name = (person['display_name'] as String?) ?? 'عضو لومورا';
          final country = (person['country_code'] as String?) ?? 'دولي';
          return ListTile(
            leading: const CircleAvatar(backgroundColor: chatPanel, child: Icon(Icons.person, color: chatGold)),
            title: Text(name),
            subtitle: Text(country, style: const TextStyle(color: chatMuted)),
            trailing: IconButton(
              tooltip: 'مراسلة',
              onPressed: () => startChat(person),
              icon: const Icon(Icons.chat_bubble_outline, color: chatTeal),
            ),
          );
        },
      );
    },
  );
}

class ChatRoomPage extends StatefulWidget {
  final String conversationId;
  final String title;
  const ChatRoomPage({super.key, required this.conversationId, required this.title});

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final controller = TextEditingController();
  late final Stream<List<Map<String, dynamic>>> messageStream;
  bool sending = false;

  @override
  void initState() {
    super.initState();
    messageStream = Supabase.instance.client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', widget.conversationId)
        .order('created_at');
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final body = controller.text.trim();
    final user = Supabase.instance.client.auth.currentUser;
    if (body.isEmpty || user == null || sending) return;
    setState(() => sending = true);
    try {
      await Supabase.instance.client.from('messages').insert({
        'conversation_id': widget.conversationId,
        'sender_id': user.id,
        'body': body,
      });
      controller.clear();
    } on PostgrestException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _deleteForEveryone(String messageId) async {
    try {
      await Supabase.instance.client.from('messages').update({
        'body': 'تم حذف هذه الرسالة',
        'deleted_for_all': true,
        'deleted_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', messageId);
    } on PostgrestException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر حذف الرسالة: ${e.message}')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حذف الرسالة للجميع.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: chatInk,
    appBar: AppBar(title: Text(widget.title), backgroundColor: chatInk),
    body: Column(children: [
      Expanded(
        child: StreamBuilder<List<Map<String, dynamic>>>(
          stream: messageStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('تعذر تحميل الرسائل: ${snapshot.error}', style: const TextStyle(color: chatMuted)));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: chatTeal));
            final messages = snapshot.data!;
            if (messages.isEmpty) return const Center(child: Text('ابدأ المحادثة برسالة ترحيب.', style: TextStyle(color: chatMuted)));
            final myId = Supabase.instance.client.auth.currentUser?.id;
            return ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[index];
                final mine = message['sender_id'] == myId;
                return Align(
                  alignment: mine ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 300),
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: mine ? const Color(0xFF124C49) : chatPanel,
                      border: Border.all(color: (mine ? chatTeal : chatGold).withValues(alpha: .22)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            message['deleted_for_all'] == true ? 'تم حذف هذه الرسالة' : message['body'] as String,
                            style: TextStyle(color: message['deleted_for_all'] == true ? chatMuted : Colors.white, fontStyle: message['deleted_for_all'] == true ? FontStyle.italic : FontStyle.normal),
                          ),
                        ),
                        if (mine && message['deleted_for_all'] != true)
                          PopupMenuButton<String>(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 44),
                            icon: const Icon(Icons.more_vert, size: 18, color: chatMuted),
                            onSelected: (value) async {
                              if (value != 'delete') return;
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (dialogContext) => AlertDialog(
                                  backgroundColor: chatPanel,
                                  title: const Text('حذف الرسالة للجميع؟'),
                                  content: const Text('ستظهر للطرف الآخر عبارة تفيد بأن الرسالة حُذفت.'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
                                    FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('حذف')),
                                  ],
                                ),
                              );
                              if (confirm == true) await _deleteForEveryone(message['id'] as String);
                            },
                            itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('حذف للجميع'))],
                          ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
      SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(children: [
          Expanded(child: TextField(
            controller: controller,
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => send(),
            decoration: InputDecoration(
              hintText: 'اكتب رسالتك...',
              filled: true,
              fillColor: chatPanel,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
            ),
          )),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: sending ? null : send,
            style: IconButton.styleFrom(backgroundColor: chatTeal, foregroundColor: chatInk),
            icon: sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send),
          ),
        ]),
      )),
    ]),
  );
}
