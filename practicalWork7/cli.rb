require_relative 'tracker'
require_relative 'expense'
require_relative 'errors'

module ExpenseTracker
  class CLI
    def initialize(tracker)
      @tracker = tracker
    end

    def run
      loop do
        print_main_menu
        choice = prompt('Оберіть дію (1-7): ')

        case choice
        when '1' then handle_add
        when '2' then handle_list_all
        when '3' then handle_filter
        when '4' then handle_delete
        when '5' then handle_statistics
        when '6' then handle_import
        when '7'
          puts 'Роботу завершено. До побачення!'
          break
        else
          puts '⚠️ Невідома команда. Введіть цифру від 1 до 7.'
        end
      end
    end

    private

    def print_main_menu
      puts "\n=== 💰 EXPENSE TRACKER ==="
      puts '1. Додати витрату'
      puts '2. Переглянути всі витрати'
      puts '3. Фільтрація за категорією та періодом'
      puts '4. Видалити витрату за ID'
      puts '5. Переглянути статистику'
      puts '6. Імпорт витрат із JSON-файла'
      puts '7. Завершити роботу'
    end

    def handle_add
      puts "\n--- Додавання нової витрати ---"
      date = prompt('Дата (YYYY-MM-DD): ')
      amount_str = prompt('Сума у копійках (ціле додатне число, напр. 12550): ')
      unless amount_str.match?(/\A\d+\z/) && amount_str.to_i.positive?
        puts '⚠️ Помилка: сума повинна бути додатним цілим числом копійок.'
        return
      end

      puts "Доступні категорії: #{Expense::CATEGORIES.join(', ')}"
      category = prompt('Категорія: ')
      description = prompt('Опис (до 200 символів): ')

      expense = @tracker.add_expense(
        date: date,
        amount_in_kopecks: amount_str.to_i,
        category: category,
        description: description
      )
      puts "✅ Витрату успішно додано (ID: #{expense.id}, сума: #{expense.formatted_amount})."
    rescue TrackerError => e
      puts "⚠️ Помилка: #{e.message}"
    end

    def handle_list_all
      puts "\n--- Усі витрати ---"
      render_table(@tracker.sorted_expenses)
    end

    def handle_filter
      puts "\n--- Фільтрація витрат ---"
      puts "Доступні категорії: #{Expense::CATEGORIES.join(', ')}"
      cat_input = prompt('Категорія (Enter — пропустити): ').downcase
      category = cat_input.empty? ? nil : cat_input

      if category && !Expense::CATEGORIES.include?(category)
        puts "⚠️ Невідома категорія '#{category}'."
        return
      end

      start_input = prompt('Початкова дата YYYY-MM-DD (Enter — пропустити): ')
      start_date = start_input.empty? ? nil : start_input

      end_input = prompt('Кінцева дата YYYY-MM-DD (Enter — пропустити): ')
      end_date = end_input.empty? ? nil : end_input

      filtered = @tracker.filter_expenses(category: category, start_date: start_date, end_date: end_date)
      render_table(filtered)
    rescue TrackerError => e
      puts "⚠️ Помилка фільтрації: #{e.message}"
    end

    def handle_delete
      puts "\n--- Видалення витрати ---"
      id_str = prompt('Введіть ID витрати для видалення: ')
      unless id_str.match?(/\A\d+\z/) && id_str.to_i.positive?
        puts '⚠️ Помилка: ID має бути додатним цілим числом.'
        return
      end

      target = @tracker.find_by_id(id_str.to_i)
      unless target
        puts "⚠️ Витрату з ID #{id_str} не знайдено."
        return
      end

      puts "Знайдено запис: [ID: #{target.id}] #{target.date} | #{target.category} | #{target.formatted_amount} | #{target.description}"
      confirm = prompt('Підтвердити видалення? (так / ні): ').downcase

      unless %w[так y yes +].include?(confirm)
        puts 'Видалення скасовано.'
        return
      end

      @tracker.delete_expense(target.id)
      puts "✅ Витрату з ID #{target.id} успішно видалено."
    rescue TrackerError => e
      puts "⚠️ Помилка: #{e.message}"
    end

    def handle_statistics
      loop do
        puts "\n--- 📊 Статистика витрат ---"
        puts '1. Загальна сума витрат'
        puts '2. Сума за кожною категорією'
        puts '3. Найбільша витрата'
        puts '4. Сума за заданий період'
        puts '5. Повернутися до головного меню'
        choice = prompt('Оберіть розділ (1-5): ')

        case choice
        when '1'
          total = @tracker.total_amount
          puts "\nЗагальна сума витрат: #{format_kopecks(total)}"
        when '2'
          puts "\nСума за категоріями:"
          @tracker.totals_by_category.each do |cat, sum|
            puts format('  %-15s %s', "#{cat}:", format_kopecks(sum))
          end
        when '3'
          max_list = @tracker.max_expenses
          if max_list.empty?
            puts "\nСписок витрат порожній. Загальна сума: 0.00 грн."
          else
            puts "\nНайбільша витрата (#{max_list.first.formatted_amount}):"
            render_table(max_list, show_total: false)
          end
        when '4'
          start_date = prompt('Початкова дата (YYYY-MM-DD): ')
          end_date = prompt('Кінцева дата (YYYY-MM-DD): ')
          begin
            res = @tracker.period_total(start_date, end_date)
            puts "\nВитрати за період з #{start_date} по #{end_date}:"
            render_table(res[:expenses])
          rescue TrackerError => e
            puts "⚠️ Помилка: #{e.message}"
          end
        when '5'
          break
        else
          puts '⚠️ Некоректний вибір. Введіть цифру від 1 до 5.'
        end
      end
    end

    def handle_import
      puts "\n--- Імпорт витрат із JSON ---"
      path = prompt('Введіть шлях до JSON-файла: ')
      if path.empty?
        puts '⚠️ Шлях до файлу не може бути порожнім.'
        return
      end

      count = @tracker.import_from_json(path)
      if count.zero?
        puts 'Файл імпорту порожній ([]). Нових записів не додано.'
      else
        puts "✅ Успішно імпортовано записів: #{count}."
      end
    rescue TrackerError => e
      puts "⚠️ Помилка імпорту: #{e.message}"
    end

    def render_table(list, show_total: true)
      if list.empty?
        puts 'Записів не знайдено. Сума: 0.00 грн.'
        return
      end

      puts '+------+------------+---------------+--------------+------------------------------------------+'
      puts '|  ID  |    Дата    |   Категорія   |     Сума     | Опис                                     |'
      puts '+------+------------+---------------+--------------+------------------------------------------+'
      list.each do |e|
        desc_preview = e.description.length > 40 ? "#{e.description[0, 37]}..." : e.description
        puts format(
          '| %4d | %10s | %-13s | %12s | %-40s |',
          e.id, e.date, e.category, e.formatted_amount, desc_preview
        )
      end
      puts '+------+------------+---------------+--------------+------------------------------------------+'
      puts "Разом (#{list.size} шт.): #{format_kopecks(@tracker.total_amount(list))}" if show_total
    end

    def format_kopecks(kopecks)
      format('%.2f грн', kopecks / 100.0)
    end

    def prompt(text)
      print text
      input = gets
      exit 0 if input.nil?
      input.chomp.strip
    end
  end
end