import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'adaptive.dart';
import 'api.dart';
import 'l10n/l.dart';
import 'look.dart';
import 'settings.dart';

/// The one-time setup, one step at a time: the step to do now is open and has its
/// instructions and its button, the steps before it are ticked, the ones after it wait.
class SetupPage extends StatefulWidget {
  const SetupPage({super.key, required this.model});
  final AppModel model;

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  final code = TextEditingController();
  final port = TextEditingController();
  bool typeHere = false;

  /// The answer to "What does this change on my phone?" is shown only when asked for.
  bool showChanges = false;

  /// The user's word that Wireless debugging is on, for a phone that hides the switch from apps.
  bool debuggingConfirmed = false;

  final scroll = ScrollController();
  final currentKey = GlobalKey();
  SetupStep? shownStep;

  /// When a step is done the page moves to the next one by itself: the step that has just
  /// opened is brought into view, and the end of the setup is shown from its top.
  void follow(SetupStep now) {
    if (shownStep == now) return;
    final first = shownStep == null;
    shownStep = now;
    if (first) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scroll.hasClients) return;
      final card = currentKey.currentContext;
      // Recording has just started to work, or everything is done: that news is at the top.
      if (now == SetupStep.keep || now == SetupStep.done || card == null) {
        scroll.jumpTo(0);
      } else {
        Scrollable.ensureVisible(card, alignment: 0.1, duration: const Duration(milliseconds: 250));
      }
    });
  }

  @override
  void dispose() {
    scroll.dispose();
    Api.pairStop();
    code.dispose();
    port.dispose();
    super.dispose();
  }

  void submit(int foundPort) {
    final p = int.tryParse(port.text.trim()) ?? 0;
    Api.pairSubmit(code.text, foundPort > 0 ? 0 : p);
    FocusScope.of(context).unfocus();
  }

  Future<void> remember(String key, [bool value = true]) async {
    await Api.setPref(key, value);
    await widget.model.refresh();
  }

  /// Transcripts on, and the one download they need.
  Future<void> getSpeech() async {
    await Api.setPref('text', true);
    await Api.speechStart();
    await widget.model.refresh();
  }

  /// Notes on, and the download of the second model.
  Future<void> getNotes() async {
    await Api.setPref('notes', true);
    await Api.notesStart();
    await widget.model.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final look = Look.of(context);
    final l = L.of(context);
    return ListenableBuilder(
      listenable: widget.model,
      builder: (context, _) {
        final h = widget.model.health;
        if (h == null) {
          return Scaffold(
            appBar: PageBar(title: Text(l.setupTitle)),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final link = h.link;
        final debugging = link['wirelessDebugging'];
        final canToggle = link['canToggle'] == true;
        final starting = link['starting'] == true;
        final startError = link['startError'] as String? ?? '';
        final pairing = h.pairing;
        final active = pairing['active'] == true;
        final busy = pairing['busy'] == true;
        final foundPort = (pairing['port'] as num?)?.toInt() ?? -1;
        final pairError = pairing['error'] as String? ?? '';
        // Recordings that are already there prove the same thing as a test call.
        final tested = h.tested || widget.model.recordings.isNotEmpty;
        final now = setupStep(h, debuggingConfirmed: debuggingConfirmed, tested: tested);
        final done = now == SetupStep.done;
        // From the step after the test call on, calls are being recorded.
        final working = now.index >= SetupStep.keep.index;
        final honor = h.maker == 'honor' || h.maker == 'huawei';
        final speech = h.speech;
        final speechMb = megabytes((speech['total'] as num?) ?? 0);
        follow(now);

        // [doneNote] and [waitNote] are the one line under a step that is not the open one.
        // A step the user left for later is not ticked, and [reopen] brings it back.
        String? label(SetupStep s) {
          if (ownSteps.contains(s)) return l.stepOf(ownSteps.indexOf(s) + 1, ownSteps.length);
          if (s != SetupStep.start) return l.stepOptional;
          // Not true any more when it failed and waits for the user.
          return startError.isEmpty || starting ? l.stepAuto : null;
        }

        Widget step(SetupStep s, String title, List<Widget> body, {String? doneNote, String? waitNote, bool skipped = false, VoidCallback? reopen}) =>
            _StepCard(
              key: now == s ? currentKey : null,
              number: ownSteps.contains(s) ? ownSteps.indexOf(s) + 1 : null,
              icon: s == SetupStep.start ? Icons.autorenew_rounded : Icons.add_rounded,
              title: title,
              state: now.index > s.index ? (skipped ? _StepState.skipped : _StepState.done) : (now == s ? _StepState.current : _StepState.waiting),
              label: now == s ? label(s) : null,
              note: now.index > s.index ? doneNote : (now == s ? null : waitNote),
              reopen: now.index > s.index && skipped ? reopen : null,
              children: body,
            );

        // The quiet way past a step: a link, never a button.
        Widget skip(String text, VoidCallback onPressed) => QuietLink(text, onPressed: onPressed);

        // While the page still asks for notifications, that is the one filled button on it.
        final asking = h.perms['notifications'] != true && !active;
        Widget go(IconData? icon, String text, VoidCallback onPressed) {
          final mark = icon == null ? null : Icon(icon, size: 18);
          return asking
              ? OutlinedButton.icon(onPressed: onPressed, icon: mark, label: Text(text))
              : FilledButton.icon(onPressed: onPressed, icon: mark, label: Text(text));
        }

        final steps = <Widget>[
          step(SetupStep.developer, l.s1Title, [
            _Line(n: '1', text: l.s1a),
            _Line(n: '2', text: l.s1b),
            _Line(n: '3', text: l.s1c),
            _Note(l.s1Hint),
            const SizedBox(height: 12),
            go(Icons.open_in_new_rounded, l.s1Button, () => Api.fix('aboutPhone')),
          ]),
          step(SetupStep.wifi, l.s2Title, [
            Text(l.s2Text, style: tt.bodyMedium),
            const SizedBox(height: 12),
            go(Icons.wifi_rounded, l.s2Button, () => Api.fix('wifi')),
          ]),
          step(SetupStep.debugging, l.s3Title, [
            if (debugging == false && canToggle) ...[
              // After a first setup the app may flip the switch itself.
              Text(l.s3CanToggle, style: tt.bodyMedium),
              const SizedBox(height: 12),
              go(null, l.turnOn, () => Api.fix('wirelessDebugging')),
            ] else ...[
              _Line(n: '1', text: l.s3a),
              _Line(n: '2', text: l.s3b),
              _Line(n: '3', text: l.s3c),
              _Line(n: '4', text: l.s1c),
              if (debugging == null) _Note(l.s3Unknown),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  go(Icons.open_in_new_rounded, l.s3Button, () => Api.fix('wirelessDebugging')),
                  if (debugging == null) OutlinedButton(onPressed: () => setState(() => debuggingConfirmed = true), child: Text(l.s3Confirm)),
                ],
              ),
            ],
          ]),
          step(SetupStep.pair, l.s4Title, [
            if (!active) ...[
              Text(l.s4Text, style: tt.bodyMedium),
              if (pairError.isNotEmpty) ...[
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  child: Text(pairError, style: tt.bodySmall?.copyWith(color: scheme.error)),
                ),
              ],
              const SizedBox(height: 12),
              go(null, l.s4Button, Api.pairStart),
            ] else ...[
              _Line(n: '1', text: l.s4a),
              _Line(n: '2', text: l.s4b),
              _Line(n: '3', text: l.s4c),
              _Line(n: '4', text: l.s4d),
              _Note(l.namesDiffer),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (busy || foundPort <= 0)
                    const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  else
                    Icon(Icons.check_circle_rounded, size: 18, color: Look.of(context).ok),
                  const SizedBox(width: 10),
                  Expanded(
                    // Said aloud by a screen reader when it changes: the user is in another app
                    // most of this step and comes back to see how far it got.
                    child: Semantics(liveRegion: true, child: Text(busy ? l.pairBusy : (foundPort > 0 ? l.pairFound : l.pairWaiting), style: tt.labelLarge)),
                  ),
                ],
              ),
              if (h.perms['notifications'] != true) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(l.notifOff, style: tt.bodySmall?.copyWith(color: scheme.error)),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(onPressed: () => Api.fix('notifications'), child: Text(l.allow)),
                  ],
                ),
              ],
              if (pairError.isNotEmpty) ...[
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  child: Text(pairError, style: tt.bodySmall?.copyWith(color: scheme.error)),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton.icon(onPressed: () => Api.fix('developerOptions'), icon: const Icon(Icons.open_in_new_rounded, size: 18), label: Text(l.s3Button)),
              const SizedBox(height: 4),
              // On a line of its own, right above the fields that it opens and closes.
              QuietLink(typeHere ? l.typeHide : l.typeHere, onPressed: () => setState(() => typeHere = !typeHere)),
              if (typeHere) ...[
                Text(l.typeHereHint, style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: code,
                        onChanged: (_) => setState(() {}),
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                        decoration: InputDecoration(labelText: l.pairingCode, border: const OutlineInputBorder()),
                      ),
                    ),
                    if (foundPort <= 0) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: port,
                          onChanged: (_) => setState(() {}),
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
                          decoration: InputDecoration(
                            labelText: l.port,
                            helperText: l.portHelp,
                            // Two lines: in Russian the hint does not fit the narrow field in one.
                            helperMaxLines: 2,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                // Not before there is something to send: six digits, and the port when it was not found.
                FilledButton.tonal(
                  onPressed: busy || code.text.length < 6 || (foundPort <= 0 && port.text.isEmpty) ? null : () => submit(foundPort),
                  child: Text(l.pair),
                ),
              ],
            ],
          ], doneNote: l.s4Done),
          step(
            SetupStep.start,
            l.s5Title,
            [
              if (starting || startError.isEmpty)
                Row(
                  children: [
                    const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(l.starting, style: tt.bodyMedium)),
                  ],
                )
              else ...[
                Semantics(
                  liveRegion: true,
                  child: Text(startError, style: tt.bodyMedium?.copyWith(color: scheme.error)),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    // The button that removes the cause comes first; trying again is the second choice.
                    if (h.kind == 'wifi')
                      FilledButton.icon(onPressed: () => Api.fix('wifi'), icon: const Icon(Icons.wifi_rounded, size: 18), label: Text(l.s2Button))
                    else if (h.kind == 'debugging')
                      FilledButton(onPressed: () => Api.fix('wirelessDebugging'), child: Text(l.actionDebugging)),
                    if (h.kind == 'wifi' || h.kind == 'debugging')
                      OutlinedButton(onPressed: () => Api.linkStart(), child: Text(l.s5Button))
                    else
                      FilledButton(onPressed: () => Api.linkStart(), child: Text(l.s5Button)),
                  ],
                ),
              ],
            ],
            doneNote: l.s5Done,
            waitNote: l.s5Waits,
          ),
          step(
            SetupStep.test,
            l.nextTestTitle,
            [
              Text(l.nextTestText, style: tt.bodyMedium),
              const SizedBox(height: 12),
              Row(
                children: [
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l.s6Waiting, style: tt.labelLarge)),
                ],
              ),
              const SizedBox(height: 4),
              skip(l.s6Skip, () => remember('testSkipped')),
            ],
            doneNote: link['callOk'] == true || widget.model.recordings.isNotEmpty ? l.s6Done : l.s6Skipped,
            waitNote: l.s6Waits,
          ),
          step(
            SetupStep.keep,
            l.nextKeepTitle,
            [
              Text(switch (h.maker) {
                'honor' || 'huawei' => l.keepHonor,
                'xiaomi' || 'redmi' || 'poco' => l.keepXiaomi,
                'samsung' => l.keepSamsung,
                _ => l.keepOther,
              }, style: tt.bodyMedium),
              const SizedBox(height: 8),
              _Note(l.s7Why),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => Api.fix(honor ? 'autoLaunch' : 'appSettings'),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: Text(honor ? l.openAppLaunch : l.openAppSettings),
                  ),
                  OutlinedButton(onPressed: () => remember('keepDone'), child: Text(l.keepDone)),
                ],
              ),
              skip(l.s7Skip, () => remember('keepSkipped')),
            ],
            doneNote: h.prefs['keepDone'] == true ? l.s7Done : l.s7Skipped,
            waitNote: l.s7Waits,
            skipped: h.prefs['keepDone'] != true,
            reopen: () => remember('keepSkipped', false),
          ),
          step(
            SetupStep.text,
            l.s8Title,
            [
              Text(l.s8Text, style: tt.bodyMedium),
              const SizedBox(height: 12),
              _Point(icon: Icons.download_rounded, text: l.s8What(speechMb)),
              if (h.speechName.isNotEmpty) _Point(icon: Icons.memory_rounded, text: l.s8Model(h.speechName)),
              _Point(icon: Icons.money_off_rounded, text: l.s8Free),
              _Point(icon: Icons.lock_outline_rounded, text: l.s8Private),
              _Point(icon: Icons.tune_rounded, text: l.s8Optional),
              _Note(l.s8Languages),
              const SizedBox(height: 12),
              _Download(
                model: speech,
                noSpace: l.speechFailedSpace,
                onStart: getSpeech,
                onCancel: Api.speechCancel,
                later: skip(l.s8Skip, () => remember('textSkipped')),
              ),
            ],
            doneNote: h.speechReady ? l.s8Done : l.s8Skipped,
            waitNote: l.s8Waits,
            skipped: !h.speechReady,
            reopen: () => remember('textSkipped', false),
          ),
          step(
            SetupStep.notes,
            l.s9Title,
            [
              Text(l.s9Text, style: tt.bodyMedium),
              const SizedBox(height: 12),
              _Point(icon: Icons.download_rounded, text: l.s9What(megabytes((h.notesModel['total'] as num?) ?? 0))),
              if (h.notesName.isNotEmpty) _Point(icon: Icons.memory_rounded, text: l.s8Model(h.notesName)),
              _Point(icon: Icons.money_off_rounded, text: l.s8Free),
              _Point(icon: Icons.lock_outline_rounded, text: l.s8Private),
              _Point(icon: Icons.tune_rounded, text: l.s8Optional),
              _Note(l.s9Mistakes),
              const SizedBox(height: 12),
              _Download(
                model: h.notesModel,
                noSpace: l.notesFailedSpace,
                onStart: getNotes,
                onCancel: Api.notesCancel,
                later: skip(l.s8Skip, () => remember('notesSkipped')),
              ),
            ],
            doneNote: h.notesReady ? l.s9Done : (h.notes['unsupported'] == true ? l.notesUnsupported : l.s9Skipped),
            waitNote: l.s9Waits,
            skipped: !h.notesReady,
            // Without transcripts there is nothing to write notes from: that step comes first.
            reopen: h.notes['unsupported'] == true || !h.speechReady ? null : () => remember('notesSkipped', false),
          ),
        ];

        Widget heading(String text) => Heading(text, padding: const EdgeInsets.fromLTRB(8, 20, 8, 8));

        return Scaffold(
          appBar: PageBar(
            title: Text(l.setupTitle),
            actions: [
              IconButton(tooltip: l.language, icon: const Icon(Icons.translate_rounded), onPressed: () => showLanguagePicker(context, widget.model)),
              const SizedBox(width: 4),
            ],
          ),
          body: PageBody(
            child: ListView(
              controller: scroll,
              padding: EdgeInsets.fromLTRB(12, 4, 12, 32 + MediaQuery.paddingOf(context).bottom),
              children: [
                if (working) ...[
                  // The end of the hardest thing this app asks for: say that it worked, first and large.
                  Material(
                    color: look.ok,
                    borderRadius: BorderRadius.circular(panelRadius),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Mark(size: 44, color: look.on, on: look.ok, child: const Icon(Icons.check_rounded, size: 26)),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l.doneTitle, style: tt.headlineSmall?.copyWith(color: look.on)),
                                const SizedBox(height: 6),
                                Text('${l.doneText} ${l.setupIntroDone}', style: tt.bodyMedium?.copyWith(color: look.on)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!done) ...[
                    // Recording works; what is left makes it last. The way out is a quiet link,
                    // so that nobody leaves by accident with a step half done.
                    heading(l.moreSteps),
                    steps[SetupStep.keep.index],
                    steps[SetupStep.text.index],
                    steps[SetupStep.notes.index],
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: QuietLink(l.setupLater, onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst)),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rowRadius)),
                      ),
                      onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                      child: Text(l.toRecordings),
                    ),
                  ],
                  heading(l.stepsDone),
                  ...(done ? steps : steps.take(SetupStep.keep.index)),
                ] else ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // First what the user gets and what it takes, then the reason for it.
                        Text(l.setupLead, style: tt.titleMedium),
                        const SizedBox(height: 6),
                        Text(l.setupIntro, style: tt.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => setState(() => showChanges = !showChanges),
                      icon: Icon(showChanges ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 20),
                      label: Text(l.whatChanges),
                    ),
                  ),
                  if (showChanges)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                      child: Text(l.whatChangesText, style: tt.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                    ),
                  const SizedBox(height: 6),
                  // Asked first: with notifications on, the next thing to tap follows the user into the phone's settings.
                  if (asking)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(cardRadius),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.notifications_active_outlined, size: 24, color: scheme.onSecondaryContainer),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(l.notifTitle, style: tt.titleMedium?.copyWith(color: scheme.onSecondaryContainer)),
                                    const SizedBox(height: 4),
                                    Text(l.notifText, style: tt.bodyMedium?.copyWith(color: scheme.onSecondaryContainer)),
                                    const SizedBox(height: 10),
                                    FilledButton(onPressed: () => Api.fix('notifications'), child: Text(l.allow)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ...steps,
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 20, 8, 0),
                  child: Text(l.legalNote, style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

enum _StepState { done, skipped, current, waiting }

class _StepCard extends StatelessWidget {
  const _StepCard({
    super.key,
    required this.number,
    required this.icon,
    required this.title,
    required this.state,
    required this.children,
    this.label,
    this.note,
    this.reopen,
  });

  /// Null for a step that is not counted; [icon] stands in its place.
  final int? number;
  final IconData icon;
  final String title;
  final _StepState state;

  /// "Step 2 of 6", shown on the step to do now.
  final String? label;

  /// One line under the title of a step that is not open.
  final String? note;

  /// For a step that was left for later: opens it again.
  final VoidCallback? reopen;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final look = Look.of(context);
    final current = state == _StepState.current;
    final skipped = state == _StepState.skipped;
    final waiting = state == _StepState.waiting;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        // The step to do now is the one card with an outline; the others lie flat.
        color: current ? scheme.surfaceContainerLow : scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: current ? BorderSide(color: scheme.onSurface, width: 2) : BorderSide.none,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, current ? 16 : 12, 16, current ? 18 : 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (state == _StepState.done)
                    Mark(
                      size: 28,
                      color: look.ok,
                      on: look.on,
                      child: Icon(Icons.check_rounded, size: 19, semanticLabel: L.of(context).semDone),
                    )
                  else
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: current ? scheme.primary : Colors.transparent,
                        border: current ? null : Border.all(color: scheme.outline, width: 1.5),
                      ),
                      // A step left for later is neither ticked nor numbered: a plain dash.
                      child: skipped
                          ? Icon(Icons.remove_rounded, size: 18, color: scheme.onSurfaceVariant, semanticLabel: L.of(context).semSkipped)
                          : number == null
                          ? Icon(icon, size: 18, color: current ? scheme.onPrimary : scheme.onSurfaceVariant)
                          : Text('$number', style: tt.labelLarge?.copyWith(color: current ? scheme.onPrimary : scheme.onSurfaceVariant)),
                    ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (label != null) Text(label!, style: tt.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
                        Text(
                          title,
                          // The open step is told apart by its weight, its label and its open card.
                          style: tt.titleMedium?.copyWith(
                            fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                            color: waiting ? scheme.onSurfaceVariant : scheme.onSurface,
                          ),
                        ),
                        if (note != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(note!, style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (current) ...[
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
                ),
              ],
              if (reopen != null)
                Padding(
                  padding: const EdgeInsets.only(left: 42),
                  child: QuietLink(L.of(context).stepReopen, onPressed: reopen),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One numbered instruction.
class _Line extends StatelessWidget {
  const _Line({required this.n, required this.text});
  final String n, text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 22,
            child: Text('$n.', style: tt.labelLarge?.copyWith(color: scheme.onSurface)),
          ),
          Expanded(child: Text(text, style: tt.bodyMedium)),
        ],
      ),
    );
  }
}

