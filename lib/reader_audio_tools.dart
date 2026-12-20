part of 'main.dart';

Future<bool> _confirmRemoval(BuildContext context, String label) async {
  final strings = AppLocalizations.of(context)!;
  return await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(strings.confirmAction),
          content: Text(label),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(strings.deleteButton),
            ),
          ],
        ),
      ) ??
      false;
}

extension _ReaderAudioTools on _ReaderPageState {
  Future<void> _openAudioNotes() async {
    final page = _currentInkPage;
    if (_audioSheetOpen) return;
    _audioSheetOpen = true;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          _audioSheetStateSetter = setSheetState;
          final notes = widget.book.audioNotes
              .where((note) => note.page == page)
              .toList();
          final elapsed = _audioRecordingStartedAt == null
              ? 0
              : DateTime.now()
                    .difference(_audioRecordingStartedAt!)
                    .inSeconds
                    .clamp(0, 90);
          return PopScope(
            canPop: !_isRecordingAudio && !_audioBusy,
            child: SafeArea(
              child: SizedBox(
                height: math.max(
                  350.0,
                  MediaQuery.sizeOf(sheetContext).height * .62,
                ),
                child: Column(
                  children: [
                    ListTile(
                      trailing: CloseButton(
                        onPressed: () => Navigator.maybePop(sheetContext),
                      ),
                      title: Text(
                        AppLocalizations.of(context)!.audioNotesPageTitle(
                          page + (widget.book.ext == 'pdf' ? 0 : 1),
                        ),
                      ),
                      subtitle: Text(
                        '${AppLocalizations.of(context)!.audioNotesDriveSync} · 90 s',
                      ),
                    ),
                    if (_isRecordingAudio) ...[
                      Text(
                        '$elapsed / 90 s',
                        style: TextStyle(
                          color: elapsed >= 80 ? Colors.red : null,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      LinearProgressIndicator(
                        value: elapsed / 90,
                        color: elapsed >= 80 ? Colors.red : null,
                      ),
                      LinearProgressIndicator(
                        value: _level,
                        color: Colors.green,
                      ),
                    ],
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
                                      selected: _playingNote == note,
                                      leading: const Icon(Icons.headphones),
                                      title: Text(note.name),
                                      subtitle: _playingNote == note
                                          ? Slider(
                                              value: _playPosition
                                                  .inMilliseconds
                                                  .toDouble()
                                                  .clamp(0.0, _duration(note)),
                                              max: _duration(note),
                                              onChanged: (v) =>
                                                  _audioPlayer?.seek(
                                                    Duration(
                                                      milliseconds: v.round(),
                                                    ),
                                                  ),
                                            )
                                          : Text(
                                              '${(note.durationMs / 1000).round()} s',
                                            ),
                                      trailing: Wrap(
                                        children: [
                                          IconButton(
                                            tooltip: AppLocalizations.of(
                                              context,
                                            )!.playButton,
                                            onPressed: () =>
                                                unawaited(_playAudioNote(note)),
                                            icon: Icon(
                                              _playingNote == note &&
                                                      _audioPlayer?.state ==
                                                          PlayerState.playing
                                                  ? Icons.pause
                                                  : Icons.play_arrow,
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: AppLocalizations.of(
                                              context,
                                            )!.deleteAudioNoteTooltip,
                                            onPressed: () => unawaited(
                                              _deleteAudioNote(note),
                                            ),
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
                              onPressed: _audioBusy
                                  ? null
                                  : _isRecordingAudio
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
                              onPressed: _audioBusy
                                  ? null
                                  : () async {
                                      if (await _confirmRemoval(
                                            context,
                                            AppLocalizations.of(context)!
                                                .cancelAudioRecording,
                                          ) &&
                                          _isRecordingAudio &&
                                          !_audioBusy) {
                                        await _cancelAudioRecording();
                                      }
                                    },
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    _audioSheetOpen = false;
    _audioSheetStateSetter = null;
    if (_isRecordingAudio) await _stopAudioRecording();
  }

  void _refreshAudioSheet() {
    if (mounted && _audioSheetOpen) _audioSheetStateSetter?.call(() {});
  }

  double _duration(BookAudioNote note) =>
      math.max(1, _playDuration?.inMilliseconds ?? note.durationMs).toDouble();
  Future<void> _startAudioRecording(int page) async {
    if (_audioBusy || _isRecordingAudio) return;
    _audioBusy = true;
    _refreshAudioSheet();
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
      if (!mounted || !_audioSheetOpen) return;
      await _audioPlayer?.stop();
      _playingNote = null;
      final path = createAudioRecordingPath();
      _audioRecordingPath = path;
      await recorder.start(
        RecordConfig(
          encoder: AudioEncoder.opus,
          bitRate: 64000,
          sampleRate: 22050,
          numChannels: 1,
        ),
        path: path,
      );
      if (!mounted || !_audioSheetOpen) {
        await _discardAudioRecording();
        return;
      }
      _audioRecordingPath = path;
      _audioRecordingPage = page;
      _audioRecordingStartedAt = DateTime.now();
      if (mounted) _setReaderState(() => _isRecordingAudio = true);
      _refreshAudioSheet();
      _audioTicker = Timer.periodic(const Duration(milliseconds: 250), (
        timer,
      ) async {
        _refreshAudioSheet();
        if (_readingLevel) return;
        _readingLevel = true;
        try {
          final level = await recorder.getAmplitude();
          _level = ((level.current + 60) / 60).clamp(0.0, 1.0);
        } catch (_) {
          _level = 0;
        } finally {
          _readingLevel = false;
        }
      });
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
    } finally {
      _audioBusy = false;
      _refreshAudioSheet();
    }
  }

  Future<void> _stopAudioRecording() async {
    if (!mounted || !_isRecordingAudio || _audioBusy) return;
    final strings = _appStrings(context);
    _audioTicker?.cancel();
    _audioRecordingLimit?.cancel();
    final recorder = _audioRecorder;
    if (recorder == null) return;
    _audioBusy = true;
    _refreshAudioSheet();
    final stoppedAt = DateTime.now();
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
      var duration = stoppedAt.difference(startedAt);
      final probe = AudioPlayer();
      try {
        await probe
            .setSource(
              BytesSource(audioBytes, mimeType: recordedAudio.mimeType),
            )
            .timeout(const Duration(seconds: 3));
        final measured = await probe.getDuration();
        if (measured != null && measured > Duration.zero) duration = measured;
      } catch (_) {
      } finally {
        unawaited(probe.dispose());
      }
      final note = BookAudioNote(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        page: page,
        data: base64Encode(audioBytes),
        durationMs: duration.inMilliseconds,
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
      _audioBusy = false;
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
    _audioBusy = true;
    await _discardAudioRecording();
    _audioBusy = false;
    if (mounted) _setReaderState(() {});
    _refreshAudioSheet();
  }

  Future<void> _discardAudioRecording() async {
    _audioTicker?.cancel();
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
      if (_isRecordingAudio || _audioBusy) return;
      final player = _audioPlayer ??= AudioPlayer();
      _audioPosition ??= player.onPositionChanged.listen((v) {
        _playPosition = v;
        _refreshAudioSheet();
      });
      _audioComplete ??= player.onPlayerComplete.listen((_) {
        _playingNote = null;
        _refreshAudioSheet();
      });
      if (_playingNote == note) {
        if (player.state == PlayerState.playing) {
          await player.pause();
        } else {
          await player.resume();
        }
      } else {
        await player.stop();
        _playPosition = Duration.zero;
        _playDuration = null;
        _playingNote = note;
        await player.play(
          BytesSource(await note.bytes(), mimeType: note.mimeType),
        );
        _playDuration = await player.getDuration();
      }
      _refreshAudioSheet();
    } catch (error) {
      _playingNote = null;
      _refreshAudioSheet();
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
    if (!await _confirmRemoval(context, note.name) || !mounted) return;
    if (_playingNote == note) {
      await _audioPlayer?.stop();
      _playingNote = null;
    }
    final index = widget.book.audioNotes.indexOf(note);
    if (index < 0) return;
    widget.book.audioNotes.removeAt(index);
    try {
      await widget.onSave();
      await note.release();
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
