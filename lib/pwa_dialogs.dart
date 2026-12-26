part of 'main.dart';

class _InstallDialog extends StatefulWidget {
  const _InstallDialog();
  @override
  State<_InstallDialog> createState() => _InstallDialogState();
}

class _InstallDialogState extends State<_InstallDialog> {
  bool busy = false;
  bool pending = false;
  Timer? confirmationTimeout;

  @override
  void dispose() {
    confirmationTimeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = _appStrings(context);
    final mode = pwaInstallMode();
    final steps = switch (busy || pending ? 'prompt' : mode) {
      'chrome-ios' || 'ios' => [
        mode == 'chrome-ios' ? s.pwaChromeIos : s.pwaIos,
        s.pwaAdd,
        s.pwaConfirm,
      ],
      'android' => [s.pwaAndroid],
      'mac' => [s.pwaMac],
      'prompt' => <String>[],
      'installed' => [s.pwaInstalled],
      _ => [s.pwaDesktop],
    };
    return AlertDialog(
      scrollable: true,
      icon: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset('assets/readcon_logo.webp', width: 56, height: 56),
        ),
      ),
      title: Text(s.pwaInstall),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (busy || pending) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 16),
              Text(pending ? s.pwaPending : s.pwaInstalling),
            ] else
              Text(s.pwaIntro),
            for (final (index, step) in steps.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 13,
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(step)),
                    if (index == 0 && steps.length > 1)
                      const Icon(Icons.ios_share),
                  ],
                ),
              ),
            if (mode == 'chrome-ios')
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  s.pwaIosFallback,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(mode == 'prompt' ? s.pwaLater : s.close),
        ),
        if (!busy && mode != 'prompt' && mode != 'installed')
          FilledButton(onPressed: finishPwaInstall, child: Text(s.pwaAdded)),
        if (mode == 'prompt')
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    setState(() => busy = true);
                    final accepted = await installPwa();
                    if (!context.mounted) return;
                    if (accepted && pwaInstallMode() == 'installed') {
                      Navigator.pop(context);
                      return;
                    }
                    if (accepted) {
                      confirmationTimeout = Timer(const Duration(seconds: 15), () {
                        setState(() => pending = false);
                      });
                    }
                    setState(() {
                      busy = false;
                      pending = accepted;
                    });
                  },
            child: Text(s.pwaInstall),
          ),
      ],
    );
  }
}

class PwaUpdateDialog extends StatefulWidget {
  const PwaUpdateDialog({
    super.key,
    required this.onReady,
    this.check = checkForPwaUpdate,
    this.progress = pwaUpdateProgress,
    this.activate = activatePwaUpdate,
  });
  final VoidCallback onReady;
  final Future<String> Function() check;
  final String Function() progress;
  final Future<bool> Function() activate;
  @override
  State<PwaUpdateDialog> createState() => _PwaUpdateDialogState();
}

class _PwaUpdateDialogState extends State<PwaUpdateDialog> {
  String status = 'checking';
  int done = 0, total = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _finish(String result) {
    _timer?.cancel();
    if (!mounted) return;
    setState(() => status = result);
    if (result == 'available') widget.onReady();
  }

  Future<void> _check() async {
    setState(() {
      status = 'checking';
      done = total = 0;
    });
    try {
      final result = await widget.check().timeout(const Duration(seconds: 30));
      if (!mounted) return;
      if (result != 'downloading') {
        _finish(result);
        return;
      }
      setState(() => status = 'downloading');
      final elapsed = Stopwatch()..start();
      _timer = Timer.periodic(const Duration(milliseconds: 350), (timer) {
        try {
          final value = widget.progress();
          if (value == 'available' || value == 'current' || value == 'error') {
            _finish(value);
            return;
          }
          final pair = value.split('/');
          final count = int.parse(pair.first);
          if (count != done) elapsed.reset();
          if (elapsed.elapsed > const Duration(minutes: 2)) {
            _finish('error');
            return;
          }
          setState(() {
            done = count;
            total = int.parse(pair.last);
          });
        } catch (_) {
          _finish('error');
        }
      });
    } catch (_) {
      _finish('error');
    }
  }

  Future<void> _activate() async {
    setState(() => status = 'activating');
    try {
      if (!await widget.activate().timeout(const Duration(seconds: 10))) {
        _finish('error');
      } else if (mounted) {
        _timer = Timer(const Duration(seconds: 20), () => _finish('error'));
      }
    } catch (_) {
      _finish('error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _appStrings(context);
    final ready = status == 'available';
    final success = ready || status == 'current';
    final error = status == 'error' || status == 'unavailable';
    final determinate = status == 'downloading' && total > 0;
    final label = switch (status) {
      'checking' => s.checkingUpdates,
      'downloading' => s.pwaDownload,
      'available' => s.updateReady,
      'current' => s.alreadyUpToDate,
      'activating' => s.pwaActivating,
      _ => s.updateCheckFailed,
    };
    return AlertDialog(
      scrollable: true,
      icon: Icon(
        error
            ? Icons.error_outline
            : success
            ? Icons.check_circle_outline
            : Icons.system_update_alt,
        size: 34,
      ),
      title: Text(s.pwaTitle),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(label, textAlign: TextAlign.center),
            ),
            if (!error) ...[
              const SizedBox(height: 18),
              LinearProgressIndicator(
                minHeight: 7,
                borderRadius: BorderRadius.circular(6),
                value: success
                    ? 1.0
                    : determinate
                    ? done / total
                    : null,
              ),
              if (determinate)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    '$done / $total ${s.pwaFiles} · ${(100 * done / total).floor()}%',
                  ),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(ready ? s.pwaLater : s.close),
        ),
        if (ready) FilledButton(onPressed: _activate, child: Text(s.updateNow)),
        if (error) FilledButton(onPressed: _check, child: Text(s.pwaRetry)),
      ],
    );
  }
}
