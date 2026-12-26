module StudentAnalytics
  class Analyzer
    def initialize(records)
      @records = records
    end

    def student_averages
      grouped = @records.group_by(&:name)
      grouped.transform_values do |recs|
        (recs.sum(&:grade).to_f / recs.size).round(2)
      end
    end

    def subject_averages
      grouped = @records.group_by(&:subject)
      grouped.transform_values do |recs|
        (recs.sum(&:grade).to_f / recs.size).round(2)
      end
    end

    def top_students
      avgs = student_averages
      return [] if avgs.empty?

      max_avg = avgs.values.max
      avgs.select { |_name, avg| avg == max_avg }.to_a
    end

    def lowest_students
      avgs = student_averages
      return [] if avgs.empty?

      min_avg = avgs.values.min
      avgs.select { |_name, avg| avg == min_avg }.to_a
    end

    def find_by_name(query)
      normalized = query.strip.downcase
      return [] if normalized.empty?

      @records.select { |r| r.name.downcase.include?(normalized) }
    end

    def generate_report
      lines = []
      lines << '================================================='
      lines << '       СТАТИСТИЧНИЙ ЗВІТ УСПІШНОСТІ СТУДЕНТІВ'
      lines << '================================================='
      lines << "Загальна кількість оцінок: #{@records.size}"
      lines << "Кількість унікальних студентів: #{student_averages.size}"
      lines << ''

      if @records.empty?
        lines << 'Дані відсутні.'
        return lines.join("\n")
      end

      lines << '--- 1. Середній бал кожного студента ---'
      student_averages.sort_by { |name, _| name }.each do |name, avg|
        lines << format('  %-20s : %.2f', name, avg)
      end
      lines << ''

      lines << '--- 2. Найвищий та найнижчий середній бал ---'
      top_list = top_students.map { |name, avg| "#{name} (#{format('%.2f', avg)})" }.join(', ')
      low_list = lowest_students.map { |name, avg| "#{name} (#{format('%.2f', avg)})" }.join(', ')
      lines << "  Найвищий середній бал : #{top_list}"
      lines << "  Найнижчий середній бал: #{low_list}"
      lines << ''

      lines << '--- 3. Середній бал за кожним предметом ---'
      subject_averages.sort_by { |subj, _| subj }.each do |subj, avg|
        lines << format('  %-20s : %.2f', subj, avg)
      end
      lines << ''

      lines << '--- 4. Повний перелік оцінок ---'
      @records.each_with_index do |rec, idx|
        lines << format('  %2d. %-15s | %-15s | %3d', idx + 1, rec.name, rec.subject, rec.grade)
      end
      lines << '================================================='

      lines.join("\n")
    end
  end
end