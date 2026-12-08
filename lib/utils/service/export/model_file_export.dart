enum FileExportStatus { busy, empty, success, failed }

typedef FileExportResult = ({FileExportStatus status, String? path});
