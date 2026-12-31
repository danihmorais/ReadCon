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

final _audioTitlePatterns = [
  for (final locale in AppLocalizations.supportedLocales)
    RegExp(
      '^' +
          RegExp.escape(lookupAppLocalizations(locale).audioNoteName('COUNT'))
              .replaceFirst('COUNT', r'(\d+)') +
          r'$',
      caseSensitive: false,
    ),
];

int? _audioTitleNumber(String name) {
  for (final pattern in _audioTitlePatterns) {
    final match = pattern.firstMatch(name.trim());
    if (match != null) return int.tryParse(match[1]!);
  }
  return null;
}

String audioNoteTitle(BookAudioNote note, AppLocalizations strings) {
  final number = _audioTitleNumber(note.name);
  if (number == null || (note.sequence != null && note.sequence != number)) {
    return note.name;
  }
  for (final locale in AppLocalizations.supportedLocales) {
    if (note.name == lookupAppLocalizations(locale).audioNoteName(number)) {
      return strings.audioNoteName(number);
    }
  }
  return note.name;
}

int nextAudioNumber(Iterable<BookAudioNote> notes) {
  var largest = 0;
  for (final note in notes) {
    final number = note.sequence ?? _audioTitleNumber(note.name) ?? 0;
    largest = math.max(largest, number);
  }
  return largest + 1;
}

extension _ReaderAudioTools on _ReaderPageState {
  Future<void> _openAudioNotes() async {
    final page = _currentInkPage;
    if (_audioSheetOpen) return;
    _audioSheetOpen = true;
    try {
      await _showAudioNotes(page);
    } finally {
      _audioSheetOpen = false;
      _audioSheetStateSetter = null;
      if (_isRecordingAudio) await _stopAudioRecording();
    }
  }

