import 'dart:async';
import 'package:http/http.dart' as http;

class ProgressHttpClient extends http.BaseClient {
  final http.Client _innerClient;
  final void Function(int bytes, int totalBytes) onProgress;

  ProgressHttpClient(this._innerClient, {required this.onProgress});

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final stream = request.finalize();
    final totalByteLength = request.contentLength ?? 0;
    int bytesSent = 0;

    final transformer = stream.transform<List<int>>(
      // We can use a StreamTransformer to intercept the data
      StreamTransformer.fromHandlers(
        handleData: (data, sink) {
          bytesSent += data.length;
          if (totalByteLength > 0) {
            onProgress(bytesSent, totalByteLength);
          }
          sink.add(data);
        },
        handleError: (error, stack, sink) {
          sink.addError(error, stack);
        },
        handleDone: (sink) {
          sink.close();
        },
      ),
    );

    // Create a new request with the transformed stream
    // Since we finalized the original request, we can't easily modify it directly.
    // However, BaseClient.send usually takes a BaseRequest which hasn't been finalized if we were using it normally.
    // But here we are overriding send. Use send not on the request but on the inner client.
    // Wait, request.finalize() returns a ByteStream. We can't put it back into the request easily
    // without creating a new StreamedRequest or similar.

    // Better approach: Since 'google_generative_ai' uses the passed client to make requests.
    // It will call client.send(request).
    // We can't consume the stream here easily because we need to pass a stream to the inner client.

    // Let's copy the request.
    // Actually, we can just pass the transformed stream to innerClient.send
    // But innerClient.send expects a BaseRequest.
    // We need to subclass BaseRequest or create a new StreamedRequest.

    final newRequest = http.StreamedRequest(request.method, request.url);
    newRequest.contentLength = request.contentLength;
    newRequest.headers.addAll(request.headers);
    newRequest.followRedirects = request.followRedirects;
    newRequest.maxRedirects = request.maxRedirects;
    newRequest.persistentConnection = request.persistentConnection;

    // Pipe the transformed stream into the new request's sink
    transformer.listen(
      (chunk) => newRequest.sink.add(chunk),
      onError: (e) => newRequest.sink.addError(e),
      onDone: () => newRequest.sink.close(),
    );

    return _innerClient.send(newRequest);
  }
}
