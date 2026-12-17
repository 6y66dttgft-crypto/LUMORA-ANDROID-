import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _callPanel = Color(0xFF101E23);
const _callTeal = Color(0xFF27D7C2);
const _callGold = Color(0xFFD8B765);
const _callMuted = Color(0xFF9CB1B5);

class CallHistoryPage extends StatefulWidget {
  const CallHistoryPage({super.key});
  @override
  State<CallHistoryPage> createState() => _CallHistoryPageState();
}

class _CallHistoryPageState extends State<CallHistoryPage> {
  late Future<List<Map<String, dynamic>>> _history;

  @override
  void initState() {
    super.initState();
    _history = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return [];
    final rows = await Supabase.instance.client
        .from('call_history')
        .select('id,caller_id,callee_id,call_type,status,started_at,duration_seconds')
        .or('caller_id.eq.${user.id},callee_id.eq.${user.id}')
        .order('started_at', ascending: false)
        .limit(100);
    return rows.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _history = next);
    await next;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: _history,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator(color: _callTeal));
      }
      if (snapshot.hasError) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('سجل المكالمات غير متاح حالياً. طبّق تحديث قاعدة البيانات رقم 006 ثم اربط خدمة المكالمات.', textAlign: TextAlign.center, style: TextStyle(color: _callMuted)),
          ),
        );
      }
      final rows = snapshot.data ?? [];
      if (rows.isEmpty) {
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(children: const [
            SizedBox(height: 90),
            Icon(Icons.call_log_outlined, color: _callTeal, size: 58),
            SizedBox(height: 14),
            Center(child: Text('لا توجد مكالمات بعد', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            SizedBox(height: 8),
            Center(child: Text('ستظهر المكالمات هنا بعد ربط خدمة الاتصال.', style: TextStyle(color: _callMuted))),
          ]),
        );
      }
      final myId = Supabase.instance.client.auth.currentUser?.id;
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: rows.length,
          separatorBuilder: (_, __) => const Divider(color: Colors.white12),
          itemBuilder: (context, index) {
            final row = rows[index];
            final outgoing = row['caller_id'] == myId;
            final missed = row['status'] == 'missed';
            final video = row['call_type'] == 'video';
            final seconds = (row['duration_seconds'] as num?)?.toInt() ?? 0;
            final otherId = outgoing ? row['callee_id'] as String : row['caller_id'] as String;
            final shortId = otherId.toString().substring(0, otherId.toString().length < 8 ? otherId.toString().length : 8);
            final date = DateTime.tryParse(row['started_at']?.toString() ?? '')?.toLocal();
            final dateText = date == null ? '' : '${date.day}/${date.month}/${date.year}  ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: _callPanel,
                child: Icon(missed ? Icons.call_missed : (video ? Icons.videocam_outlined : Icons.call_outlined), color: missed ? Colors.redAccent : _callTeal),
              ),
              title: Text(outgoing ? 'مكالمة صادرة • $shortId' : 'مكالمة واردة • $shortId'),
              subtitle: Text('$dateText  •  ${seconds ~/ 60} دقيقة ${seconds % 60} ثانية', style: const TextStyle(color: _callMuted)),
              trailing: Icon(outgoing ? Icons.call_made : Icons.call_received, color: _callGold),
            );
          },
        ),
      );
    },
  );
}