  Future<void> _showAudioNotes(int page) async {
    PreferencesStore? prefs;
    try {
      prefs = await PreferencesStore.getInstance();
    } catch (error) {
      debugPrint('Could not check audio sync providers: $error');
    }
    if (!mounted) return;
    final providers = [
      if (prefs?.getBool('readcon_google_drive_linked') == true) _appStrings(context).googleDriveLabel,
      if (prefs?.getBool('readcon_onedrive_app_linked') == true) _appStrings(context).oneDriveLabel,
    ];
    final sync = prefs == null
        ? _appStrings(context).uiSyncStatusUnknown
        : providers.isEmpty
        ? _appStrings(context).uiOnlyOnThisDevice
        : "${_appStrings(context).uiSyncConfigured} · ${providers.join(' / ')}";
    var prompting = false;
    Future<void> exit(BuildContext sheet, {bool close = true}) async {
      if (prompting || _audioBusy || !_isRecordingAudio) return;
      prompting = true;
      final decision = showDialog<String>(
        context: sheet,
        builder: (c) => AlertDialog(
          title: Text(
            close
                ? _appStrings(c).uiSaveOrDiscardTheRecordingPrompt
                : _appStrings(c).uiDiscardRecordingPrompt,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(_appStrings(c).uiKeepRecording),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, 'discard'),
              child: Text(_appStrings(c).uiDiscard),
            ),
            if (close)
              FilledButton(
                onPressed: () => Navigator.pop(c, 'save'),
                child: Text(_appStrings(c).saveButton),
              ),
          ],
        ),
      );
      _recordingDecision = decision;
      final action = await decision;
      _recordingDecision = null;
      prompting = false;
      if (action == null || !mounted || !_isRecordingAudio || _audioBusy) {
        return;
      }
      if (action == 'save') {
        await _stopAudioRecording();
      } else {
        await _cancelAudioRecording();
      }
      if (close && sheet.mounted && !_isRecordingAudio) Navigator.pop(sheet);
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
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
            onPopInvokedWithResult: (popped, _) {
              if (!popped) unawaited(exit(sheetContext));
            },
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
                      subtitle: Text('$sync · ${_appStrings(context).shortSeconds(90)}'),
                    ),
                    if (_isRecordingAudio) ...[
                      Text(
                        '${_appStrings(context).shortSeconds(elapsed.toInt())} / ${_appStrings(context).shortSeconds(90)}',
                        style: TextStyle(
                          color: elapsed >= 80 ? Theme.of(sheetContext).colorScheme.error : null,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      LinearProgressIndicator(
                        value: elapsed / 90,
                        color: elapsed >= 80 ? Theme.of(sheetContext).colorScheme.error : null,
                      ),
                      LinearProgressIndicator(
                        value: _level,
                        color: Theme.of(sheetContext).colorScheme.primary,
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
                                      title: Text(audioNoteTitle(note, _appStrings(sheetContext))),
                                      onLongPress: () async {
                                        final v = await _readerInput(
                                          sheetContext,
                                          _appStrings(context).uiRename,
                                          initial: audioNoteTitle(note, _appStrings(sheetContext)),
                                        );
                                        if (v == null ||
                                            !sheetContext.mounted ||
                                            !mounted) {
                                          return;
                                        }
                                        final old = note.name;
                                        if (v.text.trim() == audioNoteTitle(
                                          note,
                                          _appStrings(sheetContext),
                                        )) return;
                                        setSheetState(
                                          () => note.name = v.text.trim(),
                                        );
                                        try {
                                          await widget.onSave();
                                        } catch (e) {
                                          note.name = old;
                                          _refreshAudioSheet();
                                          if (mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showTimedNotice(
                                              SnackBar(
                                                content: Text(
                                                  _appStrings(
                                                    context,
                                                  ).saveAudioRecordingError(errorText(e)),
                                                ),
                                              ),
                                            );
                                          }
                                        }
                                      },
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
                                              _appStrings(context).shortSeconds((note.durationMs / 1000).round()),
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
                                  : () => exit(sheetContext, close: false),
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
          ScaffoldMessenger.of(context).showTimedNotice(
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
      _audioRequest++;
      await _playCommands.run(() async {
        await _audioPlayer?.stop();
        _playingNote = null;
      });
      final encoder = kIsWeb && await recorder.isEncoderSupported(AudioEncoder.opus)
          ? AudioEncoder.opus
          : AudioEncoder.aacLc;
      if (encoder == AudioEncoder.aacLc && !await recorder.isEncoderSupported(encoder)) {
        throw UnsupportedError(encoder.name);
      }
      if (!mounted || !_audioSheetOpen) return;
      final path = createAudioRecordingPath();
      _audioRecordingPath = path;
      await recorder.start(
        RecordConfig(
          encoder: encoder,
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
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.startAudioRecordingError(errorText(error)),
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
    final decision = _recordingDecision;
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
      _refreshAudioSheet();
      // Stop on time, but respect the open dialog before persisting anything.
      if (decision != null && await decision == 'discard') return;
      if (!mounted) return;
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
      final sequence = nextAudioNumber(widget.book.audioNotes);
      final note = BookAudioNote(
        sequence: sequence,
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        page: page,
        data: base64Encode(audioBytes),
        durationMs: duration.inMilliseconds,
        name: strings.audioNoteName(sequence),
        mimeType: recordedAudio.mimeType,
      );
      while (mounted) {
        widget.book.audioNotes.add(note);
        try {
          await widget.onSave();
          break;
        } catch (error) {
          widget.book.audioNotes.remove(note);
          if (!mounted) return;
          final retry = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (c) => PopScope(
              canPop: false,
              child: AlertDialog(
                content: Text(strings.saveAudioRecordingError(errorText(error))),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(_appStrings(c).uiDiscardRecording),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(_appStrings(c).uiRetry),
                  ),
                ],
              ),
            ),
          );
          if (retry != true) {
            await note.release();
            return;
          }
        }
      }
      if (mounted) {
        _setReaderState(() {});
        ScaffoldMessenger.of(context)
            .showTimedNotice(SnackBar(content: Text(strings.audioNoteSaved)));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(strings.saveAudioRecordingError(errorText(error)))),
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
    if (_isRecordingAudio || _audioBusy) return;
    final request = ++_audioRequest;
    bool current() => mounted && request == _audioRequest && widget.book.audioNotes.contains(note);
    try {
      final player = _audioPlayer ??= AudioPlayer();
      _audioPosition ??= player.onPositionChanged.listen((v) {
        _playPosition = v;
        _refreshAudioSheet();
      });
      _audioComplete ??= player.onPlayerComplete.listen((_) {
        _playingNote = null;
        _refreshAudioSheet();
      });
      final bytes = _playingNote == note ? null : await note.bytes();
      if (!current()) return;
      await _playCommands.run(() async {
        if (!current()) return;
        if (_playingNote == note) {
          if (player.state == PlayerState.playing) {
            await player.pause();
          } else {
            await player.resume();
          }
        } else {
          final data = bytes ?? await note.bytes();
          if (!current()) return;
          await player.stop();
          if (!current()) return;
          _playPosition = Duration.zero;
          _playDuration = null;
          _playingNote = note;
          await player.play(BytesSource(data, mimeType: note.mimeType));
          if (!current()) {
            await player.stop();
            _playingNote = null;
            return;
          }
          final duration = await player.getDuration();
          if (current()) _playDuration = duration;
        }
      });
      if (current()) _refreshAudioSheet();
    } catch (error) {
      if (!current()) return;
      await _audioPlayer?.stop();
      if (!current()) return;
      _playingNote = null;
      _refreshAudioSheet();
      if (mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.playAudioError(errorText(error))),
          ),
        );
      }
    }
  }

  // Removing a different note must not invalidate an in-flight play request.
  // The membership check in _playAudioNote already rejects deleted notes.
  Future<void> _stopRemovedAudio(Set<Object> removed) async {
    if (!removed.contains(_playingNote)) return;
    await _playCommands.run(() async {
      if (!mounted || !removed.contains(_playingNote)) return;
      try {
        await _audioPlayer?.stop();
      } catch (error) {
        debugPrint('Stopping removed audio: $error');
      }
      _playingNote = null;
      _refreshAudioSheet();
    });
  }

  Future<void> _deleteAudioNote(BookAudioNote note) async {
    if (!await _confirmRemoval(context, audioNoteTitle(note, _appStrings(context))) || !mounted) return;
    final index = widget.book.audioNotes.indexOf(note);
    if (index < 0) return;
    widget.book.audioNotes.removeAt(index);
    try {
      await widget.onSave();
      await _stopRemovedAudio({note});
      await note.release();
      if (mounted) _setReaderState(() {});
      _refreshAudioSheet();
    } catch (error) {
      widget.book.audioNotes.insert(math.min(index, widget.book.audioNotes.length), note);
      _refreshAudioSheet();
      if (mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.deleteAudioNoteError(errorText(error)),
            ),
          ),
        );
      }
    }
  }
}
