class SerialTasks {
  Future<void> _tail = Future<void>.value();
  int _generation = 0;

  Future<void> run(Future<void> Function() task) {
    _generation++;
    final result = _tail.then((_) => task());
    _tail = result.catchError((Object _) {});
    return result;
  }

  Future<int> checkpoint() async {
    while (true) {
      final generation = _generation;
      await _tail;
      if (isCurrent(generation)) return generation;
    }
  }

  bool isCurrent(int generation) => generation == _generation;
}
