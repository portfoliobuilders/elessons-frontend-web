import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../models/api/catalog.dart';

/// Catalog browsing (catalog.controller.ts). Grades/subjects/chapters are
/// reachable without a session, but grade()/subject()/chapter() are fetched
/// authed (the ApiClient default) — the backend's OptionalJwtAuthGuard uses
/// the bearer token, when present, to resolve the signed-in user's
/// StudentProfile.region/currency for regional pricing (`price`/`prices` on
/// each product). A logged-out caller still gets a normal 200: the guard
/// treats a missing token as anonymous, not a rejection.
class CatalogRepository {
  CatalogRepository(this._api);
  final ApiClient _api;

  /// Kept anonymous: GET /grades (list, no id) is not region-aware on the
  /// backend by design (see catalog.service.ts) and only ever returns the
  /// default IN/INR price regardless of auth — sending a token here would
  /// have no effect on pricing.
  Future<List<Grade>> grades({String? board}) async {
    final res = await _api.get(ApiEndpoints.grades,
        query: {if (board != null) 'board': board}, auth: false);
    return (res as List)
        .whereType<Map<String, dynamic>>()
        .map(Grade.fromJson)
        .toList();
  }

  Future<Grade> grade(String id) async {
    final res = await _api.get(ApiEndpoints.grade(id));
    return Grade.fromJson(res as Map<String, dynamic>);
  }

  Future<SubjectModel> subject(String id) async {
    final res = await _api.get(ApiEndpoints.subject(id));
    return SubjectModel.fromJson(res as Map<String, dynamic>);
  }

  Future<Chapter> chapter(String id) async {
    final res = await _api.get(ApiEndpoints.chapter(id));
    return Chapter.fromJson(res as Map<String, dynamic>);
  }

  Future<LessonDetail> lesson(String id) async {
    print('*** GET /api/lessons/$id - Exact ID being requested: $id ***');
    final res = await _api.get(ApiEndpoints.lesson(id));
    final lessonDetail = LessonDetail.fromJson(res as Map<String, dynamic>);
    print(
        '*** GET /api/lessons/$id - RESPONSE youtubeId: ${lessonDetail.youtubeId} | effectiveYoutubeId: ${lessonDetail.effectiveYoutubeId} ***');
    return lessonDetail;
  }
}
