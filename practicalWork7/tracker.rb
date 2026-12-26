require_relative 'expense'
require_relative 'storage'
require_relative 'errors'

module ExpenseTracker
  class Tracker
    attr_reader :expenses

    def initialize(storage)
      @storage = storage
      @expenses = @storage.load
    end

    def add_expense(date:, amount_in_kopecks:, category:, description:)
      new_id = next_id
      expense = Expense.new(
        id: new_id,
        date: date,
        amount_in_kopecks: amount_in_kopecks,
        category: category,
        description: description
      )

      execute_with_rollback do
        @expenses << expense
      end

      expense
    end

    def find_by_id(id)
      @expenses.find { |e| e.id == id }
    end

    def delete_expense(id)
      target = find_by_id(id)
      raise ValidationError, "Витрату з ID #{id} не знайдено." unless target

      execute_with_rollback do
        @expenses.delete(target)
      end

      target
    end

    def sorted_expenses(list = @expenses)
      list.sort_by { |e| [e.date, e.id] }
    end

    def filter_expenses(category: nil, start_date: nil, end_date: nil)
      validate_period(start_date, end_date) if start_date && end_date

      result = @expenses.select do |e|
        cat_ok = category.nil? || e.category == category
        start_ok = start_date.nil? || e.date >= start_date
        end_ok = end_date.nil? || e.date <= end_date
        cat_ok && start_ok && end_ok
      end

      sorted_expenses(result)
    end

    def import_from_json(import_path)
      raw_records = @storage.read_import_file(import_path)
      return 0 if raw_records.empty?

      imported_expenses = []
      current_max_id = @expenses.map(&:id).max || 0

      raw_records.each_with_index do |raw, idx|
        raise ImportError, "Елемент ##{idx + 1} не є JSON-об'єктом." unless raw.is_a?(Hash)

        data = raw.transform_keys(&:to_sym)
        # Якщо ID відсутній або конфліктує — призначаємо новий унікальний ID
        candidate_id = data[:id]
        if !candidate_id.is_a?(Integer) || candidate_id <= 0 || id_exists?(candidate_id, imported_expenses)
          current_max_id += 1
          candidate_id = current_max_id
        else
          current_max_id = [current_max_id, candidate_id].max
        end

        expense = Expense.new(
          id: candidate_id,
          date: data[:date],
          amount_in_kopecks: data[:amount_in_kopecks],
          category: data[:category],
          description: data[:description]
        )
        imported_expenses << expense
      rescue ValidationError => e
        raise ImportError, "Помилка валідації у записі ##{idx + 1}: #{e.message}"
      end

      execute_with_rollback do
        @expenses.concat(imported_expenses)
      end

      imported_expenses.size
    end

    # --- Статистика ---

    def total_amount(list = @expenses)
      list.sum(&:amount_in_kopecks)
    end

    def totals_by_category
      Expense::CATEGORIES.each_with_object({}) do |cat, acc|
        acc[cat] = @expenses.select { |e| e.category == cat }.sum(&:amount_in_kopecks)
      end
    end

    def max_expenses
      return [] if @expenses.empty?

      max_val = @expenses.map(&:amount_in_kopecks).max
      sorted_expenses(@expenses.select { |e| e.amount_in_kopecks == max_val })
    end

    def period_total(start_date, end_date)
      validate_period(start_date, end_date)
      filtered = filter_expenses(start_date: start_date, end_date: end_date)
      { expenses: filtered, total_kopecks: total_amount(filtered) }
    end

    private

    def next_id
      (@expenses.map(&:id).max || 0) + 1
    end

    def id_exists?(id, extra_list = [])
      @expenses.any? { |e| e.id == id } || extra_list.any? { |e| e.id == id }
    end

    def validate_period(start_date, end_date)
      raise ValidationError, "Некоректна початкова дата '#{start_date}'." unless Expense.valid_date_string?(start_date)
      raise ValidationError, "Некоректна кінцева дата '#{end_date}'." unless Expense.valid_date_string?(end_date)
      raise ValidationError, 'Початкова дата періоду не може бути пізнішою за кінцеву.' if start_date > end_date
    end

    # Зберігає зміни у файл; при помилці запису відновлює попередній стан у пам'яті
    def execute_with_rollback
      snapshot = @expenses.dup
      yield
      @storage.save(@expenses)
    rescue StorageError => e
      @expenses = snapshot
      raise e
    end
  end
end