import 'dart:isolate';

class TestModel {
  final int id;
  TestModel(this.id);
  factory TestModel.fromJson(Map<String, dynamic> json) => TestModel(json['id']);
}

void main() async {
  final Map<String, dynamic> data = {'id': 1};
  var fromJsonClosure = (dynamic data) => TestModel.fromJson(data as Map<String, dynamic>);
  
  try {
    var result = await Isolate.run(() => fromJsonClosure(data));
    print('Result: ${result.id}');
  } catch (e) {
    print('Error: $e');
  }
}
