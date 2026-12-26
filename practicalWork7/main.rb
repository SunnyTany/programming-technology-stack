require_relative 'storage'
require_relative 'tracker'
require_relative 'cli'
require_relative 'errors'

DATA_FILE = File.join(__dir__, 'expenses.json')

begin
  storage = ExpenseTracker::Storage.new(DATA_FILE)
  tracker = ExpenseTracker::Tracker.new(storage)
  cli = ExpenseTracker::CLI.new(tracker)
  cli.run
rescue ExpenseTracker::StorageError => e
  warn "❌ Критична помилка даних: #{e.message}"
  warn 'Запуск програми перервано без перезаписування файла.'
  exit 1
end