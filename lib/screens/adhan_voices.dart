import 'package:flutter/foundation.dart' show kIsWeb;

import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart' as audio_players;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/latin_names.dart';
import '../data/l10n.dart';
import '../data/quran.dart' show uiDigits;
import '../data/settings.dart';
import '../services/audio.dart';
import '../services/notify.dart';
import '../theme.dart';
import '../widgets/mihrab_frame.dart';
import '../widgets/ico.dart';
import '../widgets/motion.dart';
import '../widgets/pro_list.dart';
import 'more.dart';
import '../services/haptics.dart';

/// أصوات الأذان: a voice for every prayer — from your phone, bundled with the app, or from a big
/// library of famous muezzins (separated cleanly into Fajr & Regular lists, selectable on any tab).
class AdhanVoicesScreen extends StatefulWidget {
  const AdhanVoicesScreen({super.key, this.initial});

  /// The prayer to open on; null = the shared voice of all the prayers.
  final Prayer? initial;

  @override
  State<AdhanVoicesScreen> createState() => _AdhanVoicesScreenState();
}

enum _VoiceFilter { all, fajr, regular }

const _tabs = <Prayer?>[
  null,
  Prayer.fajr,
  Prayer.dhuhr,
  Prayer.asr,
  Prayer.maghrib,
  Prayer.isha,
];
const _others = [Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha];
const _shared = '_shared';

String _norm(String s) => s
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll(' ', '')
    .toLowerCase();

class _AdhanVoicesScreenState extends State<AdhanVoicesScreen> {
  final player = audio_players.AudioPlayer();
  final searchCtrl = TextEditingController();
  String? playing;
  late Prayer? tab = widget.initial;
  final Map<String, double> progress = {};
  String query = '';
  _VoiceFilter filter = _VoiceFilter.all;
  final Set<AdhanGroup> open = {AdhanGroup.haram, AdhanGroup.famous};

