/// View state for the next-page action. The cursor stays in the controller.
typedef MemoryPaging = ({
  bool hasMore,
  bool loading,
  bool enabled,
  bool failed,
});
