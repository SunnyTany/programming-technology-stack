require_relative 'errors'
require_relative 'record'
require_relative 'analyzer'

module StudentAnalytics
  class CLI
    def initialize(storage, records, report_path)
      @storage = storage
      @records = records
      @report_path = report_path
    end

    def run
      loop do
        print_menu
        choice = prompt('Оберіть дію (1-10): ')

        case choice
        when '1'  then show_all_records
        when '2'  then show_student_averages
        when '3'  then show_extremes
        when '4'  then show_subject_averages
        when '5'  then search_student
        when '6'  then add_record
        when '7'  then edit_record
        when '8'  then delete_record
        when '9'  then export_report
        when '10'
          puts 'Роботу завершено. До побачення!'
          break
        else
          warn '⚠️ Невідома команда. Введіть число від 1 до 10.'
        end
      end
    end

    private

    def print_menu
      puts "\n=== 🎓 #{StudentAnalytics::TITLE} ==="
      puts '1. Показати всіх студентів та їхні оцінки'
      puts '2. Середній бал для кожного студента'
      puts '3. Студенти з найвищим та найнижчим середнім балом'
      puts '4. Середній бал за кожним предметом'
      puts '5. Пошук студента за іменем'
      puts '6. Додати нову оцінку'
      puts '7. Редагувати оцінку'
      puts '8. Видалити оцінку'
      puts '9. Сформувати та зберегти звіт у report.txt'
      puts '10. Вихід'
    end

    def show_all_records
      if @records.empty?
        puts "\nСписок записів порожній."
        return
      end

      puts "\n+----+--------------------+--------------------+--------+"
      puts '| №  | Ім’я студента      | Предмет            | Оцінка |'
      puts '+----+--------------------+--------------------+--------+'
      @records.each_with_index do |rec, idx|
        puts format('| %2d | %-18s | %-18s | %6d |', idx + 1, rec.name, rec.subject, rec.grade)
      end
      puts '+----+--------------------+--------------------+--------+'
    end

    def show_student_averages
      avgs = Analyzer.new(@records).student_averages
      if avgs.empty?
        puts "\nНемає даних для розрахунку."
        return
      end

      puts "\n--- Середній бал студентів ---"
      avgs.sort_by { |name, _| name }.each do |name, avg|
        puts format('  %-18s : %.2f', name, avg)
      end
    end

    def show_extremes
      analyzer = Analyzer.new(@records)
      if @records.empty?
        puts "\nНемає даних для аналізу."
        return
      end

      puts "\n--- Рейтинг успішності ---"
      puts '🏆 Найвищий середній бал:'
      analyzer.top_students.each { |name, avg| puts format('  • %s — %.2f', name, avg) }

      puts '📉 Найнижчий середній бал:'
      analyzer.lowest_students.each { |name, avg| puts format('  • %s — %.2f', name, avg) }
    end

    def show_subject_averages
      avgs = Analyzer.new(@records).subject_averages
      if avgs.empty?
        puts "\nНемає даних за предметами."
        return
      end

      puts "\n--- Середній бал за предметами ---"
      avgs.sort_by { |subj, _| subj }.each do |subj, avg|
        puts format('  %-18s : %.2f', subj, avg)
      end
    end

    def search_student
      query = prompt("\nВведіть ім'я (або частину імені) студента: ")
      found = Analyzer.new(@records).find_by_name(query)

      if found.empty?
        puts "Студента за запитом '#{query}' не знайдено."
        return
      end

      puts "\nЗнайдені записи:"
      found.each do |rec|
        puts format('  • %-15s | %-15s | Оцінка: %d', rec.name, rec.subject, rec.grade)
      end

      grouped = found.group_by(&:name)
      grouped.each do |name, recs|
        avg = (recs.sum(&:grade).to_f / recs.size).round(2)
        puts format('  => Середній бал (%s): %.2f', name, avg)
      end
    end

    def add_record
      puts "\n--- Додавання оцінки ---"
      name = prompt("Ім'я студента: ")
      subject = prompt('Предмет: ')
      grade = prompt('Оцінка (0-100): ')

      new_rec = Record.new(name: name, subject: subject, grade: grade)
      persist_change { @records << new_rec }
      puts "✅ Запис додано: #{new_rec.name} — #{new_rec.subject} (#{new_rec.grade})."
    rescue Error => e
      warn "⚠️ Помилка: #{e.message}"
    end

    def edit_record
      show_all_records
      return if @records.empty?

      idx = select_record_index('Введіть номер запису (№) для редагування: ')
      return unless idx

      current = @records[idx]
      puts "Редагування: #{current.name} | #{current.subject} | #{current.grade}"
      puts '(Натисніть Enter, щоб залишити поточне значення без змін)'

      new_name = prompt("Нове ім'я [#{current.name}]: ")
      new_subject = prompt("Новий предмет [#{current.subject}]: ")
      new_grade = prompt("Нова оцінка [#{current.grade}]: ")

      updated = Record.new(
        name: new_name.empty? ? current.name : new_name,
        subject: new_subject.empty? ? current.subject : new_subject,
        grade: new_grade.empty? ? current.grade : new_grade
      )

      persist_change { @records[idx] = updated }
      puts '✅ Запис успішно оновлено.'
    rescue Error => e
      warn "⚠️ Помилка: #{e.message}"
    end

    def delete_record
      show_all_records
      return if @records.empty?

      idx = select_record_index('Введіть номер запису (№) для видалення: ')
      return unless idx

      target = @records[idx]
      confirm = prompt("Видалити запис '#{target.name} — #{target.subject} (#{target.grade})'? (так/ні): ").downcase

      unless %w[так y yes +].include?(confirm)
        puts 'Видалення скасовано.'
        return
      end

      persist_change { @records.delete_at(idx) }
      puts '✅ Запис успішно видалено.'
    rescue Error => e
      warn "⚠️ Помилка: #{e.message}"
    end

    def export_report
      report_text = Analyzer.new(@records).generate_report
      @storage.save_report(@report_path, report_text)
      puts "\n#{report_text}"
      puts "\n✅ Звіт успішно збережено у файл: #{@report_path}"
    rescue WriteError => e
      warn "⚠️ #{e.message}"
    end

    def select_record_index(label)
      raw = prompt(label)
      num = Integer(raw, 10)
      raise ValidationError, "Номер запису має бути від 1 до #{@records.size}." unless num.between?(1, @records.size)

      num - 1
    rescue ArgumentError
      warn '⚠️ Помилка: введіть ціле число.'
      nil
    rescue ValidationError => e
      warn "⚠️ #{e.message}"
      nil
    end

    # Атомарна зміна з відкатом стану в пам'яті при збої запису в CSV
    def persist_change
      snapshot = @records.dup
      yield
      @storage.save(@records)
    rescue WriteError => e
      @records = snapshot
      raise e
    end

    def prompt(text)
      print text
      input = gets
      exit 0 if input.nil?
      input.chomp.strip
    end
  end
end