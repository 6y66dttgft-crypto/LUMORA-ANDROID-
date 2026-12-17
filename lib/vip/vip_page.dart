import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _vipInk = Color(0xFF071014);
const _vipPanel = Color(0xFF101E23);
const _vipTeal = Color(0xFF27D7C2);
const _vipGold = Color(0xFFD8B765);
const _vipMuted = Color(0xFF9CB1B5);

class VipPage extends StatefulWidget {
  const VipPage({super.key});
  @override
  State<VipPage> createState() => _VipPageState();
}

class _VipPageState extends State<VipPage> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
  late Future<Map<String, dynamic>?> _vip;

  @override
  void initState() {
    super.initState();
    _vip = _loadVip();
  }

  Future<Map<String, dynamic>?> _loadVip() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return null;
    return Supabase.instance.client.from('user_vip_levels')
        .select('level,is_infinite,experience_points,updated_at')
        .eq('user_id', user.id).maybeSingle();
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
    future: _vip,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator(color: _vipTeal));
      }
      final data = snapshot.data;
      final level = (data?['level'] as num?)?.toInt() ?? 0;
      final infinite = data?['is_infinite'] == true;
      final xp = (data?['experience_points'] as num?)?.toInt() ?? 0;
      return Scaffold(
        backgroundColor: _vipInk,
        appBar: AppBar(backgroundColor: _vipInk, title: const Text('عالم VIP')),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            AnimatedBuilder(
              animation: _motion,
              builder: (context, child) {
                final angle = math.sin(_motion.value * math.pi * 2) * .035;
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()..setEntry(3, 2, .001)..rotateY(angle)..rotateX(math.cos(_motion.value * math.pi * 2) * .012),
                  child: child,
                );
              },
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF59431C), Color(0xFF182A2B), Color(0xFF10151C)]),
                  border: Border.all(color: _vipGold.withValues(alpha: .75), width: 1.4),
                  boxShadow: [BoxShadow(color: _vipGold.withValues(alpha: .16), blurRadius: 26, spreadRadius: 2)],
                ),
                child: Column(children: [
                  const Icon(Icons.diamond_outlined, color: _vipGold, size: 54),
                  const SizedBox(height: 12),
                  const Text('LUMORA VIP', style: TextStyle(color: _vipGold, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 3)),
                  const SizedBox(height: 8),
                  Text(infinite ? 'VIP ∞' : 'VIP $level', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white)),
                  const SizedBox(height: 8),
                  Text(infinite ? 'العضوية الملكية اللامحدودة' : 'المستوى الحالي من 20', style: const TextStyle(color: _vipMuted)),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: const LinearProgressIndicator(value: 1, minHeight: 5, color: _vipTeal, backgroundColor: Color(0x44333333)),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 20),
            Card(color: _vipPanel, child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('مستويات العضوية', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('مستواك الحالي: ${infinite ? '∞' : level}  •  نقاط الخبرة: $xp', style: const TextStyle(color: _vipMuted)),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (var i = 1; i <= 20; i++)
                    Container(
                      width: 48, height: 42, alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: level >= i ? const Color(0xFF4A3A1D) : const Color(0xFF172329),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: level >= i ? _vipGold : Colors.white12),
                      ),
                      child: Text('$i', style: TextStyle(color: level >= i ? _vipGold : _vipMuted, fontWeight: FontWeight.bold)),
                    ),
                  Container(width: 48, height: 42, alignment: Alignment.center,
                    decoration: BoxDecoration(color: infinite ? const Color(0xFF4A3A1D) : _vipPanel, borderRadius: BorderRadius.circular(12), border: Border.all(color: _vipGold)),
                    child: const Text('∞', style: TextStyle(color: _vipGold, fontWeight: FontWeight.bold))),
                ]),
              ]),
            )),
            const SizedBox(height: 12),
            const Card(
              color: _vipPanel,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'تتغير الشارة والاسم بتأثير متحرك حسب المستوى. ترقية المستوى والمزايا لا تُمنح من الجهاز؛ تعتمد على سجل موثوق في الخادم حتى لا يستطيع أحد تعديل رتبته بنفسه.',
                  style: TextStyle(color: _vipMuted, height: 1.6),
                ),
              ),
            ),
            if (snapshot.hasError)
              const Padding(padding: EdgeInsets.all(12), child: Text('طبّق تحديث قاعدة البيانات رقم 006 لعرض مستواك المحفوظ.', style: TextStyle(color: Colors.orangeAccent))),
          ],
        ),
      );
    },
  );
}
