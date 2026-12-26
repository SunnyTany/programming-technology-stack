require 'json'
require_relative 'expense'
require_relative 'errors'

module ExpenseTracker
  class Storage
    def initialize(file_path)
      @file_path = file_path
    end

    def load
      # Файл відсутній — починаємо з порожнього списку без створення файлу до першої зміни
      return [] unless File.exist?(@file_path)

      content = File.read(@file_path, encoding: 'UTF-8')
      raise StorageError, "Файл '#{@file_path}' порожній." if content.strip.empty?

      parsed = JSON.parse(content)
      raise StorageError, "Файл '#{@file_path}' повинен містити JSON-масив." unless parsed.is_a?(Array)

      expenses = []
      seen_ids = {}

      parsed.each_with_index do |item, index|
        expense = Expense.from_hash(item)
        if seen_ids.key?(expense.id)
          raise StorageError, "Дублікат ID #{expense.id} у записі ##{index + 1}."
        end

        seen_ids[expense.id] = true
        expenses << expense
      end

      expenses
    rescue JSON::ParserError => e
      raise StorageError, "Пошкоджений JSON у файлі '#{@file_path}': #{e.message}"
    rescue ValidationError => e
      raise StorageError, "Некоректні дані у файлі '#{@file_path}': #{e.message}"
    rescue SystemCallError => e
      raise StorageError, "Помилка читання файлу '#{@file_path}': #{e.message}"
    end

    def save(expenses)
      json_data = JSON.pretty_generate(expenses.map(&:to_h))
      temp_path = "#{@file_path}.tmp"

      # Спочатку пишемо у тимчасовий файл, щоб не пошкодити основний при збої
      File.write(temp_path, json_data, encoding: 'UTF-8')
      File.rename(temp_path, @file_path)
    rescue StandardError => e
      File.delete(temp_path) if File.exist?(temp_path)
      raise StorageError, "Не вдалося зберегти зміни у файл '#{@file_path}': #{e.message}"
    end

    def read_import_file(import_path)
      raise ImportError, "Файл для імпорту '#{import_path}' не знайдено." unless File.exist?(import_path)
      raise ImportError, "Шлях '#{import_path}' веде до директорії, а не до файлу." if File.directory?(import_path)

      content = File.read(import_path, encoding: 'UTF-8')
      raise ImportError, 'Файл для імпорту порожній.' if content.strip.empty?

      parsed = JSON.parse(content)
      raise ImportError, 'Файл імпорту повинен містити JSON-масив об’єктів.' unless parsed.is_a?(Array)

      parsed
    rescue JSON::ParserError => e
      raise ImportError, "Некоректний формат JSON у файлі імпорту: #{e.message}"
    rescue SystemCallError => e
      raise ImportError, "Помилка доступу до файлу імпорту: #{e.message}"
    end
  end
end