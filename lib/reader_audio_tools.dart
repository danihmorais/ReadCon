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
                      AppLocalizations.of(context)!.audioNotesPageTitle(
                        page + (widget.book.ext == 'pdf' ? 0 : 1),
                      ),
                    ),
                    subtitle: Text(
                      AppLocalizations.of(context)!.audioNotesDriveSync,
                    ),
                  ),
                  Expanded(
                    child: notes.isEmpty
                        ? Center(
                            child: Text(
                              AppLocalizations.of(context)!.noAudioNotesHere,
                            ),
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
                                          tooltip: AppLocalizations.of(context)!
                                              .playButton,
                                          onPressed: () =>
                                              unawaited(_playAudioNote(note)),
                                          icon: const Icon(Icons.play_arrow),
                                        ),
                                        IconButton(
                                          tooltip: AppLocalizations.of(context)!
                                              .deleteAudioNoteTooltip,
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
                                  ? AppLocalizations.of(context)!
                                        .stopAndSaveAudio
                                  : AppLocalizations.of(context)!
                                        .recordAudioNote,
                            ),
                          ),
                        ),
                        if (_isRecordingAudio) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: AppLocalizations.of(context)!
                                .cancelAudioRecording,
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
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.microphonePermissionDenied,
              ),
            ),
          );
        }
        return;
      }
      final path = createAudioRecordingPath();
      _audioRecordingPath = path;
      await recorder.start(
        RecordConfig(
          encoder: kIsWeb ? AudioEncoder.opus : AudioEncoder.aacLc,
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
            content: Text(
              AppLocalizations.of(context)!.startAudioRecordingError(error),
            ),
          ),
        );
      }
    }
  }

  Future<void> _stopAudioRecording() async {
    if (!mounted || !_isRecordingAudio) return;
    final strings = _appStrings(context);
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
        throw FormatException(strings.audioRecordingNoFile);
      }
      final recordedAudio = await readAudioRecording(filePath);
      if (!mounted) return;
      final audioBytes = recordedAudio.bytes;
      if (audioBytes.isEmpty || audioBytes.length > 6 * 1024 * 1024) {
        throw FormatException(strings.audioRecordingSizeLimit);
      }
      final note = BookAudioNote(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        page: page,
        data: base64Encode(audioBytes),
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        name: strings.audioNoteName(widget.book.audioNotes.length + 1),
        mimeType: recordedAudio.mimeType,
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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.audioNoteSaved)));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.saveAudioRecordingError(error))),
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
          await deleteAudioRecording(cleanupPath);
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
        await deleteAudioRecording(path);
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
        BytesSource(base64Decode(note.data), mimeType: note.mimeType),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.playAudioError(error)),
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
            content: Text(
              AppLocalizations.of(context)!.deleteAudioNoteError(error),
            ),
          ),
        );
      }
    }
  }
}
