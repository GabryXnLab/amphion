/// Esito a tre stati per le operazioni di lettura su filesystem o API remote.
///
/// Un errore di lettura o permesso negato produce sempre [ReadState.unknown],
/// mai [ReadState.absent] o una lista vuota, così da impedire eliminazioni
/// accidentali durante la pianificazione della sincronizzazione.
enum ReadState {
  /// La risorsa esiste ed è stata letta correttamente.
  present,

  /// La risorsa è confermata come assente (es. ENOENT o 404).
  absent,

  /// Impossibile determinare lo stato (permesso negato, I/O, rete, timeout).
  unknown,
}

/// Risultato tipizzato a tre stati con valore opzionale e messaggio d'errore.
class ReadOutcome<T> {
  const ReadOutcome._({
    required this.state,
    this.value,
    this.error,
  });

  /// Risorsa presente con valore valido.
  factory ReadOutcome.present(T value) => ReadOutcome._(
        state: ReadState.present,
        value: value,
      );

  /// Risorsa confermata assente.
  factory ReadOutcome.absent() => const ReadOutcome._(
        state: ReadState.absent,
      );

  /// Stato non determinabile; [error] descrive la causa.
  factory ReadOutcome.unknown([String? error]) => ReadOutcome._(
        state: ReadState.unknown,
        error: error,
      );

  /// Stato della lettura.
  final ReadState state;

  /// Valore letto, non nullo quando [isPresent] è vero (salvo `T` nullable).
  final T? value;

  /// Descrizione dell'errore quando [isUnknown] è vero.
  final String? error;

  /// Vero se la risorsa è presente.
  bool get isPresent => state == ReadState.present;

  /// Vero se la risorsa è confermata assente.
  bool get isAbsent => state == ReadState.absent;

  /// Vero se la lettura ha fallito e lo stato è ignoto.
  bool get isUnknown => state == ReadState.unknown;

  @override
  String toString() => switch (state) {
        ReadState.present => 'ReadOutcome.present($value)',
        ReadState.absent => 'ReadOutcome.absent()',
        ReadState.unknown => 'ReadOutcome.unknown($error)',
      };
}
