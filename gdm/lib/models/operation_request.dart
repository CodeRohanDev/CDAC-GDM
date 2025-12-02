class OperationRequest {
  final String operation;
  final String requestId;
  final String callback;
  final String data;
  final String? meta;
  final String? partnerId;

  OperationRequest({
    required this.operation,
    required this.requestId,
    required this.callback,
    required this.data,
    this.meta,
    this.partnerId,
  });

  Map<String, dynamic> toJson() => {
        'operation': operation,
        'requestId': requestId,
        'callback': callback,
        'data': data,
        'meta': meta,
        'partnerId': partnerId,
      };
}
