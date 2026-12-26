require_relative '../lib/student_analytics'

default_csv = File.expand_path('../data/grades.csv', __dir__)
csv_path = ARGV.first ? File.expand_path(ARGV.first) : default_csv
report_path = File.expand_path('../report.txt', __dir__)

begin
  storage = StudentAnalytics::Storage.new(csv_path)
  records = storage.load
  cli = StudentAnalytics::CLI.new(storage, records, report_path)
  cli.run
rescue StudentAnalytics::ReadError => e
  warn "Помилка читання файлу: #{e.message}"
  exit 3
rescue StudentAnalytics::DataError => e
  warn "Помилка даних у CSV: #{e.message}"
  exit 2
end