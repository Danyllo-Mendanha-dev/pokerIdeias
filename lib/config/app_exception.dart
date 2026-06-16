// Excecao simples usada para mensagens de erro controladas pela aplicacao.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}
