/// Runs independent reads together instead of one after another.
///
/// Unlike `(a, b).wait`, which wraps errors in a [ParallelWaitError], the
/// first error comes out unchanged, so callers keep catching their usual
/// failures. Every future is still awaited, so no error goes unhandled.
library;

Future<(A, B)> parallel2<A, B>(Future<A> a, Future<B> b) async {
  final results = await Future.wait<Object?>([a, b]);
  return (results[0] as A, results[1] as B);
}

Future<(A, B, C)> parallel3<A, B, C>(
  Future<A> a,
  Future<B> b,
  Future<C> c,
) async {
  final results = await Future.wait<Object?>([a, b, c]);
  return (results[0] as A, results[1] as B, results[2] as C);
}
