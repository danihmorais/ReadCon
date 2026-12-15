part of 'main.dart';

extension _ReaderAudioTools on _ReaderPageState {
  Future<void> _openAudioNotes() async {
    final page = _currentInkPage(MediaQuery.sizeOf(context));
    _audioSheetOpen = true;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          _audioSheetStateSetter = setSheetState;
          final notes = widget.book.audioNotes
              .where((note) => note.page == page)
              .toList();
          return SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(sheetContext).height * .55,
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      'Notas de áudio · página ${page + (widget.book.ext == 'pdf' ? 0 : 1)}',
                    ),
                    subtitle: const Text(
                      'Sincronizadas pelo Google Drive nos seus dispositivos.',
                    ),
                  ),
                  Expanded(
                    child: notes.isEmpty
                        ? const Center(
                            child: Text('Nenhuma nota de áudio nesta página.'),
                          )
                        : ListView(
                            children: notes
                                .map(
                                  (note) => ListTile(
                                    leading: const Icon(Icons.headphones),
                                    title: Text(note.name),
                                    subtitle: Text(
                                      '${(note.durationMs / 1000).round()} s',
                                    ),
                                    trailing: Wrap(
                                      children: [
                                        IconButton(
                                          tooltip: 'Reproduzir',
                                          onPressed: () =>
                                              unawaited(_playAudioNote(note)),
                                          icon: const Icon(Icons.play_arrow),
                                        ),
                                        IconButton(
                                          tooltip: 'Excluir nota de áudio',
                                          onPressed: () =>
                                              unawaited(_deleteAudioNote(note)),
                                          icon: const Icon(
                                            Icons.delete_outline,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _isRecordingAudio
                                ? () => unawaited(_stopAudioRecording())
                                : () => unawaited(_startAudioRecording(page)),
                            icon: Icon(
                              _isRecordingAudio ? Icons.stop : Icons.mic,
                            ),
                            label: Text(
                              _isRecordingAudio
                                  ? 'Parar e salvar'
                                  : 'Gravar nota',
                            ),
                          ),
                        ),
                        if (_isRecordingAudio) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Cancelar gravação',
                            onPressed: () => unawaited(_cancelAudioRecording()),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    _audioSheetOpen = false;
    _audioSheetStateSetter = null;
    if (_isRecordingAudio) await _cancelAudioRecording();
  }

  void _refreshAudioSheet() {
    if (_audioSheetOpen) _audioSheetStateSetter?.call(() {});
  }

  Future<void> _startAudioRecording(int page) async {
    try {
      final recorder = _audioRecorder ??= AudioRecorder();
      if (!await recorder.hasPermission()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('A permissão de microfone não foi concedida.'),
            ),
          );
        }
        return;
      }
      final path =
          '${Directory.systemTemp.path}${Platform.pathSeparator}readcon-${DateTime.now().microsecondsSinceEpoch}.m4a';
      _audioRecordingPath = path;
      await recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 64000,
          sampleRate: 22050,
          numChannels: 1,
        ),
        path: path,
      );
      _audioRecordingPath = path;
      _audioRecordingPage = page;
      _audioRecordingStartedAt = DateTime.now();
      if (mounted) _setReaderState(() => _isRecordingAudio = true);
      _refreshAudioSheet();
      _audioRecordingLimit = Timer(
        const Duration(seconds: 90),
        () => unawaited(_stopAudioRecording()),
      );
    } catch (error) {
      await _discardAudioRecording();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível iniciar a gravação: $error'),
          ),
        );
      }
    }
  }

  Future<void> _stopAudioRecording() async {
    if (!_isRecordingAudio) return;
    _audioRecordingLimit?.cancel();
    final recorder = _audioRecorder;
    if (recorder == null) return;
    String? stoppedPath;
    String? filePath;
    try {
      stoppedPath = await recorder.stop();
      filePath = stoppedPath ?? _audioRecordingPath;
      final page = _audioRecordingPage;
      final startedAt = _audioRecordingStartedAt;
      _audioRecordingPath = null;
      _audioRecordingPage = null;
      _audioRecordingStartedAt = null;
      if (mounted) _setReaderState(() => _isRecordingAudio = false);
      _audioSheetStateSetter?.call(() {});
      if (filePath == null || page == null || startedAt == null) {
        throw const FormatException(
          'A gravação não produziu um arquivo de áudio.',
        );
      }
      final file = File(filePath);
      if (!await file.exists()) {
        throw const FormatException(
          'O arquivo da gravação não foi encontrado.',
        );
      }
      final audioBytes = await file.readAsBytes();
      if (audioBytes.isEmpty || audioBytes.length > 6 * 1024 * 1024) {
        throw const FormatException(
          'A gravação está vazia ou excede o limite de 6 MB.',
        );
      }
      final note = BookAudioNote(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        page: page,
        data: base64Encode(audioBytes),
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        name: 'Nota de áudio ${widget.book.audioNotes.length + 1}',
      );
      widget.book.audioNotes.add(note);
      try {
        await widget.onSave();
      } catch (_) {
        widget.book.audioNotes.remove(note);
        rethrow;
      }
      if (mounted) {
        _setReaderState(() {});
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Nota de áudio salva.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível salvar a gravação: $error')),
        );
      }
    } finally {
      final path = stoppedPath ?? _audioRecordingPath;
      _audioRecordingPath = null;
      _audioRecordingPage = null;
      _audioRecordingStartedAt = null;
      if (mounted) _setReaderState(() => _isRecordingAudio = false);
      _refreshAudioSheet();
      final cleanupPath = filePath ?? path;
      if (cleanupPath != null) {
        try {
          final file = File(cleanupPath);
          if (await file.exists()) await file.delete();
        } catch (error) {
          debugPrint('Could not delete saved audio temporary file: $error');
        }
      }
    }
  }

  Future<void> _cancelAudioRecording() async {
    await _discardAudioRecording();
    if (mounted) _setReaderState(() {});
    _refreshAudioSheet();
  }

  Future<void> _discardAudioRecording() async {
    _audioRecordingLimit?.cancel();
    var path = _audioRecordingPath;
    try {
      final recorder = _audioRecorder;
      if ((_isRecordingAudio || path != null) && recorder != null) {
        path = await recorder.stop() ?? path;
      }
    } catch (error) {
      debugPrint('Could not stop discarded audio recording: $error');
    }
    _isRecordingAudio = false;
    _audioRecordingPath = null;
    _audioRecordingPage = null;
    _audioRecordingStartedAt = null;
    if (path != null) {
      try {
        final file = File(path);
        if (await file.exists()) await file.delete();
      } catch (error) {
        debugPrint('Could not delete discarded audio recording: $error');
      }
    }
  }

  Future<void> _playAudioNote(BookAudioNote note) async {
    try {
      final player = _audioPlayer ??= AudioPlayer();
      await player.stop();
      await player.play(
        BytesSource(base64Decode(note.data), mimeType: 'audio/mp4'),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível reproduzir o áudio: $error'),
          ),
        );
      }
    }
  }

  Future<void> _deleteAudioNote(BookAudioNote note) async {
    final index = widget.book.audioNotes.indexOf(note);
    if (index < 0) return;
    widget.book.audioNotes.removeAt(index);
    try {
      await widget.onSave();
      if (mounted) _setReaderState(() {});
      _audioSheetStateSetter?.call(() {});
    } catch (error) {
      widget.book.audioNotes.insert(index, note);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível excluir a nota de áudio: $error'),
          ),
        );
      }
    }
  }
}
