/// The original photo reference and its optional local presentation metadata.
/// A photo that cannot be shown is not an empty draft.
typedef MemoryPhotoDraft = ({
  String? value,
  String? offlineThumbnail,
  bool hasUnprojectedImage,
  bool allowNetwork,
});

extension MemoryPhotoDraftPresentation on MemoryPhotoDraft {
  bool get hasReference => value?.trim().isNotEmpty == true;

  bool get hasPhoto =>
      hasReference ||
      offlineThumbnail?.trim().isNotEmpty == true ||
      hasUnprojectedImage;
}
