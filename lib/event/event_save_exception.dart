enum EventSaveError {
  missingName,
  duplicate,
  permissionDenied,
  postingSuspended,
  standardReviewRequiresCleanDraft,
}

class EventSaveException implements Exception {
  const EventSaveException(this.error);

  final EventSaveError error;
}
