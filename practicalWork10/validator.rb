module UserValidator
  # 3. Власні правила через замикання (Closure): зберігає передане значення length
  def self.create_min_length_validator(length)
    ->(value) do
      if !value.is_a?(String) || value.strip.length < length
        "Мінімальна довжина повинна бути #{length} символів"
      end
    end
  end

  # 1. Набір базових Lambda-правил (повертають текст помилки або nil, якщо все коректно)
  NAME_LENGTH_RULE = ->(value) do
    if !value.is_a?(String) || !value.strip.length.between?(3, 30)
      "Ім'я повинно бути рядком від 3 до 30 символів"
    end
  end

  AGE_RANGE_RULE = ->(value) do
    unless value.is_a?(Integer) && value.between?(18, 100)
      'Вік повинен бути цілим числом від 18 до 100'
    end
  end

  EMAIL_FORMAT_RULE = ->(value) do
    unless value.is_a?(String) && value.strip.match?(/\A[^@\s]+@[^@\s]+\.[a-zA-Z]{2,}\z/)
      'Некоректний email'
    end
  end

  PASSWORD_MIN_LENGTH_RULE = create_min_length_validator(8)

  PASSWORD_DIGIT_RULE = ->(value) do
    unless value.is_a?(String) && value.match?(/\d/)
      'Пароль повинен містити хоча б одну цифру'
    end
  end

  PASSWORD_UPPERCASE_RULE = ->(value) do
    unless value.is_a?(String) && value.match?(/[A-ZА-ЯІЇЄҐ]/)
      'Пароль повинен містити хоча б одну велику літеру'
    end
  end

  # Набір правил за замовчуванням для кожного поля
  DEFAULT_VALIDATORS = {
    name: [NAME_LENGTH_RULE],
    age: [AGE_RANGE_RULE],
    email: [EMAIL_FORMAT_RULE],
    password: [PASSWORD_MIN_LENGTH_RULE, PASSWORD_DIGIT_RULE, PASSWORD_UPPERCASE_RULE]
  }.freeze

  # 6. Умовна валідація (використовуємо Proc для перевірки контексту всього користувача)
  # Якщо вік користувача менше 21 року — поле parent_email стає обов'язковим і перевіряється на формат
  PARENT_EMAIL_CONDITIONAL_RULE = Proc.new do |user|
    age = user[:age]
    if age.is_a?(Integer) && age < 21
      parent_email = user[:parent_email]
      if !parent_email.is_a?(String) || parent_email.strip.empty?
        ["Для користувачів молодше 21 року поле parent_email є обов'язковим"]
      else
        validate(parent_email, [EMAIL_FORMAT_RULE])
      end
    else
      []
    end
  end

  module_function

  # 2. Універсальний валідатор: перевіряє всі передані Lambda-правила без зупинки на першій помилці
  def validate(value, rules)
    rules.each_with_object([]) do |rule, errors|
      raise ArgumentError, 'Правило валідації має підтримувати виклик (.call)' unless rule.respond_to?(:call)

      error = rule.call(value)
      errors << error if error
    end
  end

  # 4. Валідація користувача: повертає Hash із помилками для кожного поля та умовними правилами
  def validate_user(user, validators = DEFAULT_VALIDATORS, conditional_rules = { parent_email: PARENT_EMAIL_CONDITIONAL_RULE })
    report = validators.each_with_object({}) do |(field, rules), acc|
      acc[field] = validate(user[field], rules)
    end

    # Застосовуємо умовні правила (Proc), якщо вони передані
    conditional_rules.each do |field, cond_proc|
      cond_errors = cond_proc.call(user)
      report[field] = (report[field] || []) + cond_errors unless cond_errors.empty?
    end

    report
  end

  # 5. Обробка колекції користувачів: передає кожного користувача у блок без зміни оригіналу
  def process_users(users, &block)
    return users.dup unless block_given?

    users.each(&block)
  end
end

# --- Демонстрація роботи системи ---

# Заморожуємо вхідні дані для захисту від мутацій
USERS = [
  {
    name: 'Олександр',
    age: 25,
    email: 'oleksandr@example.com',
    password: 'StrongPassword1'
  },
  {
    name: 'Ів',
    age: 16,
    email: 'invalid-email',
    password: 'weak'
  },
  {
    name: 'Марія Коваленко',
    age: 19,
    email: 'maria@example.com',
    password: 'Password2026',
    parent_email: '' # молодше 21 року -> спрацює умовна валідація
  },
  {
    name: 'Тарас Шевченко',
    age: 20,
    email: 'taras@example.com',
    password: 'ValidPass99',
    parent_email: 'parent@example.com'
  }
].map(&:freeze).freeze

# Додатковий приклад кастомного валідатора через замикання
custom_validators = UserValidator::DEFAULT_VALIDATORS.merge(
  name: [UserValidator.create_min_length_validator(4), UserValidator::NAME_LENGTH_RULE]
)

puts '=== Звіт перевірки даних користувачів ==='

# 5 & 6. Використовуємо process_users із блоком для виведення результатів перевірки
UserValidator.process_users(USERS) do |user|
  errors_report = UserValidator.validate_user(user, custom_validators)
  has_errors = errors_report.values.any? { |list| !list.empty? }

  puts "\nКористувач: #{user[:name].inspect} (вік: #{user[:age]})"
  if has_errors
    puts 'Статус: ❌ Знайдено помилки:'
    errors_report.each do |field, messages|
      next if messages.empty?

      puts "  • #{field}: #{messages.join('; ')}"
    end
  else
    puts 'Статус: ✅ Усі дані коректні!'
  end
end