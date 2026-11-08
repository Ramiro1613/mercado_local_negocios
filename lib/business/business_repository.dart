import 'package:cloud_firestore/cloud_firestore.dart';

class ActiveBusiness {
  const ActiveBusiness({required this.id, required this.name});
  final String id, name;
}

class BusinessRepository {
  Future<ActiveBusiness?> find(String businessId) async {
    final doc = await FirebaseFirestore.instance
        .collection('business')
        .doc(businessId)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 12));
    if (!doc.exists) return null;
    return ActiveBusiness(
      id: doc.id,
      name: doc.data()?['name'] is String
          ? doc.data()!['name'] as String
          : 'Negocio',
    );
  }
}
