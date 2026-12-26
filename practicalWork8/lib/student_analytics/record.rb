require_relative 'errors'

module StudentAnalytics
  class Record
    attr_reader :name, :subject, :grade

    def initialize(name:, subject:, grade:)
      @name = validate_text(name, "Ім'я студента")
      @subject = validate_text(subject, 'Назва предмета')
      @grade = validate_grade(grade)
    end

    def to_csv_row
      [@name, @subject, @grade]
    end

    private

    def validate_text(value, field_name)
      raise ValidationError, "#{field_name} має бути рядком." unless value.is_a?(String)

      cleaned = value.strip
      raise ValidationError, "#{field_name} не може бути порожнім." if cleaned.empty?
      raise ValidationError, "#{field_name} не може містити символ коми." if cleaned.include?(',')

      cleaned
    end

    def validate_grade(value)
      int_val = case value
                when Integer
                  value
                when String
                  cleaned = value.strip
                  raise ValidationError, 'Оцінка не може бути порожньою.' if cleaned.empty?

                  Integer(cleaned, 10)
                else
                  raise ValidationError, 'Оцінка має бути цілим числом.'
                end

      unless int_val.between?(0, 100)
        raise ValidationError, "Оцінка (#{int_val}) повинна бути в межах від 0 до 100."
      end

      int_val
    rescue ArgumentError
      raise ValidationError, "Некоректне значення оцінки: '#{value}'. Очікується ціле число від 0 до 100."
    end
  end
end