  @override
  void initState() {
    super.initState();
    // Initialize the native audio backend while the library opens, not on the first play tap.
    unawaited(
      player
          .setReleaseMode(audio_players.ReleaseMode.stop)
          .catchError((Object _) {}),
    );
    player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => playing = null);
    });
  }

  @override
  void dispose() {
    searchCtrl.dispose();
    player.dispose();
    super.dispose();
  }

  Settings get s => Settings.I;
  bool get fajrList => tab == Prayer.fajr;

  /// The id marked as chosen in the current tab.
  String get selected {
    final t = tab;
    if (t == null) return s.adhanVoice;
    if (t == Prayer.fajr) return s.voiceFor(Prayer.fajr);
    final own = s.alerts[t.name]?.voice;
    return own != null && s.voiceAvailable(own) ? own : _shared;
  }

  Future<void> _select(String id, {Prayer? target, bool useTab = true}) async {
    Haptics.selectionClick();
    final t = useTab ? tab : target;
    void apply() {
      if (t == null) {
        s.adhanVoice = id;
      } else if (t == Prayer.fajr) {
        s.fajrVoice = id;
        s.alerts[t.name]?.voice = null;
      } else {
        s.alerts[t.name]?.voice = id == _shared ? null : id;
      }
    }

    if (mounted) {
      setState(apply);
    } else {
      apply();
    }
    await s.save();
    try {
      await Notify.rescheduleAll();
    } catch (_) {}
  }

  Future<void> _sameForAll() async {
    Haptics.mediumImpact();
    setState(() {
      for (final p in _others) {
        s.alerts[p.name]?.voice = null;
      }
    });
    await s.save();
    try {
      await Notify.rescheduleAll();
    } catch (_) {}
  }

  Future<void> _play(
    String key,
    Future<audio_players.Source?> Function() src,
  ) async {
    if (playing == key) {
      await player.stop();
      if (mounted) setState(() => playing = null);
      return;
    }
    setState(() => playing = key);
    final so = await src();
    if (so == null || !mounted) {
      if (mounted) setState(() => playing = null);
      return;
    }
    try {
      await player.stop();
      await player.play(so);
    } catch (_) {
      if (mounted) setState(() => playing = null);
    }
  }

  Future<void> _pickFile() async {
    final targetTab = tab;
    final targetFajr = fajrList;
    final files = await FilePicker.pickFiles(type: FileType.audio);
    if (files.isEmpty) return;
    final path = files.first.path;
    if (path == null) return;
    final defaultName = files.first.name.replaceAll(RegExp(r'\.\w+$'), '');
    String? chosenName = defaultName;
    if (mounted) {
      final ctrl = TextEditingController(text: defaultName);
      chosenName = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: Sheet(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  L10n.tr('تسمية الأذان المضاف', 'Name Custom Adhan'),
                  style: SK.t(20, w: FontWeight.w400),
                ),
                const SizedBox(height: 6),
                Text(
                  L10n.tr(
                    'اكتب اسم المؤذن أو الصوت عشان تلاقيه بسهولة',
                    'Enter a name for this muezzin or audio file',
                  ),
                  style: SK.t(12.5, c: SK.text3),
                ),
                const SizedBox(height: 12),
                Glass(
                  radius: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: TextField(
                    controller: ctrl,
                    autofocus: true,
                    style: SK.t(15),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: L10n.tr('اسم المؤذن…', 'Muezzin name…'),
                      hintStyle: SK.t(14, c: SK.text3),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: GlassButton(
                        L10n.tr('إلغاء', 'Cancel'),
                        onTap: () => Navigator.pop(ctx, null),
                        height: 48,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PearlButton(
                        L10n.tr('إضافة وتعيين', 'Add & Select'),
                        onTap: () => Navigator.pop(
                          ctx,
                          ctrl.text.trim().isEmpty
                              ? defaultName
                              : ctrl.text.trim(),
                        ),
                        height: 48,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      ctrl.dispose();
    }
    if (chosenName == null) return;
    final id = 'my_${DateTime.now().millisecondsSinceEpoch}';
    final dest = await localFile(id);
    await File(path).copy(dest.path);
    s.customVoices.add(
      CustomVoice(id, chosenName, dest.path, fajr: targetFajr),
    );
    await _select(id, target: targetTab, useTab: false);
  }

  Future<void> _download(
    RemoteAdhan a, {
    bool selectAfter = true,
    bool autoPlay = false,
  }) async {
    final targetTab = tab;
    if (mounted) setState(() => progress[a.id] = 0.01);
    final f = await AudioCache.ensureCached(
      a.id,
      a.url,
      onProgress: (p) {
        if (mounted) setState(() => progress[a.id] = p);
      },
    );
    progress.remove(a.id);
    if (f == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: SK.plum,
            content: Text(
              L10n.tr(
                'التحميل وقف في النص، شوف النت وجرّب تاني',
                'Download failed, check connection',
              ),
              style: SK.t(13),
            ),
          ),
        );
        setState(() {});
      }
      return;
    }
    s.customVoices.removeWhere((v) => v.id == a.id);
    s.customVoices.add(CustomVoice(a.id, a.title, f.path, fajr: a.fajr));
    if (selectAfter) {
      await _select(a.id, target: targetTab, useTab: false);
    } else {
      await s.save();
      if (mounted) setState(() {});
    }
    if (autoPlay && mounted && playing == a.id) {
      try {
        await player.stop();
        await player.play(audio_players.DeviceFileSource(f.path));
      } catch (_) {}
    }
  }

  /// First-listen auto-download: when the user taps Play on any online adhan for the first time,
  /// it downloads & caches onto the device automatically and plays from local storage!
  Future<void> _listenCatalog(RemoteAdhan a) async {
    if (playing == a.id) {
      await player.stop();
      if (mounted) setState(() => playing = null);
      return;
    }
    if (kIsWeb) {
      // Browser: listen by streaming; downloads to device storage are app-only.
      setState(() => playing = a.id);
      try {
        await player.stop();
        await player.play(audio_players.UrlSource(a.url));
      } catch (_) {
        if (mounted) setState(() => playing = null);
      }
      return;
    }
    final local = await localFile(a.id);
    if (await local.exists() && await local.length() > 256) {
      if (!s.customVoices.any((v) => v.id == a.id)) {
        s.customVoices.add(
          CustomVoice(a.id, a.title, local.path, fajr: a.fajr),
        );
        await s.save();
      }
      await _play(a.id, () async => audio_players.DeviceFileSource(local.path));
      return;
    }
    if (!mounted) return;
    setState(() => playing = a.id);
    // Stream immediately so there is zero delay, AND download & save locally on first listen!
    try {
      await player.stop();
      await player.play(audio_players.UrlSource(a.url));
    } catch (_) {}
    // Do not keep the play action pending for the entire first-listen download.
    unawaited(_download(a, selectAfter: false, autoPlay: false));
  }

  Future<void> _remove(CustomVoice v) async {
    s.customVoices.removeWhere((e) => e.id == v.id);
    s.forgetVoice(v.id);
    try {
      await File(v.path).delete();
    } catch (_) {}
    await s.save();
    try {
      await Notify.rescheduleAll();
    } catch (_) {}
    if (mounted) setState(() {});
  }

  /// Downloaded from the catalog (vs. picked from the phone's files).
  bool _downloaded(CustomVoice v) => !v.id.startsWith('my_');

  Widget _tile({
    required String id,
    required String title,
    required String sub,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    final sel = selected == id;
    // T-74: the check marks the chosen voice
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap ?? () => _select(id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          constraints: const BoxConstraints(minHeight: 62),
          padding: const EdgeInsetsDirectional.fromSTEB(6, 6, 0, 6),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(end: sel ? 1 : 0),
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutBack,
                builder: (_, v, _) => CustomPaint(
                  size: const Size(22, 28),
                  painter: NicheMark(v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: SK.t(
                        15,
                        w: sel ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    if (sub.isNotEmpty)
                      Text(sub, style: SK.t(11.5, c: SK.text3)),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }

  Widget _well(Widget child, {bool on = false}) => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: on
          ? SK.candle.withValues(alpha: 0.14)
          : (SK.isDark ? const Color(0x22F2F5F5) : const Color(0x220E1015)),
      border: Border.all(
        color: on ? SK.candle.withValues(alpha: 0.7) : SK.glassBorder,
      ),
    ),
    child: Center(child: child),
  );

  Widget _rows(List<Widget> rows) => LiquidGlassOptionGroup(children: rows);

  Widget _label(String label, {Widget? trailing}) =>
      ProLabel(label, trailing: trailing);

  Widget _group(String label, List<Widget> rows, {int revealIndex = 0}) =>
      MotionReveal(
        index: revealIndex,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [_label(label), _rows(rows)],
        ),
      );

  IconButton _playBtn(
    String key,
    Future<audio_players.Source?> Function() src,
  ) => IconButton(
    tooltip: playing == key
        ? L10n.tr('إيقاف', 'Stop')
        : L10n.tr('استمع', 'Listen'),
    onPressed: () => _play(key, src),
    icon: _well(
      playing == key
          ? AudioWaveBars(size: 17, color: SK.candle)
          : Ico('play', size: 15, color: SK.candle),
      on: playing == key,
    ),
  );

  // T-37: «لمين الصوت ده؟» — six small niches (all + five prayers) that
  // fill with candle light when chosen, instead of a glass segmented bar.
  Widget _tabBar() {
    final idx = _tabs.indexOf(tab).clamp(0, _tabs.length - 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          L10n.tr('لمين الصوت ده؟', 'Whose voice is this?'),
          style: SK.t(11, c: SK.candle, ls: 0.4),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < _tabs.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == idx,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Haptics.selectionClick();
                      setState(() => tab = _tabs[i]);
                    },
                    child: Column(
                      children: [
                        TweenAnimationBuilder<double>(
                          duration: const Duration(milliseconds: 300),
                          tween: Tween(end: i == idx ? 1 : 0),
                          builder: (_, v, _) => CustomPaint(
                            size: const Size(24, 32),
                            painter: NicheMark(v),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _tabs[i] == null
                              ? L10n.tr('كلهم', 'All')
                              : L10n.prayer(_tabs[i]!),
                          style: SK.t(
                            12,
                            w: i == idx ? FontWeight.w700 : FontWeight.w400,
                            c: i == idx ? SK.pearl : SK.text3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// Filter pills (الكل · أذان الفجر · باقي الصلوات) + sort toggle (الأشهر أولاً / أبجدي أ-ي).
  Widget _filterAndSortBar() {
    final isAlpha = s.muezzinSort == 'alpha';
    Widget pill(_VoiceFilter f, String label) => Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Haptics.selectionClick();
          setState(() => filter = f);
        },
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: SK.t(
                  13,
                  w: filter == f ? FontWeight.w700 : FontWeight.w400,
                  c: filter == f ? SK.pearl : SK.text3,
                ),
              ),
              const SizedBox(height: 4),
              AnimatedScale(
                scale: filter == f ? 1 : 0,
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutBack,
                child: Transform.rotate(
                  angle: 0.785398,
                  child: Container(width: 5, height: 5, color: SK.candle),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              runSpacing: 8,
              children: [
                pill(_VoiceFilter.all, L10n.tr('كل الأصوات', 'Every voice')),
                pill(_VoiceFilter.fajr, L10n.tr('للفجر', 'For Fajr')),
                pill(
                  _VoiceFilter.regular,
                  L10n.tr('لباقي اليوم', 'For the rest'),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            child: GestureDetector(
              onTap: () {
                Haptics.selectionClick();
                setState(() => s.muezzinSort = isAlpha ? 'famous' : 'alpha');
                s.save();
              },
              child: Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Text(
                  isAlpha
                      ? L10n.tr('بالحروف', 'A–Z')
                      : L10n.tr('المشهور الأول', 'Best known'),
                  style: SK
                      .t(12, c: SK.lilacSoft)
                      .copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: SK.lilac.withValues(alpha: 0.5),
                      ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// What this tab controls, in one line, plus a warning if that prayer won't play a full adhan.
  Widget _summary() {
    final t = tab;
    final String line;
    if (t == null) {
      final own = _others.where(s.hasOwnVoice).toList();
      line = own.isEmpty
          ? L10n.tr(
              'صوت واحد بينادي الظهر والعصر والمغرب والعشاء. المس أي صلاة فوق لو عايزها بصوت لوحدها',
              'One voice calls Dhuhr, Asr, Maghrib and Isha. Tap a prayer above to give it its own',
            )
          : L10n.tr(
              'الصوت ده للصلوات اللي مالهاش صوت خاص. ${own.map((p) => prayerNames[p]).join(' و')} ليها صوت خاص',
              'Default voice; ${own.map(L10n.prayer).join(', ')} have custom voices',
            );
    } else {
      line =
          '${L10n.tr('أذان', 'Adhan')} ${L10n.prayer(t)}: ${voiceTitle(s.voiceFor(t))}';
    }
    final a = t == null ? null : s.alerts[t.name];
    final hasOwn = t == null && _others.any(s.hasOwnVoice);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(line, style: SK.t(12.5, c: SK.text2)),
          if (hasOwn)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: _sameForAll,
                child: Text(
                  L10n.tr(
                    'خلّي كل الصلوات بنفس الصوت',
                    'Use one voice for all prayers',
                  ),
                  style: SK.t(12.5, c: SK.lilac),
                ),
              ),
            ),
          if (t != null && a != null && a.mode != 3)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                L10n.tr(
                  'تنبيه ${prayerNames[t]} مضبوط على «${alertModeNames[a.mode]}»، الصوت ده هيشتغل لما تخليه «أذان كامل» من الأذان والتنبيهات',
                  'The ${L10n.prayer(t)} alert is not set to a full adhan; this voice plays once you choose “Full adhan” in Adhan & Alerts',
                ),
                style: SK.t(11.5, c: SK.candle),
              ),
            ),
        ],
      ),
    );
  }

  Widget _search() => Glass(
    radius: 16,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Row(
      children: [
        Ico('search', size: 18, color: SK.text3),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: searchCtrl,
            onChanged: (v) => setState(() => query = v.trim()),
            style: SK.t(15),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: L10n.tr(
                'دوّر على مؤذن أو بلد…',
                'Search muezzin or country…',
              ),
              hintStyle: SK.t(14.5, c: SK.text3),
            ),
          ),
        ),
        if (query.isNotEmpty)
          PressScale(
            label: L10n.tr('مسح البحث', 'Clear search'),
            onTap: () {
              searchCtrl.clear();
              setState(() => query = '');
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Ico('close', size: 16, color: SK.text3),
            ),
          ),
      ],
    ),
  );

  Widget _bundledTile(Voice v) => _tile(
    id: v.id,
    title: v.title,
    sub: [
      properName(v.origin),
      if (v.fajr) L10n.tr('أذان الفجر', 'Fajr'),
    ].where((e) => e.isNotEmpty).join(' · '),
    trailing: _playBtn(
      v.id,
      () async => kIsWeb
          // Web has no bundled raw sounds: stream the same recording from the catalog.
          ? audio_players.UrlSource(webSoundUrl(v.id))
          : (await NativeFiles.rawFile(v.id))
                .let(audio_players.DeviceFileSource.new),
    ),
  );

  Widget _catalogRow(RemoteAdhan a) => _tile(
    id: a.id,
    title: properName(a.title),
    sub: [
      properName(a.origin),
      if (a.fajr) L10n.tr('أذان الفجر', 'Fajr'),
      a.duration,
    ].where((e) => e.isNotEmpty).join(' · '),
    onTap: progress.containsKey(a.id) ? () {} : () => _download(a),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: playing == a.id
              ? L10n.tr('إيقاف', 'Stop')
              : L10n.tr('استمع', 'Listen'),
          onPressed: () => _listenCatalog(a),
          icon: _well(
            Ico(
              playing == a.id ? 'stop' : 'play',
              size: 15,
              color: playing == a.id ? SK.candle : SK.pearl,
            ),
            on: playing == a.id,
          ),
        ),
        if (a.youtubeUrl != null)
          IconButton(
            tooltip: L10n.tr('مشاهدة عينة على يوتيوب', 'Open YouTube sample'),
            onPressed: () => launchUrl(
              Uri.parse(a.youtubeUrl!),
              mode: LaunchMode.externalApplication,
            ),
            icon: Icon(
              Icons.ondemand_video_outlined,
              size: 19,
              color: SK.danger,
            ),
          ),
        progress.containsKey(a.id)
            ? SizedBox(
                width: 40,
                height: 24,
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      value: progress[a.id],
                      strokeWidth: 2.4,
                      color: SK.lilac,
                    ),
                  ),
                ),
              )
            : IconButton(
                tooltip: L10n.tr('نزّل', 'Download'),
                onPressed: () => _download(a),
                icon: _well(Ico('download', size: 15, color: SK.lilac)),
              ),
      ],
    ),
  );

  List<Widget> _bundledSections() {
    final isAlpha = s.muezzinSort == 'alpha';
    final q = _norm(query);
    List<Voice> listFor(bool isFajr) {
      final list = voices
          .where((v) => v.id != 'adhan_short' && v.fajr == isFajr)
          .where(
            (v) =>
                q.isEmpty ||
                _norm('${v.title} ${v.origin} ${properName(v.origin)}')
                    .contains(q),
          )
          .toList();
      if (isAlpha) list.sort((a, b) => a.title.compareTo(b.title));
      return list;
    }

    final fajrVoices = filter == _VoiceFilter.regular
        ? const <Voice>[]
        : listFor(true);
    final regularVoices = filter == _VoiceFilter.fajr
        ? const <Voice>[]
        : listFor(false);
    final sections = fajrList
        ? [
            (
              L10n.tr('جوّه أوبة · للفجر', 'Inside AWBAH · for Fajr'),
              fajrVoices,
            ),
            (
              L10n.tr(
                'جوّه أوبة · لباقي اليوم',
                'Inside AWBAH · for the rest of the day',
              ),
              regularVoices,
            ),
          ]
        : [
            (
              L10n.tr(
                'جوّه أوبة · لباقي اليوم',
                'Inside AWBAH · for the rest of the day',
              ),
              regularVoices,
            ),
            (
              L10n.tr('جوّه أوبة · للفجر', 'Inside AWBAH · for Fajr'),
              fajrVoices,
            ),
          ];

    final out = <Widget>[];
    var idx = 2;
    for (final (title, list) in sections) {
      if (list.isEmpty) continue;
      out.add(
        _group(title, [
          for (final v in list) _bundledTile(v),
        ], revealIndex: idx++),
      );
    }
    return out;
  }

  List<Widget> _catalogSection({
    required bool isFajr,
    required String q,
    required bool isAlpha,
  }) {
    final items = adhanCatalog
        .where(
          (a) => a.fajr == isFajr && !s.customVoices.any((v) => v.id == a.id),
        )
        .where(
          (a) =>
              q.isEmpty ||
              _norm(
                '${a.title} ${a.muezzin} ${a.origin} '
                '${properName(a.title)} ${properName(a.origin)}',
              ).contains(q),
        )
        .toList();
    if (items.isEmpty) return const [];
    if (isAlpha) {
      items.sort((a, b) => properName(a.title).compareTo(properName(b.title)));
    }
    final heading = isFajr
        ? '${L10n.tr('مكتبة أذان الفجر', 'Fajr Adhan Library')} (${uiDigits(items.length)})'
        : '${L10n.tr('مكتبة باقي الصلوات', 'Regular Adhan Library')} (${uiDigits(items.length)})';
    if (isAlpha || isFajr) {
      return [
        _label(heading),
        _rows([for (final a in items) _catalogRow(a)]),
      ];
    }
    final out = <Widget>[_label(heading)];
    for (final g in AdhanGroup.values) {
      final list = items.where((a) => a.group == g).toList();
      if (list.isEmpty) continue;
      final isOpen = q.isNotEmpty || open.contains(g);
      out.add(
        Semantics(
          button: q.isEmpty ? true : null,
          child: InkWell(
            onTap: q.isNotEmpty
                ? null
                : () => setState(
                    () => open.contains(g) ? open.remove(g) : open.add(g),
                  ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${adhanGroupLabel(g)}  (${uiDigits(list.length)})',
                      style: SK.t(12, c: SK.text2),
                    ),
                  ),
                  if (q.isEmpty)
                    AnimatedRotation(
                      turns: isOpen ? -0.25 : 0,
                      duration: const Duration(milliseconds: 250),
                      child: Ico('fwd', size: 14, color: SK.text3),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      if (isOpen) out.add(_rows([for (final a in list) _catalogRow(a)]));
    }
    return out;
  }

  List<Widget> _catalog() {
    final q = _norm(query);
    final isAlpha = s.muezzinSort == 'alpha';
    final muezzins = adhanCatalog.map((a) => a.muezzin).toSet().length;
    final out = <Widget>[
      _label(
        L10n.tr(
          'مؤذنين من كل البلاد · أكتر من ${uiDigits(muezzins ~/ 10 * 10)}',
          'Muezzins from every land · ${(muezzins ~/ 10 * 10)}+',
        ),
      ),
      _search(),
    ];

    final order = switch (filter) {
      _VoiceFilter.fajr => const [true],
      _VoiceFilter.regular => const [false],
      _VoiceFilter.all => fajrList ? const [true, false] : const [false, true],
    };

    var found = 0;
    for (final isFajr in order) {
      final widgets = _catalogSection(isFajr: isFajr, q: q, isAlpha: isAlpha);
      if (widgets.isNotEmpty) {
        found++;
        out.addAll(widgets);
      }
    }
    if (found == 0) {
      out.add(
        Padding(
          padding: const EdgeInsets.all(18),
          child: Text(
            query.isEmpty
                ? L10n.tr(
                    'نزّلت كل الأصوات المتاحة هنا',
                    'All voices here are downloaded',
                  )
                : L10n.tr('مالقيناش «$query»', 'No results for "$query"'),
            textAlign: TextAlign.center,
            style: SK.t(13, c: SK.text3),
          ),
        ),
      );
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final savedCatalogVoices = s.customVoices
        .where(_downloaded)
        .where(
          (v) =>
              filter == _VoiceFilter.all ||
              (filter == _VoiceFilter.fajr ? v.fajr : !v.fajr),
        )
        .toList();
    final catalogOrder = <String, int>{
      for (var i = 0; i < adhanCatalog.length; i++) adhanCatalog[i].id: i,
    };
    savedCatalogVoices.sort(
      (a, b) => (catalogOrder[a.id] ?? 1 << 30).compareTo(
        catalogOrder[b.id] ?? 1 << 30,
      ),
    );
    final localVoices = s.customVoices.where((v) => !_downloaded(v)).toList();
    final t = tab;

    return FeaturePage(
      title: L10n.tr('صوت النداء', 'The call’s voice'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MotionReveal(index: 0, child: _tabBar()),
          _summary(),
          MotionReveal(index: 1, child: _filterAndSortBar()),
          if (t != null && t != Prayer.fajr)
            _group(
              L10n.tr('صوت ${prayerNames[t]}', '${L10n.prayer(t)} Voice'),
              [
                _tile(
                  id: _shared,
                  title: L10n.tr(
                    'نفس صوت الصلوات التانية',
                    'Same as other prayers',
                  ),
                  sub: voiceTitle(s.adhanVoice),
                  trailing: const SizedBox(width: 8),
                ),
              ],
              revealIndex: 1,
            ),
          if (savedCatalogVoices.isNotEmpty)
            _group(L10n.tr('أصوات المكتبة المحفوظة', 'Saved Library Voices'), [
              for (final v in savedCatalogVoices)
                _tile(
                  id: v.id,
                  title: properName(v.title),
                  sub: [
                    L10n.tr(
                      'من مكتبة أوبة · محفوظ على الجهاز',
                      'Awbah library · saved on device',
                    ),
                    if (v.fajr) L10n.tr('أذان الفجر', 'Fajr'),
                  ].join(' · '),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _playBtn(
                        v.id,
                        () async => audio_players.DeviceFileSource(v.path),
                      ),
                      IconButton(
                        tooltip: L10n.tr('حذف التنزيل', 'Remove download'),
                        onPressed: () => _remove(v),
                        icon: Ico('trash', size: 18, color: SK.text3),
                      ),
                    ],
                  ),
                ),
            ], revealIndex: 2),
          // a browser gives no file path to keep, so this waits for the app
          if (!kIsWeb)
            _group(L10n.tr('من عندك', 'Your own'), [
              _tile(
                id: '_pick',
                title: L10n.tr('هات تسجيل من موبايلك', 'Bring a recording'),
                sub: L10n.tr(
                  'حتى صوت مؤذن مسجدك اللي سجّلته',
                  'Even your own mosque\'s muezzin',
                ),
                trailing: Ico('folder', size: 20, color: SK.lilac),
                onTap: _pickFile,
              ),
              for (final v in localVoices)
                _tile(
                  id: v.id,
                  title: properName(v.title),
                  sub: [
                    _downloaded(v)
                        ? L10n.tr('متحمّل', 'Downloaded')
                        : L10n.tr('من موبايلك', 'From device'),
                    if (v.fajr) L10n.tr('أذان الفجر', 'Fajr'),
                  ].join(' · '),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _playBtn(
                        v.id,
                        () async => audio_players.DeviceFileSource(v.path),
                      ),
                      IconButton(
                        tooltip: L10n.tr('امسح', 'Delete'),
                        onPressed: () => _remove(v),
                        icon: Ico('trash', size: 18, color: SK.text3),
                      ),
                    ],
                  ),
                ),
            ], revealIndex: 2),
          ..._bundledSections(),
          ..._catalog(),
          const SizedBox(height: 16),
          PearlButton(
            t == null
                ? L10n.tr(
                    'اسمع الصوت ده كنداء بعد دقيقة',
                    'Hear this voice as a call in 1 min',
                  )
                : L10n.tr(
                    'جرّب أذان ${prayerNames[t]} بعد دقيقة',
                    'Test ${L10n.prayer(t)} Adhan in 1 Min',
                  ),
            onTap: () async {
              await Notify.testInOneMinute(
                voice: t == null ? null : s.voiceFor(t),
                prayer: t,
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: SK.plum,
                  content: Text(
                    L10n.tr(
                      'اقفل الشاشة وادّيها دقيقة',
                      'Lock your screen and wait 1 minute',
                    ),
                    style: SK.t(13),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

extension _Let<T> on T? {
  R? let<R>(R Function(T) f) => this == null ? null : f(this as T);
}
