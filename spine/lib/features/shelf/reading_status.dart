/// A book's place on the user's shelf. Stored as a string in the CRUD row.
enum ReadingStatus {
  want('Want to read'),
  reading('Reading'),
  finished('Finished');

  const ReadingStatus(this.label);

  final String label;

  static ReadingStatus fromJson(String? value) => switch (value) {
    'reading' => reading,
    'finished' => finished,
    _ => want,
  };
}
