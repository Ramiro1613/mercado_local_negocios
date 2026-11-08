import 'package:cloud_firestore/cloud_firestore.dart';

class ActiveBusiness {
  const ActiveBusiness({required this.id, required this.name});
  final String id, name;
}

class BusinessRepository {
  Future<List<ActiveBusiness>> forOwner(String uid) async {
    final result = await FirebaseFirestore.instance
        .collection('business')
        .where('ownerUid', isEqualTo: uid)
        .limit(2)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 12));
    return result.docs
        .map(
          (d) => ActiveBusiness(
            id: d.id,
            name: d.data()['name'] is String
                ? d.data()['name'] as String
                : 'Negocio',
          ),
        )
        .toList(growable: false);
  }
}
