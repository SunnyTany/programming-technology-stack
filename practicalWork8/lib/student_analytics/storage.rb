require 'csv'
require_relative 'errors'
require_relative 'record'

module StudentAnalytics
  class Storage
    EXPECTED_HEADERS = %w[name subject grade].freeze

    def initialize(csv_path)
      @csv_path = csv_path
    end

    def load
      raise ReadError, "Файл '#{@csv_path}' не знайдено." unless File.exist?(@csv_path)
      raise ReadError, "Шлях '#{@csv_path}' веде до директорії." if File.directory?(@csv_path)

      content = File.read(@csv_path, encoding: 'UTF-8')
      raise DataError, "Файл '#{@csv_path}' порожній." if content.strip.empty?

      table = CSV.parse(content, headers: true)
      headers = table.headers&.map { |h| h&.strip&.downcase }

      unless headers == EXPECTED_HEADERS
        raise DataError, "Некоректні заголовки CSV. Очікується: #{EXPECTED_HEADERS.join(',')}."
      end

      raise DataError, "Файл '#{@csv_path}' не містить жодного запису про оцінки." if table.empty?

      records = []
      table.each_with_index do |row, index|
        line_num = index + 2
        if row.fields.size != 3
          raise DataError, "Рядок #{line_num}: очікується 3 колонки, отримано #{row.fields.size}."
        end

        records << Record.new(
          name: row['name'].to_s,
          subject: row['subject'].to_s,
          grade: row['grade'].to_s
        )
      rescue ValidationError => e
        raise DataError, "Рядок #{line_num}: #{e.message}"
      end

      records
    rescue Errno::ENOENT => e
      raise ReadError, "Файл не знайдено: #{e.message}"
    rescue Errno::EACCES => e
      raise ReadError, "Немає прав доступу до файлу: #{e.message}"
    rescue CSV::MalformedCSVError => e
      raise DataError, "Пошкоджений формат CSV: #{e.message}"
    end

    def save(records)
      temp_path = "#{@csv_path}.tmp"
      CSV.open(temp_path, 'w', encoding: 'UTF-8', write_headers: true, headers: EXPECTED_HEADERS) do |csv|
        records.each { |rec| csv << rec.to_csv_row }
      end
      File.rename(temp_path, @csv_path)
    rescue StandardError => e
      File.delete(temp_path) if File.exist?(temp_path)
      raise WriteError, "Не вдалося зберегти зміни у CSV: #{e.message}"
    end

    def save_report(report_path, report_text)
      File.write(report_path, report_text, encoding: 'UTF-8')
    rescue StandardError => e
      raise WriteError, "Не вдалося зберегти звіт у '#{report_path}': #{e.message}"
    end
  end
end