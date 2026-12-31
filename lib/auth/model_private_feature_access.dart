enum PrivateFeature { stock, handbook }

final class PrivateFeatureAccess {
  const PrivateFeatureAccess({
    this.stock = false,
    this.handbook = false,
    this.canManage = false,
    this.stockForAdmins = false,
    this.handbookForAdmins = false,
  });

  factory PrivateFeatureAccess.fromResponse(Object? data) {
    if (data is! Map) return const PrivateFeatureAccess();
    return PrivateFeatureAccess(
      stock: data['stock'] == true,
      handbook: data['handbook'] == true,
      canManage: data['manage_access'] == true,
      stockForAdmins: data['stock_for_admins'] == true,
      handbookForAdmins: data['handbook_for_admins'] == true,
    );
  }

  final bool stock, handbook, canManage, stockForAdmins, handbookForAdmins;

  bool administratorsAllowed(PrivateFeature feature) => switch (feature) {
    PrivateFeature.stock => stockForAdmins,
    PrivateFeature.handbook => handbookForAdmins,
  };
}
