module ExpenseTracker
  class TrackerError < StandardError; end
  class ValidationError < TrackerError; end
  class StorageError < TrackerError; end
  class ImportError < TrackerError; end
end