require 'date'
require_relative 'errors'

module ExpenseTracker
  class Expense
    CATEGORIES = %w[food transport study entertainment other].freeze
    MAX_DESCRIPTION_LENGTH = 200

    attr_reader :id, :date, :amount_in_kopecks, :category, :description

    def initialize(id:, date:, amount_in_kopecks:, category:, description:)
      @id = validate_id(id)
      @date = validate_date(date)
      @amount_in_kopecks = validate_amount(amount_in_kopecks)
      @category = validate_category(category)
      @description = validate_description(description)
    end

    def self.from_hash(raw)
      raise ValidationError, 'Запис повинен бути JSON-об’єктом.' unless raw.is_a?(Hash)

      # Нормалізуємо ключі до символів
      data = raw.transform_keys(&:to_sym)
      required_keys = %i[id date amount_in_kopecks category description]
      missing = required_keys - data.keys
      raise ValidationError, "Відсутні обов'язкові поля: #{missing.join(', ')}." unless missing.empty?

      new(
        id: data[:id],
        date: data[:date],
        amount_in_kopecks: data[:amount_in_kopecks],
        category: data[:category],
        description: data[:description]
      )
    end

    def to_h
      {
        id: @id,
        date: @date,
        amount_in_kopecks: @amount_in_kopecks,
        category: @category,
        description: @description
      }
    end

    def formatted_amount
      format('%.2f грн', @amount_in_kopecks / 100.0)
    end

    def self.valid_date_string?(str)
      return false unless str.is_a?(String) && str.match?(/\A\d{4}-\d{2}-\d{2}\z/)

      Date.iso8601(str)
      true
    rescue Date::Error
      false
    end

    private

    def validate_id(val)
      raise ValidationError, 'ID має бути додатним цілим числом.' unless val.is_a?(Integer) && val.positive?

      val
    end

    def validate_date(val)
      unless self.class.valid_date_string?(val)
        raise ValidationError, "Некоректна дата '#{val}'. Очікується реальна календарна дата у форматі YYYY-MM-DD."
      end

      val
    end

    def validate_amount(val)
      unless val.is_a?(Integer) && val.positive?
        raise ValidationError, 'Сума у копійках має бути додатним цілим числом.'
      end

      val
    end

    def validate_category(val)
      normalized = val.to_s.strip.downcase
      unless CATEGORIES.include?(normalized)
        raise ValidationError, "Невідома категорія '#{val}'. Доступні: #{CATEGORIES.join(', ')}."
      end

      normalized
    end

    def validate_description(val)
      raise ValidationError, 'Опис має бути рядком.' unless val.is_a?(String)

      cleaned = val.strip
      raise ValidationError, 'Опис не може бути порожнім.' if cleaned.empty?
      raise ValidationError, "Опис занадто довгий (максимум #{MAX_DESCRIPTION_LENGTH} символів)." if cleaned.length > MAX_DESCRIPTION_LENGTH

      cleaned
    end
  end
end