/// A side remark under the instructions: what differs on some phones.
class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 22,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(Icons.info_outline_rounded, size: 15, color: scheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(text, style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}

/// One of the short facts of the transcripts step: what it costs, where the text goes.
class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 18, color: scheme.onSurface),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: tt.bodyMedium)),
        ],
      ),
    );
  }
}

/// The end of a step that offers a model: the button with the size, or how far the download is.
class _Download extends StatelessWidget {
  const _Download({required this.model, required this.noSpace, required this.onStart, required this.onCancel, required this.later});
  final Map<String, dynamic> model;
  final String noSpace;
  final VoidCallback onStart, onCancel;

  /// The quiet way past the step.
  final Widget later;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final tt = Theme.of(context).textTheme;
    final state = model['state'] as String? ?? 'missing';
    final total = (model['total'] as num?) ?? 0;
    final done = (model['done'] as num?) ?? 0;
    final checking = state == 'checking';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: checking || state == 'downloading'
          ? [
              Semantics(
                liveRegion: true,
                child: Text(checking ? l.speechChecking : l.speechDownloading(megabytes(done), megabytes(total)), style: tt.labelLarge),
              ),
              const SizedBox(height: 8),
              ThinProgress(value: !checking && total > 0 ? done / total : null, height: 6),
              const SizedBox(height: 8),
              if (!checking) OutlinedButton(onPressed: onCancel, child: Text(l.cancel)),
            ]
          : [
              if (state == 'failed')
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(switch (model['why']) {
                    'space' => noSpace,
                    'damaged' => l.speechFailedDamaged,
                    _ => l.speechFailedNetwork,
                  }, style: tt.bodySmall?.copyWith(color: Theme.of(context).colorScheme.error)),
                ),
              FilledButton.icon(onPressed: onStart, icon: const Icon(Icons.download_rounded, size: 18), label: Text(l.s8Button(megabytes(total)))),
              later,
            ],
    );
  }
}
