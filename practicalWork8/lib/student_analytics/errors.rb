module StudentAnalytics
  class Error < StandardError; end
  class ReadError < Error; end
  class WriteError < Error; end
  class DataError < Error; end
  class ValidationError < Error; end
end